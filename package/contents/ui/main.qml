import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import org.kde.plasma.core 2.0 as PlasmaCore
import org.kde.plasma.components 3.0 as PlasmaComponents
import org.kde.plasma.plasmoid 2.0

import "../js/workflowy.js" as WorkFlowy

Item {
    id: root

    // Preferred size for the plasmoid
    Layout.preferredWidth: 320
    Layout.preferredHeight: 480
    Layout.minimumWidth: 240
    Layout.minimumHeight: 200

    // Configuration bindings
    property string apiKey: plasmoid.configuration.apiKey || ""
    property string tag: plasmoid.configuration.tag || "#in-progress"
    property int refreshMinutes: plasmoid.configuration.refreshMinutes || 5
    property bool includeCompleted: plasmoid.configuration.includeCompleted || false
    property bool pinned: plasmoid.configuration.pinned || false
    property string fontFamily: plasmoid.configuration.fontFamily || ""
    property int fontSize: plasmoid.configuration.fontSize || 0
    property real backgroundOpacity: plasmoid.configuration.backgroundOpacity

    // State
    property bool loading: false
    property string statusText: ""
    property int nodeCount: 0

    // Vivid tag color that contrasts with the current theme background
    property string tagColor: {
        var bg = PlasmaCore.Theme.backgroundColor;
        var lum = 0.299 * bg.r + 0.587 * bg.g + 0.114 * bg.b;
        return lum > 0.5 ? "#C51162" : "#FF4081";
    }

    // Node list model
    ListModel {
        id: nodeModel
    }

    // Auto-refresh timer
    Timer {
        id: refreshTimer
        interval: root.refreshMinutes * 60 * 1000
        running: true
        repeat: true
        onTriggered: root.fetchNodes()
    }

    // Watch for config changes and restart timer
    onRefreshMinutesChanged: {
        refreshTimer.restart();
    }

    onApiKeyChanged: fetchNodes()
    onTagChanged: fetchNodes()
    onIncludeCompletedChanged: fetchNodes()

    Component.onCompleted: {
        fetchNodes();
    }

    function fetchNodes() {
        if (loading) return;
        loading = true;
        statusText = "Loading...";

        WorkFlowy.searchByTag(apiKey, tag, includeCompleted,
            function (nodes) {
                // Group nodes: each depth-0 node starts a new group
                var groups = [];
                var current = null;
                var totalNodes = 0;
                for (var i = 0; i < nodes.length; i++) {
                    var n = nodes[i];
                    var item = {
                        id: n.id,
                        name: WorkFlowy.colorizeTags(n.name || "", tagColor),
                        note: WorkFlowy.colorizeTags(n.note || "", tagColor),
                        completed: !!n.completed,
                        depth: n.depth || 0
                    };
                    if (item.depth === 0) {
                        current = [];
                        groups.push(current);
                    }
                    if (current) {
                        current.push(item);
                        totalNodes++;
                    }
                }
                nodeModel.clear();
                for (var g = 0; g < groups.length; g++) {
                    nodeModel.append({
                        groupIndex: g,
                        groupData: JSON.stringify(groups[g])
                    });
                }
                nodeCount = totalNodes;
                statusText = totalNodes + " node" + (totalNodes !== 1 ? "s" : "") + " found";
                loading = false;
            },
            function (errorMsg) {
                statusText = errorMsg;
                loading = false;
            }
        );
    }

    // Full representation (expanded view)
    Plasmoid.fullRepresentation: Item {
        Layout.preferredWidth: root.Layout.preferredWidth
        Layout.preferredHeight: root.Layout.preferredHeight
        Layout.minimumWidth: root.Layout.minimumWidth
        Layout.minimumHeight: root.Layout.minimumHeight

        // Background with configurable opacity
        Rectangle {
            anchors.fill: parent
            color: PlasmaCore.Theme.backgroundColor
            opacity: root.backgroundOpacity
        }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // Toolbar
        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 8
            Layout.rightMargin: 8
            Layout.topMargin: 6
            Layout.bottomMargin: 2
            spacing: 6

            // Tag label
            PlasmaComponents.Label {
                text: root.tag
                font.bold: true
                elide: Text.ElideRight
                Layout.fillWidth: true
            }

            // Pin button
            PlasmaComponents.ToolButton {
                icon.name: root.pinned ? "window-pin" : "window-unpin"
                ToolTip.text: root.pinned ? "Unpin" : "Pin on top"
                ToolTip.visible: hovered
                onClicked: {
                    root.pinned = !root.pinned;
                    plasmoid.configuration.pinned = root.pinned;
                }
            }

            // Settings button
            PlasmaComponents.ToolButton {
                icon.name: "configure"
                ToolTip.text: "Settings"
                ToolTip.visible: hovered
                onClicked: plasmoid.action("configure").trigger()
            }

            // Refresh button
            PlasmaComponents.ToolButton {
                icon.name: "view-refresh"
                ToolTip.text: "Refresh"
                ToolTip.visible: hovered
                enabled: !root.loading
                onClicked: root.fetchNodes()
            }
        }

        // Separator
        Rectangle {
            Layout.fillWidth: true
            height: 1
            color: PlasmaCore.Theme.textColor
            opacity: 0.15
        }

        // Loading indicator
        PlasmaComponents.BusyIndicator {
            Layout.alignment: Qt.AlignHCenter
            visible: root.loading && nodeModel.count === 0
            running: visible
        }

        // Empty state
        PlasmaComponents.Label {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.margins: 16
            visible: !root.loading && nodeModel.count === 0 && root.apiKey !== ""
            text: "No nodes matching \"" + root.tag + "\""
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            opacity: 0.6
            wrapMode: Text.WordWrap
        }

        // No API key state
        PlasmaComponents.Label {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.margins: 16
            visible: root.apiKey === ""
            text: "No API key configured.\nOpen settings to add your WorkFlowy API key.\n\nGet your key at:\nhttps://workflowy.com/api-key"
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            opacity: 0.6
            wrapMode: Text.WordWrap
        }

        // Node list (grouped: each top-level match + children = one card)
        ListView {
            id: nodeList
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: nodeModel.count > 0
            model: nodeModel
            clip: true
            spacing: 6

            ScrollBar.vertical: ScrollBar {
                active: true
            }

            delegate: Item {
                width: nodeList.width
                height: groupCard.height

                property var groupNodes: JSON.parse(groupData)

                Rectangle {
                    id: groupCard
                    anchors { left: parent.left; right: parent.right; leftMargin: 4; rightMargin: 4 }
                    height: groupColumn.implicitHeight + 8
                    radius: 6
                    color: {
                        var tc = PlasmaCore.Theme.textColor;
                        var alpha = groupIndex % 2 === 0 ? 0.04 : 0.08;
                        return Qt.rgba(tc.r, tc.g, tc.b, alpha);
                    }

                    Column {
                        id: groupColumn
                        anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: 4; bottomMargin: 4 }

                        Repeater {
                            model: groupNodes

                            delegate: Item {
                                width: groupColumn.width
                                height: rowContent.implicitHeight + 8

                                Rectangle {
                                    anchors.fill: parent
                                    anchors.leftMargin: 2
                                    anchors.rightMargin: 2
                                    radius: 4
                                    color: rowMouse.containsMouse
                                        ? Qt.rgba(PlasmaCore.Theme.highlightColor.r,
                                                  PlasmaCore.Theme.highlightColor.g,
                                                  PlasmaCore.Theme.highlightColor.b, 0.15)
                                        : "transparent"
                                }

                                MouseArea {
                                    id: rowMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        Qt.openUrlExternally("https://workflowy.com/#/q?q=" + encodeURIComponent(root.tag));
                                    }
                                }

                                ColumnLayout {
                                    id: rowContent
                                    anchors {
                                        left: parent.left
                                        right: parent.right
                                        top: parent.top
                                        margins: 4
                                        leftMargin: 8 + modelData.depth * 16
                                        rightMargin: 8
                                    }
                                    spacing: 2

                                    PlasmaComponents.Label {
                                        Layout.fillWidth: true
                                        text: modelData.name
                                        textFormat: Text.StyledText
                                        font.family: root.fontFamily || font.family
                                        font.pointSize: root.fontSize > 0 ? root.fontSize : font.pointSize
                                        font.bold: true
                                        font.strikeout: modelData.completed
                                        wrapMode: Text.WordWrap
                                    }

                                    PlasmaComponents.Label {
                                        Layout.fillWidth: true
                                        text: modelData.note
                                        textFormat: Text.StyledText
                                        visible: modelData.note !== ""
                                        font.family: root.fontFamily || font.family
                                        font.pointSize: root.fontSize > 0 ? Math.max(root.fontSize - 2, 6) : PlasmaCore.Theme.smallestFont.pointSize
                                        opacity: 0.7
                                        wrapMode: Text.WordWrap
                                        maximumLineCount: 3
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        // Separator
        Rectangle {
            Layout.fillWidth: true
            height: 1
            color: PlasmaCore.Theme.textColor
            opacity: 0.15
        }

        // Status bar
        PlasmaComponents.Label {
            Layout.fillWidth: true
            Layout.leftMargin: 10
            Layout.rightMargin: 10
            Layout.topMargin: 4
            Layout.bottomMargin: 6
            text: root.statusText
            font.pointSize: PlasmaCore.Theme.smallestFont.pointSize
            opacity: 0.5
            elide: Text.ElideRight
        }
    } // ColumnLayout
    } // Item

    // Compact representation (panel icon)
    Plasmoid.compactRepresentation: MouseArea {
        onClicked: plasmoid.expanded = !plasmoid.expanded

        PlasmaCore.IconItem {
            anchors.fill: parent
            source: "view-list-tree"
        }

        // Badge showing node count
        Rectangle {
            visible: root.nodeCount > 0
            anchors.right: parent.right
            anchors.top: parent.top
            width: Math.max(countLabel.implicitWidth + 6, height)
            height: countLabel.implicitHeight + 2
            radius: height / 2
            color: PlasmaCore.Theme.highlightColor

            PlasmaComponents.Label {
                id: countLabel
                anchors.centerIn: parent
                text: root.nodeCount
                font.pointSize: PlasmaCore.Theme.smallestFont.pointSize
                font.bold: true
                color: PlasmaCore.Theme.highlightedTextColor
            }
        }
    }

    Plasmoid.toolTipMainText: "WorkFlowy"
    Plasmoid.toolTipSubText: root.statusText
}
