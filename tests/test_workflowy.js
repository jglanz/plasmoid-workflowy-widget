/**
 * Unit tests for the WorkFlowy JavaScript module.
 *
 * Run with: node tests/test_workflowy.js
 *
 * These tests validate the pure JS functions (stripHtml, normalizeNode)
 * without requiring QML or Plasma runtime.
 */

// Inline the functions from workflowy.js for Node.js testing
// (QML's import system is not available outside the QML engine)

function stripHtml(text) {
    if (!text) return "";
    return text.replace(/<[^>]+>/g, "");
}

function normalizeNode(raw) {
    return {
        id: raw.id || "",
        name: raw.name || "",
        note: raw.note || "",
        parentId: raw.parent_id || null,
        completed: raw.completedAt != null
    };
}

function colorizeTags(html, color) {
    if (!html || !color) return html || "";
    return html.replace(/(<[^>]*>)|(#[a-zA-Z][\w-]*)/g, function (m, htmlTag, hashTag) {
        if (htmlTag) return htmlTag;
        return '<font color="' + color + '">' + hashTag + '</font>';
    });
}

// --- Test runner ---
var passed = 0;
var failed = 0;

function assert(condition, message) {
    if (condition) {
        passed++;
        console.log("  PASS: " + message);
    } else {
        failed++;
        console.log("  FAIL: " + message);
    }
}

function assertEqual(actual, expected, message) {
    if (actual === expected) {
        passed++;
        console.log("  PASS: " + message);
    } else {
        failed++;
        console.log("  FAIL: " + message + " (expected: " + JSON.stringify(expected) + ", got: " + JSON.stringify(actual) + ")");
    }
}

// --- Tests ---

console.log("\n=== stripHtml ===");

assertEqual(stripHtml("<b>hello</b>"), "hello", "strips bold tags");
assertEqual(stripHtml("<b>hello</b> <i>world</i>"), "hello world", "strips multiple tags");
assertEqual(stripHtml("no tags here"), "no tags here", "plain text unchanged");
assertEqual(stripHtml(""), "", "empty string returns empty");
assertEqual(stripHtml(null), "", "null returns empty");
assertEqual(stripHtml(undefined), "", "undefined returns empty");
assertEqual(stripHtml("<a href=\"https://example.com\">link</a>"), "link", "strips tags with attributes");
assertEqual(stripHtml("a<br/>b"), "ab", "strips self-closing tags");

console.log("\n=== normalizeNode ===");

(function testBasicNode() {
    var raw = {
        id: "abc123",
        name: "My Task",
        note: "Some notes",
        parent_id: "parent1",
        completedAt: null
    };
    var node = normalizeNode(raw);
    assertEqual(node.id, "abc123", "maps id");
    assertEqual(node.name, "My Task", "maps name");
    assertEqual(node.note, "Some notes", "maps note");
    assertEqual(node.parentId, "parent1", "maps parent_id to parentId");
    assertEqual(node.completed, false, "null completedAt means not completed");
})();

(function testCompletedNode() {
    var raw = {
        id: "def456",
        name: "Done Task",
        note: "",
        parent_id: null,
        completedAt: "2026-01-15T10:00:00Z"
    };
    var node = normalizeNode(raw);
    assertEqual(node.completed, true, "non-null completedAt means completed");
    assertEqual(node.parentId, null, "null parent_id stays null");
})();

(function testMissingFields() {
    var raw = { id: "ghi789" };
    var node = normalizeNode(raw);
    assertEqual(node.name, "", "missing name defaults to empty");
    assertEqual(node.note, "", "missing note defaults to empty");
    assertEqual(node.parentId, null, "missing parent_id defaults to null");
    assertEqual(node.completed, false, "missing completedAt means not completed");
})();

(function testEmptyNode() {
    var node = normalizeNode({});
    assertEqual(node.id, "", "empty object gets empty id");
    assertEqual(node.name, "", "empty object gets empty name");
})();

