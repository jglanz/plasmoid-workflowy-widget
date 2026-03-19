/**
 * WorkFlowy API client for KDE Plasma plasmoid.
 *
 * Communicates with the WorkFlowy REST API v1 to fetch and filter nodes.
 * Uses XMLHttpRequest (available in QML's JavaScript engine).
 *
 * API response format for /nodes-export:
 *   { "nodes": [ { id, name, note, parent_id, completedAt, ... }, ... ] }
 * Nodes are returned as a flat list (not a tree).
 */

var BASE_URL = "https://workflowy.com/api/v1";
var TIMEOUT_MS = 30000;

/**
 * @typedef {Object} Node
 * @property {string} id - Node identifier
 * @property {string} name - Node name (may contain HTML)
 * @property {string} note - Node note (may contain HTML)
 * @property {string|null} parentId - Parent node ID
 * @property {boolean} completed - Whether the node is completed
 */

/**
 * Strip HTML tags from a string.
 * @param {string} text - Text potentially containing HTML
 * @returns {string} Plain text with HTML tags removed
 */
function stripHtml(text) {
    if (!text) return "";
    return text.replace(/<[^>]+>/g, "");
}

/**
 * Colorize #hashtag tokens in HTML content.
 * Wraps each #tag in a <font> with the given color, only in text segments
 * (never inside HTML tags/attributes).
 *
 * @param {string} html - HTML string
 * @param {string} color - CSS color value (e.g. "#FF4081")
 * @returns {string} HTML with colorized tags
 */
function colorizeTags(html, color) {
    if (!html || !color) return html || "";
    // Alternate between matching HTML tags (preserved as-is) and #hashtags
    // in text content. The HTML-tag branch consumes any # inside attributes.
    return html.replace(/(<[^>]*>)|(#[a-zA-Z][\w-]*)/g, function (m, htmlTag, hashTag) {
        if (htmlTag) return htmlTag;
        return '<font color="' + color + '">' + hashTag + '</font>';
    });
}

/**
 * Normalize a raw API node into our internal format.
 * @param {Object} raw - Raw node from the API response
 * @returns {Node}
 */
function normalizeNode(raw) {
    return {
        id: raw.id || "",
        name: raw.name || "",
        note: raw.note || "",
        parentId: raw.parent_id || null,
        completed: raw.completedAt != null
    };
}

/**
 * Fetch all nodes from the WorkFlowy export API.
 *
 * @param {string} apiKey - WorkFlowy API key (Bearer token)
 * @param {function} onSuccess - Callback with array of normalized nodes
 * @param {function} onError - Callback with error message string
 */
function exportNodes(apiKey, onSuccess, onError) {
    if (!apiKey) {
        onError("No API key configured. Open settings to add your WorkFlowy API key.");
        return;
    }

    var xhr = new XMLHttpRequest();
    var url = BASE_URL + "/nodes-export";

    xhr.onreadystatechange = function () {
        if (xhr.readyState !== XMLHttpRequest.DONE) return;

        if (xhr.status === 0) {
            onError("Connection error. Check your network and try again.");
            return;
        }

        if (xhr.status === 401) {
            onError("Unauthorized. Check your API key in settings.");
            return;
        }

        if (xhr.status < 200 || xhr.status >= 300) {
            onError("HTTP error " + xhr.status + ": " + xhr.statusText);
            return;
        }

        try {
            var data = JSON.parse(xhr.responseText);
            // API returns { nodes: [ ... ] } or a bare array
            var rawNodes;
            if (Array.isArray(data)) {
                rawNodes = data;
            } else if (data && Array.isArray(data.nodes)) {
                rawNodes = data.nodes;
            } else {
                rawNodes = [];
            }
            var nodes = [];
            for (var i = 0; i < rawNodes.length; i++) {
                nodes.push(normalizeNode(rawNodes[i]));
            }
            onSuccess(nodes);
        } catch (e) {
            onError("Failed to parse response: " + e.message);
        }
    };

    xhr.open("GET", url);
    xhr.setRequestHeader("Authorization", "Bearer " + apiKey);
    xhr.setRequestHeader("Content-Type", "application/json");
    xhr.timeout = TIMEOUT_MS;
    xhr.send();
}

/**
 * Search nodes by tag, filtering by name and note content.
 *
 * @param {string} apiKey - WorkFlowy API key
 * @param {string} tag - Tag to search for (case-insensitive)
 * @param {boolean} includeCompleted - Whether to include completed nodes
 * @param {function} onSuccess - Callback with array of matching nodes
 * @param {function} onError - Callback with error message string
 */
/**
 * Iteratively collect a node and all its descendants into results.
 * Uses a stack instead of recursion (QML's JS engine can be
 * unreliable with nested function declarations in callbacks).
 *
 * @param {Object} startNode - The root node to start from
 * @param {Object} childrenOf - Map of parentId to child-node arrays
 * @param {boolean} includeCompleted - Whether to include completed nodes
 * @param {Object} addedIds - Set of already-added node IDs (mutated)
 * @param {Array} results - Output array (mutated)
 */
function collectSubtree(startNode, childrenOf, includeCompleted, addedIds, results) {
    // Stack entries: [node, depth]
    var stack = [[startNode, 0]];
    while (stack.length > 0) {
        var entry = stack.pop();
        var node = entry[0];
        var depth = entry[1];

        if (addedIds[node.id]) continue;
        if (node.completed && !includeCompleted) continue;

        addedIds[node.id] = true;
        results.push({
            id: node.id,
            name: node.name,
            note: node.note,
            parentId: node.parentId,
            completed: node.completed,
            depth: depth
        });

        // Push children in reverse so first child is processed first
        var children = childrenOf[node.id] || [];
        for (var j = children.length - 1; j >= 0; j--) {
            stack.push([children[j], depth + 1]);
        }
    }
}

function searchByTag(apiKey, tag, includeCompleted, onSuccess, onError) {
    exportNodes(apiKey, function (nodes) {
        var tagLower = tag.toLowerCase();
        var results = [];
        var addedIds = {};

        // Build parent-to-children lookup
        var childrenOf = {};
        for (var i = 0; i < nodes.length; i++) {
            var pid = nodes[i].parentId;
            if (pid) {
                if (!childrenOf[pid]) childrenOf[pid] = [];
                childrenOf[pid].push(nodes[i]);
            }
        }

        // Find tag-matching nodes and include their subtrees
        for (var i = 0; i < nodes.length; i++) {
            var node = nodes[i];
            if (addedIds[node.id]) continue;
            if (node.completed && !includeCompleted) continue;

            var plainName = stripHtml(node.name).toLowerCase();
            var plainNote = stripHtml(node.note).toLowerCase();

            if (plainName.indexOf(tagLower) !== -1 || plainNote.indexOf(tagLower) !== -1) {
                collectSubtree(node, childrenOf, includeCompleted, addedIds, results);
            }
        }

        onSuccess(results);
    }, onError);
}
