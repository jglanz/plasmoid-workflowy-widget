import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import org.kde.kirigami 2.5 as Kirigami

Kirigami.FormLayout {
    id: configPage

    property alias cfg_apiKey: apiKeyField.text
    property alias cfg_tag: tagField.text
    property alias cfg_refreshMinutes: refreshSpinner.value
    property alias cfg_includeCompleted: includeCompletedCheck.checked
    property alias cfg_pinned: pinnedCheck.checked
    property alias cfg_fontFamily: fontFamilyCombo.editText
    property alias cfg_fontSize: fontSizeSpinner.value
    property alias cfg_backgroundOpacity: opacitySlider.value

    // --- Account ---

    TextField {
        id: apiKeyField
        Kirigami.FormData.label: i18n("API Key:")
        echoMode: TextInput.Password
        placeholderText: i18n("Enter your WorkFlowy API key")
        Layout.fillWidth: true
    }

    Label {
        text: i18n("Get your API key at <a href='https://workflowy.com/api-key'>workflowy.com/api-key</a>")
        onLinkActivated: Qt.openUrlExternally(link)
        font.pointSize: Kirigami.Theme.smallFont.pointSize
        opacity: 0.7
    }

    Item { Kirigami.FormData.isSection: true }

    // --- Filtering ---

    TextField {
        id: tagField
        Kirigami.FormData.label: i18n("Tag filter:")
        placeholderText: i18n("#in-progress")
        Layout.fillWidth: true
    }

    SpinBox {
        id: refreshSpinner
        Kirigami.FormData.label: i18n("Refresh interval (minutes):")
        from: 1
        to: 60
        value: 5
    }

    CheckBox {
        id: includeCompletedCheck
        Kirigami.FormData.label: i18n("Show completed:")
        text: i18n("Include completed nodes")
    }

    Item { Kirigami.FormData.isSection: true }

    // --- Appearance ---

    ComboBox {
        id: fontFamilyCombo
        Kirigami.FormData.label: i18n("Font family:")
        Layout.fillWidth: true
        editable: true
        model: Qt.fontFamilies()
        Component.onCompleted: {
            if (cfg_fontFamily) {
                var idx = find(cfg_fontFamily);
                if (idx >= 0) currentIndex = idx;
            }
        }
    }

    SpinBox {
        id: fontSizeSpinner
        Kirigami.FormData.label: i18n("Font size (pt):")
        from: 0
        to: 72
        value: 0

        textFromValue: function(value) {
            return value === 0 ? i18n("Default") : value.toString();
        }
    }

    RowLayout {
        Kirigami.FormData.label: i18n("Background opacity:")
        spacing: 8

        Slider {
            id: opacitySlider
            Layout.fillWidth: true
            from: 0.0
            to: 1.0
            stepSize: 0.05
            value: 1.0
        }

        Label {
            text: Math.round(opacitySlider.value * 100) + "%"
            Layout.minimumWidth: 40
        }
    }

    Item { Kirigami.FormData.isSection: true }

    // --- Behavior ---

    CheckBox {
        id: pinnedCheck
        Kirigami.FormData.label: i18n("Pin on top:")
        text: i18n("Keep widget on top of other windows")
    }
}
