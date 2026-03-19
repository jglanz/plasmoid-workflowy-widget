import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Dialog {
    id: dialog
    title: "Settings"
    modal: true
    standardButtons: Dialog.Close
    anchors.centerIn: parent

    property var settings

    width: Math.min(480, parent ? parent.width - 40 : 480)

    contentItem: ScrollView {
        implicitHeight: Math.min(formGrid.implicitHeight + 20, 500)

        GridLayout {
            id: formGrid
            width: parent.width
            columns: 2
            columnSpacing: 12
            rowSpacing: 8

            // --- Account ---

            Label {
                text: "Account"
                font.bold: true
                Layout.columnSpan: 2
                Layout.bottomMargin: 2
            }

            Label { text: "API Key:"; Layout.alignment: Qt.AlignRight | Qt.AlignVCenter }
            TextField {
                echoMode: TextInput.Password
                text: dialog.settings.apiKey
                onTextEdited: dialog.settings.apiKey = text
                placeholderText: "Enter your WorkFlowy API key"
                Layout.fillWidth: true
            }

            Item { Layout.fillWidth: true }
            Label {
                text: "<a href='https://workflowy.com/api-key'>Get your key at workflowy.com/api-key</a>"
                onLinkActivated: (link) => Qt.openUrlExternally(link)
                font.pointSize: Math.max(font.pointSize - 2, 8)
                opacity: 0.7
            }

            // --- Filtering ---

            Rectangle {
                Layout.columnSpan: 2
                Layout.fillWidth: true
                Layout.topMargin: 4
                Layout.bottomMargin: 4
                height: 1
                color: palette.mid
            }

            Label {
                text: "Filtering"
                font.bold: true
                Layout.columnSpan: 2
                Layout.bottomMargin: 2
            }

            Label { text: "Tag filter:"; Layout.alignment: Qt.AlignRight | Qt.AlignVCenter }
            TextField {
                text: dialog.settings.tag
                onTextEdited: dialog.settings.tag = text
                placeholderText: "#in-progress"
                Layout.fillWidth: true
            }

            Label { text: "Refresh interval (min):"; Layout.alignment: Qt.AlignRight | Qt.AlignVCenter }
            SpinBox {
                from: 1
                to: 60
                value: dialog.settings.refreshMinutes
                onValueModified: dialog.settings.refreshMinutes = value
            }

            Label { text: "Show completed:"; Layout.alignment: Qt.AlignRight | Qt.AlignVCenter }
            CheckBox {
                text: "Include completed nodes"
                checked: dialog.settings.includeCompleted
                onToggled: dialog.settings.includeCompleted = checked
            }

            // --- Appearance ---

            Rectangle {
                Layout.columnSpan: 2
                Layout.fillWidth: true
                Layout.topMargin: 4
                Layout.bottomMargin: 4
                height: 1
                color: palette.mid
            }

            Label {
                text: "Appearance"
                font.bold: true
                Layout.columnSpan: 2
                Layout.bottomMargin: 2
            }

            Label { text: "Font family:"; Layout.alignment: Qt.AlignRight | Qt.AlignVCenter }
            ComboBox {
                id: fontFamilyCombo
                Layout.fillWidth: true
                editable: true
                model: Qt.fontFamilies()
                Component.onCompleted: {
                    if (dialog.settings.fontFamily) {
                        var idx = find(dialog.settings.fontFamily);
                        if (idx >= 0) currentIndex = idx;
                    }
                }
                onAccepted: dialog.settings.fontFamily = editText
                onActivated: dialog.settings.fontFamily = currentText
            }

            Label { text: "Font size (pt):"; Layout.alignment: Qt.AlignRight | Qt.AlignVCenter }
            SpinBox {
                from: 0
                to: 72
                value: dialog.settings.fontSize
                onValueModified: dialog.settings.fontSize = value
                textFromValue: (value) => value === 0 ? "Default" : value.toString()
            }

            Label { text: "Background opacity:"; Layout.alignment: Qt.AlignRight | Qt.AlignVCenter }
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Slider {
                    id: opacitySlider
                    Layout.fillWidth: true
                    from: 0.0
                    to: 1.0
                    stepSize: 0.05
                    value: dialog.settings.backgroundOpacity
                    onMoved: dialog.settings.backgroundOpacity = value
                }

                Label {
                    text: Math.round(opacitySlider.value * 100) + "%"
                    Layout.minimumWidth: 40
                }
            }

            // --- Behavior ---

            Rectangle {
                Layout.columnSpan: 2
                Layout.fillWidth: true
                Layout.topMargin: 4
                Layout.bottomMargin: 4
                height: 1
                color: palette.mid
            }

            Label {
                text: "Behavior"
                font.bold: true
                Layout.columnSpan: 2
                Layout.bottomMargin: 2
            }

            Label { text: "Pin on top:"; Layout.alignment: Qt.AlignRight | Qt.AlignVCenter }
            CheckBox {
                text: "Keep window on top of others"
                checked: dialog.settings.pinned
                onToggled: dialog.settings.pinned = checked
            }
        }
    }
}
