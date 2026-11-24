import QtQuick
import qs.kit

/** The bezel of every text field. A field shows the ring after a click too: it says where the typing goes. */
Rectangle {
    property bool focused: false
    property bool pointed: false
    property bool inner: false // For a field that clips: the ring stays inside
    radius: Math.min(Theme.radius.control, height / 2)
    color: Theme.controlBg
    border.width: 1
    border.color: pointed && !focused ? Theme.label3 : Theme.controlBorder
    Behavior on border.color { SFade {} }
    FocusRing {
        shown: parent.focused
        gap: parent.inner ? -3 : 1
    }
}