// Mirrors collectSubtree from workflowy.js (iterative, no nested functions)
function collectSubtree(startNode, childrenOf, includeCompleted, addedIds, results) {
    var stack = [[startNode, 0]];
    while (stack.length > 0) {
        var entry = stack.pop();
        var node = entry[0];
        var depth = entry[1];
        if (addedIds[node.id]) continue;
        if (node.completed && !includeCompleted) continue;
        addedIds[node.id] = true;
        results.push({
            id: node.id, name: node.name, note: node.note,
            parentId: node.parentId, completed: node.completed, depth: depth
        });
        var children = childrenOf[node.id] || [];
        for (var j = children.length - 1; j >= 0; j--) {
            stack.push([children[j], depth + 1]);
        }
    }
}

// Replicates searchByTag logic for testing without XMLHttpRequest
function searchByTagSync(nodes, tag, includeCompleted) {
    var tagLower = tag.toLowerCase();
    var results = [];
    var addedIds = {};

    var childrenOf = {};
    for (var i = 0; i < nodes.length; i++) {
        var pid = nodes[i].parentId;
        if (pid) {
            if (!childrenOf[pid]) childrenOf[pid] = [];
            childrenOf[pid].push(nodes[i]);
        }
    }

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
    return results;
}

// --- Tag search logic test ---
console.log("\n=== Tag search logic ===");

(function testTagSearch() {
    var nodes = [
        { id: "1", name: "Task <b>#in-progress</b>", note: "", parent_id: null, completedAt: null },
        { id: "2", name: "Other task", note: "tagged #in-progress here", parent_id: null, completedAt: null },
        { id: "3", name: "Done task #in-progress", note: "", parent_id: null, completedAt: "2026-01-01T00:00:00Z" },
        { id: "4", name: "Unrelated", note: "", parent_id: null, completedAt: null }
    ].map(normalizeNode);

    var matches = searchByTagSync(nodes, "#in-progress", false);
    assertEqual(matches.length, 2, "finds 2 incomplete nodes with tag");
    assertEqual(matches[0].id, "1", "finds tag in name (after stripping HTML)");
    assertEqual(matches[1].id, "2", "finds tag in note");

    matches = searchByTagSync(nodes, "#in-progress", true);
    assertEqual(matches.length, 3, "finds 3 nodes when including completed");
})();

(function testCaseInsensitiveSearch() {
    var nodes = [normalizeNode({ id: "1", name: "Task #IN-PROGRESS", note: "", completedAt: null })];
    var matches = searchByTagSync(nodes, "#in-progress", false);
    assertEqual(matches.length, 1, "case-insensitive tag match");
})();

(function testCompletedAtDetection() {
    var incomplete = normalizeNode({ id: "1", name: "X", completedAt: null });
    var complete = normalizeNode({ id: "2", name: "Y", completedAt: "2026-03-01T00:00:00Z" });
    var missing = normalizeNode({ id: "3", name: "Z" });

    assertEqual(incomplete.completed, false, "completedAt=null is not completed");
    assertEqual(complete.completed, true, "completedAt with date is completed");
    assertEqual(missing.completed, false, "missing completedAt is not completed");
})();

(function testChildrenIncluded() {
    // Parent matches tag, has 2 children and a grandchild
    var nodes = [
        { id: "p", name: "#in-progress parent", note: "", parent_id: null, completedAt: null },
        { id: "c1", name: "Child one", note: "", parent_id: "p", completedAt: null },
        { id: "c2", name: "Child two", note: "", parent_id: "p", completedAt: null },
        { id: "gc", name: "Grandchild", note: "", parent_id: "c2", completedAt: null },
        { id: "x", name: "Unrelated", note: "", parent_id: null, completedAt: null }
    ].map(normalizeNode);

    var results = searchByTagSync(nodes, "#in-progress", false);
    assertEqual(results.length, 4, "match + 2 children + 1 grandchild");
    assertEqual(results[0].id, "p", "parent at depth 0");
    assertEqual(results[0].depth, 0, "parent depth is 0");
    assertEqual(results[1].id, "c1", "child 1 follows parent");
    assertEqual(results[1].depth, 1, "child depth is 1");
    assertEqual(results[2].id, "c2", "child 2 follows");
    assertEqual(results[2].depth, 1, "child 2 depth is 1");
    assertEqual(results[3].id, "gc", "grandchild follows child 2");
    assertEqual(results[3].depth, 2, "grandchild depth is 2");
})();

