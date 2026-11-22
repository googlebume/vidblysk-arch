import QtQuick
import QtQuick.Layouts
import qs.kit

/**
 * Something is being read or done, for an unknown time
 */
RowLayout {
    id: root
    property alias text: words.text
    Layout.fillWidth: true
    Layout.leftMargin: 8
    spacing: 8
    SSpinner { size: 14 }
    SettingsNote {
        id: words
        Layout.leftMargin: 0
    }
}
