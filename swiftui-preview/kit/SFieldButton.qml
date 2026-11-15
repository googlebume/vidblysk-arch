import QtQuick

/** Small button inside a field: clear, show the password, open the list. A click leaves the focus in the text. */
SControl {
    id: root
    property string icon
    property real size: Math.round(m.icon * 1.25)
    property bool filled: false
    property color ink: Theme.label2
    property bool reachable: false // Tab stops here
    focusable: false
    activeFocusOnTab: reachable && enabled && visible
    Accessible.focusable: reachable
    implicitWidth: size
    implicitHeight: size
    plate: bed
    property bool liquidApart: true // No necks to the text beside
    // A capsule stretches with it, any other field stops it at the edge
    hull: { for (let at = parent; at; at = at.parent) if (at.gives !== undefined) return at.bed; return null; }
    Rectangle {
        id: bed
        anchors.fill: parent
        radius: Math.min(6, height / 3)
        color: root.down ? root.pressFill(Theme.fillPressed) : root.hovered ? Theme.fill : "transparent"
        Behavior on color { enabled: !root.down; SFade {} }
        SFocusRing { shown: root.focusVisible; gap: -2 }
    }
    SIcon { anchors.centerIn: parent; name: root.icon; size: root.m.icon; color: root.down && root.tells ? Theme.label : root.ink; filled: root.filled }
}