(function testChildAlsoMatchesTag() {
    // Both parent and child match the tag — child should appear once under parent
    var nodes = [
        { id: "p", name: "#todo parent", note: "", parent_id: null, completedAt: null },
        { id: "c", name: "#todo child", note: "", parent_id: "p", completedAt: null }
    ].map(normalizeNode);

    var results = searchByTagSync(nodes, "#todo", false);
    assertEqual(results.length, 2, "no duplicate when child also matches");
    assertEqual(results[0].depth, 0, "parent at depth 0");
    assertEqual(results[1].depth, 1, "child at depth 1 (under parent, not separate)");
})();

(function testCompletedChildSkipped() {
    var nodes = [
        { id: "p", name: "#wip stuff", note: "", parent_id: null, completedAt: null },
        { id: "c1", name: "Active child", note: "", parent_id: "p", completedAt: null },
        { id: "c2", name: "Done child", note: "", parent_id: "p", completedAt: "2026-01-01T00:00:00Z" }
    ].map(normalizeNode);

    var results = searchByTagSync(nodes, "#wip", false);
    assertEqual(results.length, 2, "completed child excluded");
    assertEqual(results[1].id, "c1", "only active child included");

    results = searchByTagSync(nodes, "#wip", true);
    assertEqual(results.length, 3, "completed child included when flag set");
})();

// --- colorizeTags ---
console.log("\n=== colorizeTags ===");

(function testColorizeSimpleTag() {
    var result = colorizeTags("Task #in-progress here", "#FF4081");
    assertEqual(result, 'Task <font color="#FF4081">#in-progress</font> here',
        "wraps #tag in font color");
})();

(function testColorizeMultipleTags() {
    var result = colorizeTags("#urgent and #blocked", "#FF4081");
    assertEqual(result, '<font color="#FF4081">#urgent</font> and <font color="#FF4081">#blocked</font>',
        "colorizes multiple tags");
})();

(function testColorizeInsideHtml() {
    var result = colorizeTags("<b>#in-progress</b> task", "#FF4081");
    assertEqual(result, '<b><font color="#FF4081">#in-progress</font></b> task',
        "colorizes tag inside bold tags");
})();

(function testColorizeSkipsHtmlAttrs() {
    var result = colorizeTags('<a href="#section">link</a>', "#FF4081");
    assertEqual(result, '<a href="#section">link</a>',
        "does not colorize # inside HTML attributes");
})();

(function testColorizeNoTags() {
    var result = colorizeTags("plain text no tags", "#FF4081");
    assertEqual(result, "plain text no tags", "no tags means no changes");
})();

(function testColorizeEmpty() {
    assertEqual(colorizeTags("", "#FF4081"), "", "empty string stays empty");
    assertEqual(colorizeTags(null, "#FF4081"), "", "null returns empty");
})();

(function testColorizeSkipsColorCodesInAttrs() {
    // Hex color codes in practice only appear inside HTML attributes (style, font)
    // which are consumed by the <...> branch and left untouched.
    var result = colorizeTags('<font color="#ff0000">red</font>', "#FF4081");
    assertEqual(result, '<font color="#ff0000">red</font>',
        "does not colorize hex color codes inside HTML attributes");
})();

(function testColorizePreservesFormatting() {
    var result = colorizeTags("<b>bold</b> and <i>#todo</i> item", "#C51162");
    assertEqual(result, '<b>bold</b> and <i><font color="#C51162">#todo</font></i> item',
        "preserves existing HTML while colorizing tags");
})();

// --- Summary ---
console.log("\n=== Results ===");
console.log("Passed: " + passed + ", Failed: " + failed);
process.exit(failed > 0 ? 1 : 0);
