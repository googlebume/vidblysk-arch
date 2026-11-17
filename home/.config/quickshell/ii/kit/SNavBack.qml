import QtQuick

/** The Back button on glass. A long press or a right click opens the list of the pages behind. */
SControl {
    id: root
    property bool shown: true
    property var history: [] // Items of SMenu
    property Item backdrop: null
    property bool held: false
    signal triggered
    implicitWidth: 32
    implicitHeight: 32
    label: Theme.tr("Назад")
    enabled: shown
    opacity: shown ? 1 : 0
    visible: opacity > 0
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    scale: shown || Theme.reduceMotion ? 1 : 0.5 // Comes and leaves the same way
    plate: glass
    Behavior on opacity { NumberAnimation { duration: Theme.duration(180) } }
    Behavior on scale { SSpring { response: 0.32; dampingFraction: 0.66; epsilon: 0.001 } }
    onPressed: { held = false; if (history.length) wait.restart(); }
    onReleased: wait.stop()
    onClicked: if (!held) triggered()
    onRightClicked: if (history.length) menu.open(root)
    onDownChanged: if (!down) wait.stop()
    Timer { id: wait; interval: 380; onTriggered: { root.held = true; menu.press(root); } }
    SMenu { id: menu; items: root.history; label: Theme.tr("Історія") }
    SGlass { id: glass; anchors.fill: parent; radius: height / 2; backdrop: root.backdrop; blurRadius: 14 }
    Rectangle {
        anchors.fill: parent; radius: height / 2
        color: root.down ? Theme.fillPressed : root.hovered ? Theme.fill2 : "transparent"
        SFocusRing { shown: root.focusVisible }
    }
    SIcon { anchors.centerIn: parent; name: "chevron_left"; size: 21 }
}
