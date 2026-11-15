import QtQuick

/**
 * .popover(isPresented:attachmentAnchor:arrowEdge:). Flows out of `source` as a drop of glass and back into it, follows it, takes another edge when there is no room.
 * A source bigger than a control, such as a card or a widget, is never covered by the drop: the popover grows out of the tip of its arrow.
 * Content is any item with its own size. With `detachable` it can be pulled off and becomes a floating panel.
 */
SSheetPresenter {
    id: root
    property string arrowEdge: "bottom" // The edge of the source it stands at: top, bottom, leading, trailing
    property var attachmentAnchor: "bounds" // "bounds", or a UnitPoint: Qt.point(0.5, 1)
    property real padding: 14
    property bool detachable: false
    property bool detached: false
    property string background: "glass" // glass, solid
    default property alias body: inner.data
    readonly property alias card: card
    readonly property real arrowLength: 11
    readonly property real margin: 8
    property string usedEdge: arrowEdge
    property rect anchorRect
    property real spotX
    property real spotY
    property real arrowAt // From the start of the edge of the card
    property bool placed: false
    property bool fromTip: false

    modal: false
    closesOnOutsidePress: !detached
    trapsFocus: true
    holds: morph.active
    response: 0.34
    dampingFraction: 0.74
    onPresented: { detached = false; placed = false; place(); }

    function place(): void {
        const r = rectOf(source), p = attachmentAnchor;
        fromTip = Math.min(r.width, r.height) > 64;
        anchorRect = typeof p === "string" ? r : Qt.rect(r.x + r.width * p.x, r.y + r.height * p.y, 0, 0);
        if (detached) return;
        const w = card.width, h = card.height, a = anchorRect, need = arrowLength + 3 + margin;
        const free = { top: a.y - h - need, bottom: height - a.bottom - h - need, leading: a.x - w - need, trailing: width - a.right - w - need };
        const across = { top: "bottom", bottom: "top", leading: "trailing", trailing: "leading" };
        const tries = [arrowEdge, across[arrowEdge]].concat(Object.keys(free));
        const edge = tries.find(e => free[e] >= 0) ?? Object.keys(free).reduce((x, y) => free[x] > free[y] ? x : y);
        const side = edge === "leading" || edge === "trailing", gap = arrowLength + 3;
        const clamp = (v, lo, hi) => Math.max(lo, Math.min(Math.max(lo, hi), v));
        const cx = a.x + a.width / 2, cy = a.y + a.height / 2;
        const x = clamp(side ? (edge === "leading" ? a.x - w - gap : a.right + gap) : cx - w / 2, margin, width - w - margin);
        const y = clamp(!side ? (edge === "top" ? a.y - h - gap : a.bottom + gap) : cy - h / 2, margin, height - h - margin);
        const corner = morph.radius + arrowLength + 3;
        arrowAt = side ? clamp(cy - y, corner, h - corner) : clamp(cx - x, corner, w - corner);
        if (placed && edge !== usedEdge) { // Turns over: goes to the new side, not jumps
            offX.snap(offX.value + spotX - x); offX.animateTo(0);
            offY.snap(offY.value + spotY - y); offY.animateTo(0);
        }
        usedEdge = edge; spotX = x; spotY = y; placed = true;
        // The source was scrolled away or deleted
        if (isPresented && (!source || !source.visible || a.right < 0 || a.bottom < 0 || a.x > width || a.y > height)) dismiss();
    }
    FrameAnimation { running: root.visible; onTriggered: root.place() }
    SSheetMotion { id: offX; response: 0.36; dampingFraction: 0.86 }
    SSheetMotion { id: offY; response: 0.36; dampingFraction: 0.86 }
    SSheetMotion { id: freeX; response: 0.45; dampingFraction: 0.88 }
    SSheetMotion { id: freeY; response: 0.45; dampingFraction: 0.88 }

    SGlassMorph {
        id: morph
        anchors.fill: parent
        shown: root.isPresented && root.placed
        source: root.detached || root.fromTip ? null : root.source
        sourceRect: { // Inside the card, at the edge with the arrow
            if (root.detached || !root.fromTip) return Qt.rect(0, 0, 0, 0);
            const w = card.width * 0.24, h = card.height * 0.24, near = (at, own, size) => Math.max(0, Math.min(size - own, at - own / 2));
            return Qt.rect(card.x + (card.side ? (root.usedEdge === "leading" ? card.width - w : 0) : near(root.arrowAt, w, card.width)),
                card.y + (card.side ? near(root.arrowAt, h, card.height) : root.usedEdge === "top" ? card.height - h : 0), w, h);
        }
        sourceRadius: root.fromTip ? Theme.radius.small : -1
        response: root.fromTip ? 0.26 : 0.36
        together: root.fromTip
        panel: Qt.rect(card.x, card.y, card.width, card.height)
        radius: Math.min(Theme.radius.popup + 2, card.height / 2)
        backdrop: root.overOther ? null : Theme.backdrop
        solid: root.background === "solid" ? 1 : 0
        opaque: root.background === "solid" || root.dense
        property real reach: root.detached ? 0 : root.arrowLength
        Behavior on reach { SSpring { response: 0.25 } }
        arrow: ({ x: card.side ? (root.usedEdge === "leading" ? card.width : 0) : root.arrowAt, y: card.side ? root.arrowAt : (root.usedEdge === "top" ? card.height : 0),
            dx: card.side ? (root.usedEdge === "leading" ? 1 : -1) : 0, dy: card.side ? 0 : (root.usedEdge === "top" ? 1 : -1), length: reach })
    }
    Item {
        id: card
        readonly property real liquidWall: morph.radius // See SLiquid
        readonly property bool side: root.usedEdge === "leading" || root.usedEdge === "trailing"
        width: Math.min(inner.childrenRect.width + root.padding * 2, root.width - root.margin * 2)
        height: Math.min(inner.childrenRect.height + root.padding * 2, root.height - root.margin * 2)
        x: (root.detached ? freeX.value : root.spotX) + offX.value
        y: (root.detached ? freeY.value : root.spotY) + offY.value
        opacity: morph.contentOpacity
        transform: morph.contentTransform
        Behavior on width { enabled: root.placed && root.reveal > 0.9 && !Theme.reduceMotion; SSpring { response: 0.32 } }
        Behavior on height { enabled: root.placed && root.reveal > 0.9 && !Theme.reduceMotion; SSpring { response: 0.32 } }

        MouseArea { anchors.fill: parent; cursorShape: Qt.ArrowCursor; hoverEnabled: true; acceptedButtons: Qt.AllButtons; onWheel: wheel => wheel.accepted = true }
        Item { id: inner; x: root.padding; y: root.padding; width: childrenRect.width; height: childrenRect.height }
        SButton {
            visible: root.detached
            x: -8; y: -8
            icon: "close"; label: Theme.tr("Закрити"); controlSize: "small"; borderShape: "circle"; buttonStyle: "glassProminent"; tint: Theme.gray
            onTriggered: root.dismiss()
        }
        DragHandler {
            id: pull
            property point grab
            enabled: root.detachable && root.isPresented
            target: null
            dragThreshold: 5
            onActiveChanged: {
                if (active) { grab = Qt.point(card.x, card.y); if (root.detached) { freeX.snap(card.x); freeY.snap(card.y); } return; }
                if (!root.detached) { offX.animateTo(0); offY.animateTo(0); return; }
                const clamp = (v, hi) => Math.max(root.margin, Math.min(hi - root.margin, v));
                const vx = freeX.velocity(), vy = freeY.velocity(), ex = freeX.projected(), ey = freeY.projected();
                freeX.animateTo(clamp(ex, root.width - card.width), vx);
                freeY.animateTo(clamp(ey, root.height - card.height), vy);
            }
            onCentroidChanged: {
                if (!active) return;
                const dx = centroid.scenePosition.x - centroid.scenePressPosition.x, dy = centroid.scenePosition.y - centroid.scenePressPosition.y;
                if (!root.detached && Math.hypot(dx, dy) < 36) { offX.snap(offX.rubber(dx, 40)); offY.snap(offY.rubber(dy, 40)); return; } // Still holds by the arrow
                if (!root.detached) { // Comes off and catches up with the pointer
                    const lagX = card.x - grab.x - dx, lagY = card.y - grab.y - dy;
                    root.detached = true;
                    offX.snap(lagX); offX.animateTo(0); offY.snap(lagY); offY.animateTo(0);
                }
                freeX.track(grab.x + dx); freeY.track(grab.y + dy);
            }
        }
    }
}
