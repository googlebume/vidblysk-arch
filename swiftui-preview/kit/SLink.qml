import QtQuick

/** Link(title, destination:). `openURL(url)` is the environment action: return true when you opened it yourself */
SControl {
    id: root
    property string text
    property string icon
    property url destination
    property string style: "body"
    property var openURL: null
    property bool visited: false
    signal opened(url destination)
    label: text
    role: Accessible.Link
    Accessible.description: destination
    cursorShape: Qt.PointingHandCursor
    implicitWidth: name.implicitWidth + (icon ? mark.width + row.spacing : 0) // Not from the row: it may be cut
    implicitHeight: row.implicitHeight
    onClicked: {
        if (!(openURL && openURL(destination))) Qt.openUrlExternally(destination);
        visited = true;
        opened(destination);
    }
    SFocusRing { shown: root.focusVisible; targetRadius: 3; gap: 0 }
    Row {
        id: row
        spacing: 4
        opacity: root.down ? 0.55 : 1
        SIcon { id: mark; visible: root.icon !== ""; anchors.verticalCenter: parent.verticalCenter; name: root.icon; size: Math.round(Theme.textSize(root.style) * 1.25); color: Theme.link }
        SText { id: name; text: root.text; style: root.style; color: Theme.link; width: Math.min(implicitWidth, root.width > 0 ? root.width - x : implicitWidth); elide: Text.ElideRight; font.underline: root.hovered || Theme.increaseContrast; Accessible.ignored: true }
    }
}
