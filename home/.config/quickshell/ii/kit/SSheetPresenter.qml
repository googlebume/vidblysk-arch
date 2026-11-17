import QtQuick

/**
 * Base of everything that is presented over the window: dimming, order, focus trap and return of focus, Escape, outside press.
 * Moves itself to the root of the window when it opens. Subclasses draw the card and read `reveal` (0…1).
 */
FocusScope {
    id: root
    property bool isPresented: false
    property bool modal: true // Blocks what is below
    property bool dims: modal
    property bool trapsFocus: true
    property bool takesFocus: true
    property bool interactiveDismissDisabled: false
    property bool closesOnOutsidePress: false
    property bool closesOnEscape: true
    property Item source: null // Grows from it, gets the focus back
    property Item initialFocus: null
    property real response: 0.38
    property real dampingFraction: 1
    property bool holds: false // A subclass still moves something
    property real reveal: isPresented ? 1 : 0
    property real dimAmount: Math.max(0, Math.min(1, reveal))
    property string label: ""
    default property alias layers: holder.data

    readonly property bool isPresenter: true
    property Item coveredBy: null
    readonly property bool covered: coveredBy !== null && coveredBy.isPresented && coveredBy.modal
    property bool opaque: false // Theme.glassFill does not count. For a program that shows it over its own content: the compositor blurs only what is behind the window
    readonly property bool dense: opaque || overOther // What is presented below is in the same window too
    property bool overOther: false // Something is presented below: glass cannot see it
    property Item lastFocus: null
    property bool lastByKeyboard: false
    signal presented
    signal dismissed
    signal closed // Its animation is over, nothing of it is on the screen. A Loader may drop it now; `visible` is false for a moment also while it is created
    signal outsidePressed(real x, real y) // Also when it stays open
    signal dismissAttempted // interactiveDismissDisabled stopped it: a good moment to ask about unsaved input

    function present(): void { isPresented = true; }
    function dismiss(): void { isPresented = false; }
    /** Closing by a gesture, a key or an outside press */
    function requestDismiss(): bool {
        if (interactiveDismissDisabled) { dismissAttempted(); return false; }
        dismiss();
        return true;
    }
    function lerp(a: real, b: real, at: real): real { return a + (b - a) * at; }
    function rectOf(item: Item): rect { // In the coordinates of the window
        if (!item || !parent) return Qt.rect(width / 2, height / 2, 0, 0);
        const at = item.parent ?? item, x = item.parent ? item.x : 0, y = item.parent ? item.y : 0; // From its parent: a pressed item swings, its place does not
        const a = at.mapToItem(parent, x, y), b = at.mapToItem(parent, x + item.width, y + item.height);
        return Qt.rect(a.x, a.y, b.x - a.x, b.y - a.y);
    }
    function attach(): void {
        let top = home;
        while (top && top.parent) top = top.parent;
        if (!top) return;
        const others = Array.from(top.children).filter(c => c.isPresenter && c !== root && c.isPresented);
        const below = others.sort((a, b) => b.z - a.z)[0] ?? null;
        overOther = others.some(o => o.modal);
        if (below) below.coveredBy = root;
        z = Math.max(1000, (below?.z ?? 1000) + 1);
        parent = top; x = 0; y = 0;
        coveredBy = null;
        const window = root.Window.window;
        lastFocus = window?.activeFocusItem ?? null;
        lastByKeyboard = lastFocus?.byKeyboard ?? false;
        if (takesFocus) (initialFocus ?? rest).forceActiveFocus(Qt.PopupFocusReason);
        opened = true;
        presented();
    }
    function detach(): void {
        if (activeFocus && lastFocus) {
            lastFocus.forceActiveFocus(Qt.PopupFocusReason);
            if (lastFocus && "byKeyboard" in lastFocus) lastFocus.byKeyboard = lastByKeyboard; // No ring after a click
        } else if (activeFocus) focus = false;
        lastFocus = null;
        dismissed();
    }

    // Size by bindings, not anchors: it may be declared inside a Row or a Flow
    width: completed ? parent?.width ?? 0 : 1
    height: completed ? parent?.height ?? 0 : 1
    // A Column or a Flow marks hidden children as not drawn, and the mark stays after they leave.
    // So it is visible until it is complete, then leaves its parent and waits without one
    property Item home: null
    readonly property bool onScreen: isPresented || holds || reveal > 0.002
    property bool opened: false
    visible: !completed || onScreen
    onOnScreenChanged: if (!onScreen) Qt.callLater(tellClosed)
    function tellClosed(): void { if (opened && !onScreen) { opened = false; closed(); } }
    Accessible.role: Accessible.Dialog
    Accessible.name: label
    onIsPresentedChanged: if (completed) toggle()
    function toggle(): void { isPresented ? attach() : detach(); }
    property bool completed: false
    Component.onCompleted: { home = parent; parent = null; completed = true; if (isPresented) toggle(); }
    Behavior on reveal { SSpring { response: root.response; dampingFraction: root.dampingFraction; epsilon: 0.001 } }

    Keys.onPressed: event => {
        const cancel = event.key === Qt.Key_Escape || (event.key === Qt.Key_Period && event.modifiers & Qt.ControlModifier);
        if (cancel && isPresented && closesOnEscape) { event.accepted = true; requestDismiss(); }
        else if (modal) event.accepted = true; // The window below does not hear the keys
    }
    Rectangle {
        anchors.fill: parent
        visible: root.dims
        color: Theme.scrim
        opacity: root.dimAmount * (root.overOther ? 0.45 : 1) // The one below is dimmed already
    }
    MouseArea {
        anchors.fill: parent
        enabled: root.isPresented && (root.modal || root.closesOnOutsidePress)
        hoverEnabled: root.modal
        cursorShape: root.modal ? Qt.ArrowCursor : undefined // Not over a window that stays in use. Never from undefined to an arrow: Qt takes that for no change
        acceptedButtons: Qt.AllButtons
        onPressed: event => {
            root.outsidePressed(event.x, event.y);
            if (!root.closesOnOutsidePress) return;
            // One press closes this and works on the thing below, but the source would open it again
            const s = root.rectOf(root.source);
            const own = root.source && event.x >= s.x && event.y >= s.y && event.x < s.x + s.width && event.y < s.y + s.height;
            if (root.requestDismiss() && !root.modal && !own) event.accepted = false;
        }
        onWheel: wheel => wheel.accepted = root.modal
    }
    Item { // Shift+Tab from the first control comes here
        id: first
        activeFocusOnTab: root.trapsFocus && root.isPresented
        onActiveFocusChanged: if (activeFocus) root.wrap(last.nextItemInFocusChain(false))
    }
    Item { // Has the focus until the first Tab. It is no stop itself, so Qt would leave the key to the presenter, which keeps all keys
        id: rest
        focus: true
        Keys.onTabPressed: event => { event.accepted = root.trapsFocus; if (root.trapsFocus) root.wrap(first.nextItemInFocusChain(true)); }
        Keys.onBacktabPressed: event => { event.accepted = root.trapsFocus; if (root.trapsFocus) root.wrap(last.nextItemInFocusChain(false)); }
    }
    Item { id: holder; anchors.fill: parent }
    Item {
        id: last
        activeFocusOnTab: root.trapsFocus && root.isPresented
        onActiveFocusChanged: if (activeFocus) root.wrap(first.nextItemInFocusChain(true))
    }
    function wrap(to: Item): void { (!to || to === first || to === last ? rest : to).forceActiveFocus(Qt.TabFocusReason); }
}
