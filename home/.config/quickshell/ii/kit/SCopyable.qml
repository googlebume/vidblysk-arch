import QtQuick

/**
 * .copyable, .cuttable, .pasteDestination, .onCopyCommand around a view that can have the focus. Text only.
 *
 *   SCopyable { copyable: () => row.text; cuttable: () => { remove(); return text; }; pasteDestination: text => add(text); … }
 *
 * Ctrl+C, Ctrl+X, Ctrl+V work while the focus is inside. The Edit menu can call copy(), cut(), paste().
 */
FocusScope {
    id: root
    property var copyable: null // function(): string
    property var cuttable: null // function(): string, removes the thing too
    property var pasteDestination: null // function(string)
    property var validator: null // function(string): bool, false refuses the text
    property real radius: 8
    property bool byKeyboard: false
    default property alias content: holder.data
    signal refused(string text)
    implicitWidth: holder.childrenRect.width
    implicitHeight: holder.childrenRect.height
    activeFocusOnTab: true
    onActiveFocusChanged: byKeyboard = activeFocus && !tap.pressed
    function give(source: var): bool { const t = source ? source() : ""; if (t) clipboard.copy(t); return !!t; }
    function copy(): bool { return give(copyable); }
    function cut(): bool { return give(cuttable); }
    function paste(): bool {
        const t = pasteDestination && clipboard.hasText ? clipboard.text() : "";
        if (t === "") return false;
        if (validator && !validator(t)) { refused(t); return false; }
        pasteDestination(t);
        return true;
    }
    // Before the shortcuts of a menu bar
    Keys.onShortcutOverride: event => event.accepted = event.matches(StandardKey.Copy) && copyable !== null || event.matches(StandardKey.Cut) && cuttable !== null || event.matches(StandardKey.Paste) && pasteDestination !== null
    Keys.onPressed: event => {
        event.accepted = event.matches(StandardKey.Copy) ? copyable !== null && (copy(), true) : event.matches(StandardKey.Cut) ? cuttable !== null && (cut(), true)
            : event.matches(StandardKey.Paste) ? pasteDestination !== null && (paste(), true) : false;
    }
    Accessible.role: Accessible.Grouping
    Accessible.focusable: true
    MouseArea { id: tap; anchors.fill: parent; onPressed: { root.forceActiveFocus(Qt.MouseFocusReason); root.byKeyboard = false; } }
    Item { id: holder; anchors.fill: parent }
    SFocusRing { shown: root.activeFocus; targetRadius: root.radius }
    SMenuClipboard { id: clipboard }
}
