import QtQuick
import QtQuick.Effects

/**
 * .sheet(isPresented:). Slides from the title bar, or flows out of `source` as a drop of glass that gets solid. With `detents` it stands at the bottom and is dragged.
 * Content goes into a padded area `contentWidth` wide. present(), dismiss(), dismissAttempted.
 */
SSheetPresenter {
    id: root
    property string sizing: "automatic" // .presentationSizing: automatic, fitted, form, page
    property size customSize: Qt.size(0, 0) // PresentationSizing.proposedSize
    property string placement: "automatic" // automatic, top, center, leading, trailing, bottom
    property var detents: [] // "medium", "large", 320 (.height), { fraction: 0.3 }, room => height
    property int selectedDetent: 0
    property string dragIndicator: "automatic" // automatic, visible, hidden
    property real cornerRadius: Theme.radius.sheet
    property string background: "automatic" // automatic, glass, or a name of SMaterial
    property color backgroundColor: Theme.raisedBg
    property color borderColor: Theme.increaseContrast ? Theme.controlBorder : Theme.separator
    property int backgroundInteraction: -1 // .enabled(upThrough:): index of the detent, -1: disabled
    property string contentInteraction: "automatic" // automatic and resizes: a drag anywhere moves the sheet; scrolls: only by the grabber
    property real padding: 20
    default property alias body: inner.data
    readonly property alias contentWidth: inner.width
    readonly property alias contentHeight: inner.height
    readonly property alias card: card

    readonly property real margin: 8
    readonly property bool atBottom: placement === "bottom" || (placement === "automatic" && detents.length > 0)
    readonly property bool atSide: placement === "leading" || placement === "trailing"
    readonly property bool grows: source !== null && placement === "automatic" && !atBottom
    readonly property real grown: Math.max(1, Math.min(1.5, Theme.textScale)) // Large text gets a wider sheet
    readonly property real wantedWidth: customSize.width || (sizing === "fitted" ? 1 : grown) * (atSide ? 340 : sizing === "page" ? 760 : sizing === "form" ? 520
        : sizing === "fitted" ? bodyWidth + padding * 2 : atBottom ? 620 : 440)
    property real bodyWidth: 0 // Measured apart from the bindings of the card, or they would form a loop
    property real bodyHeight: 0
    readonly property real innerHeight: bodyHeight + padding * 2 + (grabber.visible ? 14 : 0)
    readonly property real wantedHeight: customSize.height || (sizing === "page" ? height * 0.85 : innerHeight)
    readonly property real room: height - margin - 24 // .large leaves a strip of the window
    readonly property var stops: (detents.length ? detents : [wantedHeight]).map(d => Math.max(80, Math.min(room,
        typeof d === "function" ? d(room) : d === "medium" ? room * 0.5 : d === "large" ? room : typeof d === "object" ? room * d.fraction : Number(d))))
    readonly property real lowest: Math.min(...stops)
    readonly property real highest: Math.max(...stops)
    readonly property real gone: -margin - 30
    property bool dragging: false
    property real recede: covered ? 1 : 0 // A sheet over a sheet pushes the first one back
    readonly property real shift: Theme.reduceMotion ? 1 : reveal

    modal: !(atBottom && backgroundInteraction >= selectedDetent)
    dimAmount: Math.max(0, Math.min(1, atBottom && !Theme.reduceMotion ? lift.value / Math.max(1, lowest) : reveal))
    holds: (atBottom && lift.running) || morph.active
    dampingFraction: grows ? 0.86 : 1
    response: grows ? 0.42 : 0.4
    Behavior on recede { SSpring { response: 0.4; epsilon: 0.001 } }

    onPresented: if (atBottom) Theme.reduceMotion ? lift.snap(stops[selectedDetent]) : (lift.running || lift.snap(gone), lift.animateTo(stops[selectedDetent]))
    onDismissed: if (atBottom && !Theme.reduceMotion && lift.target !== gone) lift.animateTo(gone)
    onSelectedDetentChanged: if (isPresented && atBottom && !dragging) lift.animateTo(stops[selectedDetent])
    onStopsChanged: if (isPresented && atBottom && !dragging) lift.animateTo(stops[Math.min(selectedDetent, stops.length - 1)])
    onDismissAttempted: if (!dragging) nudge.animateTo(0, 520)

    /** To the next detent, from the highest to the lowest */
    function cycleDetent(step: int): void {
        const order = stops.map((h, i) => [h, i]).sort((a, b) => a[0] - b[0]).map(p => p[1]);
        const at = order.indexOf(selectedDetent) + step;
        selectedDetent = order[step > 0 && at >= order.length ? 0 : Math.max(0, at)];
    }
    function release(): void {
        const v = lift.velocity(), end = lift.projected();
        let best = 0;
        stops.forEach((h, i) => { if (Math.abs(h - end) < Math.abs(stops[best] - end)) best = i; });
        const leaves = end < lowest * 0.5;
        dragging = false;
        if (leaves && !interactiveDismissDisabled) {
            lift.animateTo(gone, v);
            return dismiss();
        }
        lift.animateTo(stops[best], v);
        selectedDetent = best;
        if (leaves) dismissAttempted();
    }
    SSheetMotion { id: lift; response: 0.4; dampingFraction: 0.86 }
    SSheetMotion { id: nudge; response: 0.22; dampingFraction: 0.35 }

    SGlassMorph {
        id: morph
        anchors.fill: parent
        shown: root.isPresented && root.grows && root.bodyHeight > 0
        source: root.grows ? root.source : null
        panel: root.grows ? Qt.rect(card.x, card.y, card.width, card.height) : Qt.rect(0, 0, 0, 0)
        radius: root.cornerRadius
        backdrop: root.overOther ? null : Theme.backdrop
        solid: root.background === "automatic" ? 1 : 0
        opaque: root.dense
        plain: root.backgroundColor
        depth: 30
        response: 0.44; dampingFraction: 0.84
        transform: Scale { origin.x: card.x + card.width / 2; origin.y: card.y + card.height / 2; xScale: 1 - 0.05 * root.recede; yScale: xScale }
    }
    Item {
        id: card
        readonly property real liquidWall: root.cornerRadius // See SLiquid
        readonly property real restX: root.placement === "leading" ? root.margin : root.placement === "trailing" ? root.width - width - root.margin : (root.width - width) / 2
        readonly property real restY: root.atSide ? root.margin : root.placement === "center" || root.grows ? (root.height - height) / 2 : 12
        width: Math.round(Math.min(root.wantedWidth, root.width - root.margin * 2))
        height: Math.round(root.atBottom ? Math.max(root.lowest, lift.value) : root.atSide ? root.height - root.margin * 2 : Math.min(root.wantedHeight, root.height - 24))
        x: root.placement === "leading" ? root.lerp(-width - 24, restX, root.shift) : root.placement === "trailing" ? root.lerp(root.width + 24, restX, root.shift)
            : restX + nudge.value
        y: root.atBottom ? root.height - root.margin - lift.value
            : root.atSide || root.placement === "center" || root.grows ? restY : root.lerp(-height - 24, restY, root.shift)
        scale: (root.placement === "center" ? root.lerp(0.92, 1, root.shift) : 1) * (1 - 0.05 * root.recede)
        opacity: Theme.reduceMotion || root.placement === "center" ? Math.min(1, root.reveal) : root.grows ? morph.contentOpacity : 1
        transform: root.grows ? [morph.contentTransform] : []
        transformOrigin: root.atBottom ? Item.Bottom : Item.Center

        // Without a backdrop Theme.glassFill counts for the plain sheet too
        readonly property bool hollow: root.background === "automatic" && !root.grows && !root.dense && Theme.glassHollow && (root.overOther || Theme.backdrop === null)
        SGlassShade { visible: card.hollow; radius: root.cornerRadius; blur: 44; drop: 14 }
        SShadow {
            anchors.fill: parent
            visible: !card.hollow && root.background !== "glass" && !root.grows
            radius: root.cornerRadius; blur: 44; offset.y: 14; color: Theme.shadow
        }
        Rectangle {
            anchors.fill: parent
            visible: root.background === "automatic" && !root.grows
            radius: root.cornerRadius
            color: card.hollow ? Qt.alpha(root.backgroundColor, root.backgroundColor.a * Theme.glassFillThick) : root.backgroundColor
            border.width: 1; border.color: root.borderColor
        }
        SGlass { anchors.fill: parent; visible: root.background === "glass" && !root.grows; radius: root.cornerRadius; backdrop: root.overOther ? null : Theme.backdrop; opaque: root.dense }
        SMaterial {
            anchors.fill: parent
            visible: root.background !== "glass" && root.background !== "automatic"
            opacity: root.grows ? morph.smooth(0.8, 1, morph.progress) : 1
            material: visible ? root.background : "regular"; radius: root.cornerRadius; backdrop: root.overOther ? null : Theme.backdrop
        }
        MouseArea { anchors.fill: parent; cursorShape: Qt.ArrowCursor; hoverEnabled: true; acceptedButtons: Qt.AllButtons; onWheel: wheel => wheel.accepted = true } // Nothing falls through the card
        Flickable {
            id: scroller
            anchors.fill: parent
            anchors.topMargin: grabber.visible ? 14 : 0
            contentHeight: root.bodyHeight + root.padding * 2
            interactive: contentHeight > height + 1 && (!root.atBottom || root.contentInteraction === "scrolls")
            boundsBehavior: Flickable.StopAtBounds
            clip: contentHeight > height + 1
            Item {
                id: inner
                x: root.padding; y: root.padding
                width: root.sizing === "fitted" ? root.bodyWidth : card.width - root.padding * 2
                onChildrenRectChanged: Qt.callLater(measure)
                Component.onCompleted: measure()
                function measure(): void { root.bodyWidth = childrenRect.width; root.bodyHeight = childrenRect.height; }
                height: scroller.height - root.padding * 2
            }
            WheelHandler { // A Flickable that is not dragged still scrolls
                enabled: !scroller.interactive && scroller.contentHeight > scroller.height + 1
                onWheel: event => scroller.contentY = Math.max(0, Math.min(scroller.contentHeight - scroller.height, scroller.contentY - event.angleDelta.y / 2))
            }
        }
        SControl {
            id: grabber
            visible: root.atBottom && (root.dragIndicator === "visible" || (root.dragIndicator === "automatic" && root.detents.length > 1))
            anchors.horizontalCenter: parent.horizontalCenter
            width: 80; height: 18
            label: Theme.tr("Розмір аркуша")
            focusable: root.detents.length > 1
            onClicked: root.cycleDetent(1)
            Keys.onUpPressed: root.cycleDetent(root.stops[root.selectedDetent] < root.highest ? 1 : 0)
            Keys.onDownPressed: root.cycleDetent(root.stops[root.selectedDetent] > root.lowest ? -1 : 0)
            Rectangle {
                anchors.centerIn: parent
                width: root.dragging ? 46 : 36; height: 5; radius: 2.5
                color: grabber.down || root.dragging ? Theme.label2 : grabber.hovered ? Theme.label3 : Theme.track
                Behavior on width { SSpring { response: 0.25; dampingFraction: 0.7 } }
                SFocusRing { shown: grabber.focusVisible }
            }
        }
        DragHandler {
            id: drag
            property real start
            target: null
            enabled: root.atBottom && root.isPresented
            xAxis.enabled: false
            dragThreshold: 4
            onActiveChanged: {
                if (active) {
                    // `scrolls` leaves the content to its own gestures
                    if (root.contentInteraction === "scrolls" && centroid.pressPosition.y > 48) { ignored = true; return; }
                    ignored = false; start = lift.value; root.dragging = true;
                } else if (root.dragging) root.release();
            }
            property bool ignored: false
            onCentroidChanged: {
                if (!active || ignored || !root.dragging) return;
                let h = start - centroid.scenePosition.y + centroid.scenePressPosition.y;
                if (h > root.highest) h = root.highest + lift.rubber(h - root.highest, root.height);
                else if (h < root.lowest && root.interactiveDismissDisabled) h = root.lowest + lift.rubber(h - root.lowest, root.height * 0.5);
                lift.track(h);
            }
        }
    }
}
