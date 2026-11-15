import QtQuick

/** HelpLink(destination:) and HelpLink(anchor:): the round question mark. With `destination` it opens the page, otherwise only the signal. */
SControl {
    id: root
    property string destination
    property string anchor
    property bool opensExternally: true
    signal opened(string where)
    label: Theme.tr("Довідка")
    plate: plate
    role: Accessible.Link
    implicitWidth: Math.max(20, m.height - 6)
    implicitHeight: implicitWidth
    onClicked: { if (destination && opensExternally) Qt.openUrlExternally(destination); opened(destination || anchor); }
    SMenuPlate { id: plate; anchors.fill: parent; radius: width / 2; down: root.down; hovered: root.hovered; focusShown: root.focusVisible }
    SText { anchors.centerIn: parent; text: "?"; font.pixelSize: root.m.font + 1; font.weight: 600; color: plate.ink }
}
