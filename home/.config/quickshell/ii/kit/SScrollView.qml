import QtQuick

/**
 * ScrollView of macOS: overlay bars, momentum, rubber band, keyboard, snapping, bars in the safe area, pull to refresh, zoom.
 * Content goes in as children; vertical content may use `parent.width`. A gesture that starts at the end of the way goes to the outer view.
 */
FocusScope {
    id: root
    property string axes: "vertical" // vertical, horizontal, both
    default property alias content: holder.data
    property real contentWidth: -1 // -1: the size of the children
    property real contentHeight: -1
    property string scrollIndicators: "automatic" // automatic (overlay), visible (always, own place), hidden
    property var contentMargins: ({}) // .contentMargins: { top, bottom, leading, trailing } for the content
    property var indicatorMargins: ({}) // The same for .scrollIndicators
    property string scrollBounceBehavior: "basedOnSize" // always, basedOnSize, never
    property string scrollTargetBehavior: "" // "", paging, viewAligned
    property Item scrollTargetLayout: null // Its children are the targets of viewAligned
    property real defaultScrollAnchor: 0 // 0 top, 0.5 center, 1 bottom
    property bool scrollDisabled: false
    property bool scrollClipDisabled: false
    property bool dragWithMouse: false // As with a finger. macOS does not do it, but a hand tool does
    property Component topBar: null // .safeAreaBar(edge: .top)
    property Component bottomBar: null
    property real safeAreaTop: 0 // Height of a bar that is not ours: the toolbar of the window. The content goes under it
    property real safeAreaBottom: 0
    property string scrollEdgeEffectStyle: "soft" // soft, hard, hidden
    property color background: "transparent" // .scrollContentBackground
    property color edgeColor: background.a > 0 ? background : Theme.contentBg
    property bool refreshable: false
    property bool refreshing: false // The owner puts it back to false
    signal refreshRequested
    property real minimumZoom: 1
    property real maximumZoom: 1
    property alias zoomScale: zoomer.value
    property string label

    readonly property alias horizontal: ax
    readonly property alias vertical: ay
    readonly property alias contentOffsetX: ax.offset
    readonly property alias contentOffsetY: ay.offset
    readonly property alias viewport: viewport
    readonly property alias topBarItem: head.item
    readonly property string scrollPhase: ay.phase !== "idle" ? ay.phase : ax.phase
    readonly property real topInset: safeAreaTop + head.height + (contentMargins.top ?? 0) + (refreshing ? 44 : 0)
    readonly property real bottomInset: safeAreaBottom + foot.height + (contentMargins.bottom ?? 0)
    readonly property bool canX: axes !== "vertical"
    readonly property bool canY: axes !== "horizontal"
    readonly property bool legacy: scrollIndicators === "visible"
    readonly property real viewWidth: width - (legacy && canY ? 15 : 0)
    readonly property real viewHeight: height - (legacy && canX ? 15 : 0)

    /** Where a descendant of the content is, in the coordinates of the content */
    function placeOf(item: Item): point {
        let p = Qt.point(0, 0);
        for (let i = item; i && i !== holder; i = i.parent) p = Qt.point(p.x + i.x, p.y + i.y);
        return Qt.point(p.x * zoomer.last, p.y * zoomer.last);
    }
    /** ScrollViewProxy.scrollTo(id, anchor:). anchor 0 top, 0.5 center, 1 bottom, undefined: the shortest way */
    function scrollTo(item: Item, anchor: var, animated: bool): void {
        const p = placeOf(item);
        const one = (axis, start, size) => {
            const from = axis.offset + axis.insetStart, room = axis.view - axis.insetStart - axis.insetEnd;
            if (anchor !== undefined && anchor !== null) return start - axis.insetStart - (room - size) * anchor;
            return start < from ? start - axis.insetStart : start + size > from + room ? start + size - room - axis.insetStart : axis.offset;
        };
        if (canY) ay.scrollTo(one(ay, p.y, item.height * zoomer.last), animated);
        if (canX) ax.scrollTo(one(ax, p.x, item.width * zoomer.last), animated);
        faded(animated);
    }
    function scrollToEdge(edge: string): void { // top, bottom, leading, trailing
        if (edge === "top") ay.scrollTo(ay.minimum, true); else if (edge === "bottom") ay.scrollTo(ay.maximum, true);
        else if (edge === "leading") ax.scrollTo(ax.minimum, true); else ax.scrollTo(ax.maximum, true);
        faded(true);
    }
    function scrollToPoint(x: real, y: real, animated: bool): void {
        if (canX) ax.scrollTo(x, animated);
        if (canY) ay.scrollTo(y, animated);
        faded(animated);
    }
    function faded(animated: bool): void { if (animated && Theme.reduceMotion) blink.restart(); }
    function scrollIndicatorsFlash(): void { barX.flash(); barY.flash(); }
    /** .scrollTransition: 0 is fully inside, up to -1 at the start edge and 1 at the end edge */
    function transitionPhase(item: Item): real {
        const p = placeOf(item), axis = canY && axes !== "both" ? ay : ax, y = axis === ay;
        const start = (y ? p.y : p.x) - axis.offset, size = Math.max(1, (y ? item.height : item.width) * zoomer.last);
        if (start < 0) return Math.max(-1, start / size);
        return Math.max(0, Math.min(1, (start + size - axis.view) / size));
    }
    /** .onScrollVisibilityChange: what part of the item is seen, 0 to 1 */
    function visibleFraction(item: Item): real {
        const p = placeOf(item), x = p.x - ax.offset, y = p.y - ay.offset, w = Math.max(1, item.width * zoomer.last), h = Math.max(1, item.height * zoomer.last);
        return Math.max(0, Math.min(x + w, viewWidth) - Math.max(x, 0)) / w * Math.max(0, Math.min(y + h, viewHeight) - Math.max(y, 0)) / h;
    }
    /** Zoom to `scale` with the point (x, y) of the view staying under the pointer */
    function zoomTo(scale: real, x: real, y: real, animated: bool): void {
        zoomer.px = x; zoomer.py = y;
        const to = Math.max(minimumZoom, Math.min(maximumZoom, scale));
        if (animated) zoomer.go(to); else zoomer.jump(to);
    }

    implicitWidth: canX ? 300 : holder.childrenRect.width + (contentMargins.leading ?? 0) + (contentMargins.trailing ?? 0)
    implicitHeight: canY ? 200 : holder.childrenRect.height + topInset + bottomInset
    activeFocusOnTab: activeFocus || (!scrollDisabled && (ax.scrollable || ay.scrollable))
    Accessible.role: Accessible.Pane
    Accessible.name: label

    function targets(axis: SScrollAxis): var {
        if (!scrollTargetLayout) return [];
        const list = [];
        for (const child of scrollTargetLayout.children)
            if (child.width > 0 && child.height > 0 && child.visible && !(child instanceof Repeater)) { const p = placeOf(child); list.push((axis === ay ? p.y : p.x) - axis.insetStart); }
        return list;
    }
    function snapper(axis: SScrollAxis): var {
        if (scrollTargetBehavior === "paging") return (end, start) => {
            const page = axis.view, now = Math.round((start - axis.minimum) / page), next = Math.round((end - axis.minimum) / page);
            return axis.minimum + Math.max(now - 1, Math.min(now + 1, next)) * page; // Never more than one page at a time
        };
        if (scrollTargetBehavior === "viewAligned") return end => {
            const list = targets(axis);
            return list.length ? list.reduce((best, t) => Math.abs(t - end) < Math.abs(best - end) ? t : best) : end;
        };
        return null;
    }
    SScrollAxis {
        id: ax
        view: root.viewWidth
        content: root.canX ? (root.contentWidth >= 0 ? root.contentWidth : holder.childrenRect.x + holder.childrenRect.width) * zoomer.last : 0
        insetStart: root.contentMargins.leading ?? 0
        insetEnd: root.contentMargins.trailing ?? 0
        bounces: root.scrollBounceBehavior !== "never"
        snap: root.snapper(ax)
        steps: root.scrollTargetBehavior === "viewAligned" ? () => root.targets(ax) : null
    }
    SScrollAxis {
        id: ay
        view: root.viewHeight
        content: root.canY ? (root.contentHeight >= 0 ? root.contentHeight : holder.childrenRect.y + holder.childrenRect.height) * zoomer.last : 0
        insetStart: root.topInset
        insetEnd: root.bottomInset
        bounces: root.scrollBounceBehavior !== "never"
        anchor: root.defaultScrollAnchor
        snap: root.snapper(ay)
        steps: root.scrollTargetBehavior === "viewAligned" ? () => root.targets(ay) : null
        property bool pulled: false
        onOffsetChanged: if (root.refreshable && !root.refreshing && phase === "interacting" && offset < minimum - 56) pulled = true
        onPhaseChanged: if (phase !== "interacting" && pulled) { pulled = false; root.refresh(); }
    }
    function refresh(): void {
        if (!refreshable || refreshing) return;
        const resting = ay.offset <= ay.minimum + 1;
        refreshing = true;
        refreshRequested();
        if (resting) ay.scrollTo(ay.minimum, true); // Makes room for the spinner
    }
    SNavSpring {
        id: zoomer
        property real px: 0
        property real py: 0
        property real last: 1
        value: 1
        response: 0.35
        onValueChanged: { // The point under the pointer stays
            const k = value / last;
            last = value; // Sizes read `last`, so they are new before the offsets move
            if (k === 1) return;
            ax.touched = true; ay.touched = true;
            ax.offset = ax.clamp((ax.offset + px) * k - px);
            ay.offset = ay.clamp((ay.offset + py) * k - py);
        }
    }
    NumberAnimation { id: blink; target: viewport; property: "opacity"; from: 0.2; to: 1; duration: Theme.duration(160) }

    Rectangle { anchors.fill: parent; color: root.background }
    MouseArea { // Lies under the content, so inner views and controls get the wheel first
        id: wheelArea
        property bool owned: false // The gesture belongs to this view until its end
        property real lastAt: 0
        property real part: 0 // Of a notch, from a wheel with finer steps
        anchors.fill: parent
        acceptedButtons: root.maximumZoom > root.minimumZoom ? Qt.LeftButton : Qt.NoButton
        onWheel: e => root.wheel(e)
        onDoubleClicked: e => root.zoomTo(zoomer.value > root.minimumZoom * 1.05 ? root.minimumZoom : Math.min(root.maximumZoom, root.minimumZoom * 2), e.x, e.y, true) // Smart zoom
    }
    Timer { id: silence; onTriggered: root.endWheel() } // Not every device tells the end of a gesture
    function endWheel(): void {
        silence.stop();
        if (ax.phase === "interacting" && !ax.springing) ax.release();
        if (ay.phase === "interacting" && !ay.springing) ay.release();
    }
    function wheel(e: var): void {
        e.accepted = false;
        if (scrollDisabled) return;
        if (e.modifiers & Qt.ControlModifier) {
            if (maximumZoom <= minimumZoom) return;
            e.accepted = true;
            return zoomTo((zoomer.running ? zoomer.target : zoomer.value) * Math.pow(1.0015, e.angleDelta.y), e.x, e.y, true);
        }
        // Only fingers have phases. A wheel has pixels, too (Wayland), and its notch is not always 120: the compositor scales it
        const smooth = (e.phase ?? Qt.NoScrollPhase) !== Qt.NoScrollPhase || (e.angleDelta.x === 0 && e.angleDelta.y === 0);
        let dx = smooth ? -e.pixelDelta.x : -e.angleDelta.x / 120 * 56, dy = smooth ? -e.pixelDelta.y : -e.angleDelta.y / 120 * 56;
        if (canX && ((!canY && Math.abs(dy) > Math.abs(dx) && !smooth) || e.modifiers & Qt.ShiftModifier)) { if (dx === 0) dx = dy; dy = 0; }
        const now = Date.now(), fresh = now - wheelArea.lastAt > 140;
        if (e.phase === Qt.ScrollBegin && dx === 0 && dy === 0) { wheelArea.lastAt = 0; return; } // The next one shows the way
        if (e.phase === Qt.ScrollEnd) {
            e.accepted = wheelArea.owned;
            if (now - wheelArea.lastAt > 60) ax.velocity = ay.velocity = 0; // The fingers lay still before they were lifted
            return endWheel();
        }
        const seconds = Math.min(0.1, (now - wheelArea.lastAt) / 1000);
        wheelArea.lastAt = now;
        const free = (axis, d) => axis.scrollable && (d < 0 ? axis.offset > axis.minimum + 0.5 : d > 0 && axis.offset < axis.maximum - 0.5);
        const wants = (canX && free(ax, dx) && Math.abs(dx) >= Math.abs(dy)) || (canY && free(ay, dy) && Math.abs(dy) >= Math.abs(dx))
            || (canY && refreshable && dy < 0 && smooth) || (scrollBounceBehavior === "always" && smooth);
        if (fresh || !smooth) wheelArea.owned = wants;
        if (!wheelArea.owned) return;
        e.accepted = true;
        if (!smooth) {
            if (scrollTargetBehavior !== "") { // One target for a whole notch
                const d = dx || dy;
                wheelArea.part = fresh || d * wheelArea.part < 0 ? d : wheelArea.part + d;
                if (Math.abs(wheelArea.part) < 55) return;
                wheelArea.part = 0;
            }
            if (canX && dx) ax.notch(dx);
            if (canY && dy) ay.notch(dy);
            return;
        }
        if (canX && (ax.scrollable || scrollBounceBehavior === "always")) { if (ax.phase !== "interacting" || ax.springing) ax.begin(); ax.drag(dx, fresh ? 0 : seconds); }
        if (canY && (ay.scrollable || refreshable || scrollBounceBehavior === "always")) { if (ay.phase !== "interacting" || ay.springing) ay.begin(); ay.drag(dy, fresh ? 0 : seconds); }
        silence.interval = e.phase ? 1000 : 90; // With phases it is only for an end that got lost
        silence.restart();
    }

    Item {
        id: viewport
        width: root.viewWidth
        height: root.viewHeight
        clip: !root.scrollClipDisabled
        Item {
            id: holder
            x: -ax.offset
            y: -ay.offset
            width: root.canX ? childrenRect.width : root.viewWidth - ax.insetStart - ax.insetEnd
            height: root.canY ? childrenRect.height : root.viewHeight - ay.insetStart - ay.insetEnd
            scale: zoomer.last
            transformOrigin: Item.TopLeft
            Binding on x { when: !root.canX; value: ax.insetStart }
        }
        SSpinner { // Pull to refresh
            visible: root.refreshable && (root.refreshing || ay.over < -4) && root.topInset - ay.minimum >= 0
            running: root.refreshing
            anchors.horizontalCenter: parent.horizontalCenter
            y: root.safeAreaTop + head.height + 12
            size: 20
            opacity: root.refreshing ? 1 : Math.min(1, -ay.over / 56)
            rotation: root.refreshing ? 0 : -ay.over * 2
        }
    }
    DragHandler {
        id: finger
        property point last
        target: null
        enabled: !root.scrollDisabled
        acceptedDevices: root.dragWithMouse ? PointerDevice.AllDevices : PointerDevice.TouchScreen
        xAxis.enabled: root.canX
        yAxis.enabled: root.canY
        dragThreshold: 5
        onActiveChanged: {
            last = Qt.point(0, 0);
            if (active) { if (root.canX) ax.begin(); if (root.canY) ay.begin(); }
            else { if (root.canX) ax.release(-centroid.velocity.x); if (root.canY) ay.release(-centroid.velocity.y); }
        }
        onActiveTranslationChanged: {
            if (!active) return;
            const t = activeTranslation;
            if (root.canX && (ax.scrollable || root.scrollBounceBehavior === "always")) ax.drag(last.x - t.x, 0);
            if (root.canY && (ay.scrollable || root.refreshable || root.scrollBounceBehavior === "always")) ay.drag(last.y - t.y, 0);
            last = Qt.point(t.x, t.y);
        }
    }
    PinchHandler {
        target: null
        enabled: root.maximumZoom > root.minimumZoom
        property real from: 1
        onActiveChanged: if (active) from = zoomer.value
        onActiveScaleChanged: if (active) root.zoomTo(from * activeScale, centroid.position.x, centroid.position.y, false)
    }

    SScrollEdge {
        source: viewport
        width: viewport.width; height: root.safeAreaTop + head.height
        style: root.scrollEdgeEffectStyle
        background: root.edgeColor
        amount: root.scrollEdgeEffectStyle === "hidden" ? 0 : Math.max(0, Math.min(1, (ay.offset - ay.minimum) / 12))
    }
    SScrollEdge {
        source: viewport
        edge: "bottom"
        width: viewport.width; height: root.safeAreaBottom + foot.height
        anchors.bottom: viewport.bottom
        style: root.scrollEdgeEffectStyle
        background: root.edgeColor
        amount: root.scrollEdgeEffectStyle === "hidden" ? 0 : Math.max(0, Math.min(1, (ay.maximum - ay.offset) / 12))
    }
    Loader { id: head; y: root.safeAreaTop; width: viewport.width; height: item ? item.implicitHeight : 0; sourceComponent: root.topBar }
    Loader { id: foot; width: viewport.width; height: item ? item.implicitHeight : 0; anchors.bottom: viewport.bottom; anchors.bottomMargin: root.safeAreaBottom; sourceComponent: root.bottomBar }

    SScrollBar {
        id: barY
        axis: ay
        mode: root.legacy ? "legacy" : "overlay"
        visible: opacity > 0 && root.canY && root.scrollIndicators !== "hidden"
        anchors { right: parent.right; top: parent.top; bottom: viewport.bottom; topMargin: root.safeAreaTop + head.height + (root.indicatorMargins.top ?? 0); bottomMargin: root.safeAreaBottom + foot.height + (root.indicatorMargins.bottom ?? 0) }
    }
    SScrollBar {
        id: barX
        axis: ax
        vertical: false
        mode: root.legacy ? "legacy" : "overlay"
        visible: opacity > 0 && root.canX && root.scrollIndicators !== "hidden"
        anchors { left: parent.left; right: viewport.right; bottom: parent.bottom; leftMargin: root.indicatorMargins.leading ?? 0; rightMargin: root.indicatorMargins.trailing ?? 0 }
    }
    SFocusRing { shown: root.activeFocus && ring.byKeyboard; targetRadius: 4; gap: 0 }
    QtObject { id: ring; property bool byKeyboard: false }
    onActiveFocusChanged: ring.byKeyboard = false

    Keys.onPressed: e => {
        const command = e.modifiers & Qt.ControlModifier, option = e.modifiers & Qt.AltModifier;
        if (e.key === Qt.Key_Tab || scrollDisabled) return;
        const axis = canY ? ay : ax, page = Math.max(40, axis.view - axis.insetStart - axis.insetEnd - 32), base = axis.springing ? axis.goal : axis.offset;
        let to = null, sideways = null;
        if (e.key === Qt.Key_PageDown || (e.key === Qt.Key_Space && !(e.modifiers & Qt.ShiftModifier))) to = base + page;
        else if (e.key === Qt.Key_PageUp || e.key === Qt.Key_Space) to = base - page;
        else if (e.key === Qt.Key_Home) to = axis.minimum;
        else if (e.key === Qt.Key_End) to = axis.maximum;
        else if (canY && e.key === Qt.Key_Down) to = command ? ay.maximum : base + (option ? page : 40);
        else if (canY && e.key === Qt.Key_Up) to = command ? ay.minimum : base - (option ? page : 40);
        else if (canX && e.key === Qt.Key_Right) sideways = command ? ax.maximum : (ax.springing ? ax.goal : ax.offset) + 40;
        else if (canX && e.key === Qt.Key_Left) sideways = command ? ax.minimum : (ax.springing ? ax.goal : ax.offset) - 40;
        else if (command && e.key === Qt.Key_R && refreshable) { e.accepted = true; return refresh(); }
        else if (command && maximumZoom > minimumZoom && [Qt.Key_Plus, Qt.Key_Equal, Qt.Key_Minus, Qt.Key_0].includes(e.key)) {
            e.accepted = true;
            return zoomTo(e.key === Qt.Key_0 ? 1 : zoomer.target * (e.key === Qt.Key_Minus ? 1 / 1.4 : 1.4), viewWidth / 2, viewHeight / 2, true);
        } else return;
        e.accepted = true;
        ring.byKeyboard = true;
        const to2 = to ?? sideways, along = to !== null ? axis : ax;
        // A key moves to the next target, not to a place between two
        if (scrollTargetBehavior !== "" && ![Qt.Key_Home, Qt.Key_End].includes(e.key) && !command) along.notch(to2 - base >= 0 ? 1 : -1);
        else along.scrollTo(to2, true);
        faded(true);
    }
}
