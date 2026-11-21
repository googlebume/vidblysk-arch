import qs.modules.common.widgets
import QtQuick

SourceChip {
    id: root
    property string displayText
    property string url
    text: displayText
    address: url
    Favicon {
        anchors.centerIn: parent
        size: 18
        url: root.url
        displayText: root.displayText
    }
}
