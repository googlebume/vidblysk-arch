import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.widgets

ColumnLayout {
    id: root
    signal accepted(string password)
    signal cancelled()
    Layout.fillWidth: true
    spacing: 8
    onVisibleChanged: {
        field.clear();
        if (visible) field.forceActiveFocus();
    }

    MaterialTextField {
        id: field
        Layout.fillWidth: true
        placeholderText: Translation.tr("Password")
        echoMode: TextInput.Password
        inputMethodHints: Qt.ImhSensitiveData
        onAccepted: if (text.length > 0) root.accepted(text)
        Keys.onEscapePressed: root.cancelled()
    }
    RowLayout {
        Layout.alignment: Qt.AlignRight
        spacing: 6
        DialogButton {
            buttonText: Translation.tr("Cancel")
            onClicked: root.cancelled()
        }
        DialogButton {
            primary: true
            enabled: field.text.length > 0
            buttonText: Translation.tr("Connect")
            onClicked: root.accepted(field.text)
        }
    }
}
