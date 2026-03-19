import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Qt.labs.settings

import "../js/workflowy.js" as WorkFlowy

ApplicationWindow {
    id: root
    title: "WorkFlowy"
    width: 400
    height: 600
    visible: true
    color: "transparent"

    flags: Qt.Window | (appSettings.pinned ? Qt.WindowStaysOnTopHint : 0)

    readonly property real smallFontSize: Math.max(font.pointSize - 2, 8)

    Settings {
        id: appSettings
        category: "General"
        property string apiKey: ""
        property string tag: "#in-progress"
        property int refreshMinutes: 5
        property bool includeCompleted: false
        property bool pinned: false
        property string fontFamily: ""
        property int fontSize: 0
        property real backgroundOpacity: 1.0
    }

    // State
    property bool loading: false
    property string statusText: ""
    property int nodeCount: 0
    property bool ready: false

    // Vivid tag color that contrasts with the current theme background
    property string tagColor: {
        var bg = palette.window;
        var lum = 0.299 * bg.r + 0.587 * bg.g + 0.114 * bg.b;
        return lum > 0.5 ? "#C51162" : "#FF4081";
    }

    ListModel { id: nodeModel }

    Timer {
        id: refreshTimer
        interval: appSettings.refreshMinutes * 60 * 1000
        running: root.ready
        repeat: true
        onTriggered: root.fetchNodes()
    }

    Connections {
        target: appSettings
        function onRefreshMinutesChanged() { if (root.ready) refreshTimer.restart() }
        function onApiKeyChanged() { if (root.ready) root.fetchNodes() }
        function onTagChanged() { if (root.ready) root.fetchNodes() }
        function onIncludeCompletedChanged() { if (root.ready) root.fetchNodes() }
    }

    Component.onCompleted: {
        ready = true;
        fetchNodes();
    }

    function fetchNodes() {
        if (loading) return;
        loading = true;
        statusText = "Loading...";

        WorkFlowy.searchByTag(appSettings.apiKey, appSettings.tag, appSettings.includeCompleted,
            function (nodes) {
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

    // Background with configurable opacity
    Rectangle {
        anchors.fill: parent
        color: palette.window
        opacity: appSettings.backgroundOpacity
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

            Label {
                text: appSettings.tag
                font.bold: true
                elide: Text.ElideRight
                Layout.fillWidth: true
            }

            ToolButton {
                icon.name: appSettings.pinned ? "window-pin" : "window-unpin"
                ToolTip.text: appSettings.pinned ? "Unpin" : "Pin on top"
                ToolTip.visible: hovered
                onClicked: appSettings.pinned = !appSettings.pinned
            }

            ToolButton {
                icon.name: "configure"
                ToolTip.text: "Settings"
                ToolTip.visible: hovered
                onClicked: settingsDialog.open()
            }

            ToolButton {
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
            color: palette.windowText
            opacity: 0.15
        }

        // Loading indicator
        BusyIndicator {
            Layout.alignment: Qt.AlignHCenter
            visible: root.loading && nodeModel.count === 0
            running: visible
        }

        // Empty state: no matching nodes
        Label {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.margins: 16
            visible: !root.loading && nodeModel.count === 0 && appSettings.apiKey !== ""
            text: "No nodes matching \"" + appSettings.tag + "\""
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            opacity: 0.6
            wrapMode: Text.WordWrap
        }

        // Empty state: no API key
        Label {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.margins: 16
            visible: appSettings.apiKey === ""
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

            ScrollBar.vertical: ScrollBar { active: true }

            delegate: Item {
                width: nodeList.width
                height: groupCard.height

                required property int groupIndex
                required property string groupData
                property var groupNodes: JSON.parse(groupData)

                Rectangle {
                    id: groupCard
                    anchors { left: parent.left; right: parent.right; leftMargin: 4; rightMargin: 4 }
                    height: groupColumn.implicitHeight + 8
                    radius: 6
                    color: {
                        var tc = palette.windowText;
                        var alpha = parent.groupIndex % 2 === 0 ? 0.04 : 0.08;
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
                                        ? Qt.rgba(palette.highlight.r,
                                                  palette.highlight.g,
                                                  palette.highlight.b, 0.15)
                                        : "transparent"
                                }

                                MouseArea {
                                    id: rowMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        Qt.openUrlExternally("https://workflowy.com/#/q?q=" + encodeURIComponent(appSettings.tag));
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

                                    Label {
                                        Layout.fillWidth: true
                                        text: modelData.name
                                        textFormat: Text.StyledText
                                        font.family: appSettings.fontFamily || font.family
                                        font.pointSize: appSettings.fontSize > 0 ? appSettings.fontSize : font.pointSize
                                        font.bold: true
                                        font.strikeout: modelData.completed
                                        wrapMode: Text.WordWrap
                                    }

                                    Label {
                                        Layout.fillWidth: true
                                        text: modelData.note
                                        textFormat: Text.StyledText
                                        visible: modelData.note !== ""
                                        font.family: appSettings.fontFamily || font.family
                                        font.pointSize: appSettings.fontSize > 0 ? Math.max(appSettings.fontSize - 2, 6) : root.smallFontSize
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
            color: palette.windowText
            opacity: 0.15
        }

        // Status bar
        Label {
            Layout.fillWidth: true
            Layout.leftMargin: 10
            Layout.rightMargin: 10
            Layout.topMargin: 4
            Layout.bottomMargin: 6
            text: root.statusText
            font.pointSize: root.smallFontSize
            opacity: 0.5
            elide: Text.ElideRight
        }
    }

    SettingsDialog {
        id: settingsDialog
        settings: appSettings
    }
}
