import QtQuick
import QtQuick.Window
import QtQuick.Templates as T

/** A glass popover under its source: grows from it, can be reversed half way. Used by the date and color pickers. */
T.Popup {
    id: root
    required property Item source
    property bool shown: false
    property real inset: 14
    property bool opaque: false // Theme.glassFill does not count, for a window that is glass itself: else the text would lie on two of them
    property real grow: shown || Theme.reduceMotion ? 1 : 0.7
    property point origin
    default property alias body: holder.data
    function toggle(): void { shown ? close() : open(); }
    function place(): void {
        const at = source.mapToItem(null, 0, 0), high = source.Window.height, wide = source.Window.width;
        const below = high - at.y - source.height, above = below < implicitHeight + 16 && at.y > below;
        if (Math.max(below, at.y) < implicitHeight + 16) { // No room above or below: to the side, or it would cover its source
            const right = at.x + source.width + 16 + implicitWidth <= wide || at.x < implicitWidth + 16;
            const top = Math.max(8, Math.min(high - implicitHeight - 8, at.y + source.height / 2 - implicitHeight / 2));
            x = right ? source.width + 8 : -implicitWidth - 8;
            y = top - at.y;
            origin = Qt.point(right ? 0 : implicitWidth, at.y + source.height / 2 - top);
            return;
        }
        const left = Math.max(8, Math.min(wide - implicitWidth - 8, at.x + source.width / 2 - implicitWidth / 2));
        x = left - at.x;
        y = above ? -implicitHeight - 8 : source.height + 8;
        origin = Qt.point(Math.max(20, Math.min(implicitWidth - 20, at.x + source.width / 2 - left)), above ? implicitHeight : 0);
    }

    parent: source
    padding: 0
    margins: 8
    implicitWidth: holder.childrenRect.width + inset * 2
    implicitHeight: holder.childrenRect.height + inset * 2
    // A click on the source toggles, so the press on it must not close first
    closePolicy: T.Popup.CloseOnEscape | T.Popup.CloseOnPressOutsideParent
    onAboutToShow: { place(); shown = true; }
    onAboutToHide: shown = false
    onImplicitHeightChanged: if (visible) place()
    // Holds the popup while the plate leaves. The plate has its own springs: a transition could not be redirected
    exit: Transition { PauseAnimation { duration: Theme.duration(170) } }
    Behavior on grow { enabled: !Theme.reduceMotion; SSpring { response: 0.3; dampingFraction: 0.82; epsilon: 0.001 } }

    contentItem: FocusScope {
        focus: true
        opacity: root.shown ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.duration(140) } }
        transform: Scale { origin.x: root.origin.x; origin.y: root.origin.y; xScale: root.grow; yScale: root.grow }
        SGlass { anchors.fill: parent; radius: Theme.radius.popup + 4; backdrop: Theme.backdrop; opaque: root.opaque }
        MouseArea { anchors.fill: parent; cursorShape: Qt.ArrowCursor; hoverEnabled: true; onWheel: event => event.accepted = true } // Nothing falls through to the page
        Item { id: holder; x: root.inset; y: root.inset; width: childrenRect.width; height: childrenRect.height }
    }
}
