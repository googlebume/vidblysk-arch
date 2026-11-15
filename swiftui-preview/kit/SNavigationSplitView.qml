import QtQuick

/**
 * NavigationSplitView: sidebar on floating glass, an optional list, detail. The edge of a column can be dragged within limits, further than
 * the limit it folds. A narrow view hides the sidebar and shows it over the detail; a very narrow one becomes a stack, `compactColumn` is on top.
 */
FocusScope {
    id: root
    property Component sidebar: null
    property Component content: null
    property Component detail: null
    property Component backdropContent: null // .backgroundExtensionEffect: a picture that goes on under the sidebar
    property string columnVisibility: "automatic" // automatic, all, doubleColumn (no sidebar with three columns), detailOnly
    property string navigationSplitViewStyle: "automatic" // automatic, balanced: the detail gives place; prominentDetail: it does not
    property var sidebarColumnWidth: ({ min: 160, ideal: 200, max: 300 }) // .navigationSplitViewColumnWidth
    property var contentColumnWidth: ({ min: 150, ideal: 200, max: 320 })
    property real detailMinimum: 240
    property real compactBelow: 460
    property string compactColumn: "sidebar" // sidebar, content, detail: .preferredCompactColumn
    property real topInset: 0 // The toolbar of the window
    property real buttonsEnd: 14 // The window buttons, the toggle stands after them
    property bool showsToggle: true // .toolbar(removing: .sidebarToggle)
    property color background: Theme.contentBg

    readonly property bool compact: width > 0 && width < compactBelow
    readonly property bool three: content !== null
    readonly property real gap: 8
    property real sidebarWidth: sidebarColumnWidth.ideal
    property real contentWidth: contentColumnWidth.ideal
    // Not enough room for all: the sidebar waits outside and comes over the detail
    readonly property bool tight: !compact && width < sidebarWidth + gap + (three && columnVisibility !== "detailOnly" ? contentWidth : 0) + detailMinimum
    readonly property bool floating: navigationSplitViewStyle === "prominentDetail" || tight
    property bool peeking: false
    readonly property bool sidebarShown: compact || (columnVisibility === "all" || columnVisibility === "automatic" ? !tight || peeking : false)
    readonly property bool contentShown: three && (compact || columnVisibility !== "detailOnly")
    readonly property real sidebarEnd: compact ? 0 : (sidebarWidth + gap) * side.value // The right edge of the glass
    readonly property real barInset: compact ? (backAt > 0 ? buttonsEnd + 40 : 0) : Math.max(showsToggle ? buttonsEnd + 38 : 0, sidebarEnd + 8) // Where the toolbar begins
    readonly property int backAt: compact ? order.indexOf(compactColumn) : 0
    readonly property var order: three ? ["sidebar", "content", "detail"] : ["sidebar", "detail"]
    readonly property alias sidebarItem: sideLoader.item
    readonly property alias contentItem_: middleLoader.item
    readonly property alias detailItem: detailLoader.item
    readonly property alias scene: scene
    clip: true

    onTightChanged: { peeking = false; }
    onSidebarShownChanged: side.go(sidebarShown ? 1 : 0)
    onContentShownChanged: middle.go(contentShown ? 1 : 0)
    onCompactColumnChanged: deck.go(order.indexOf(compactColumn))
    onCompactChanged: { deck.jump(order.indexOf(compactColumn)); side.jump(sidebarShown ? 1 : 0); middle.jump(contentShown ? 1 : 0); }
    Component.onCompleted: { side.jump(sidebarShown ? 1 : 0); middle.jump(contentShown ? 1 : 0); deck.jump(order.indexOf(compactColumn)); }
    function toggleSidebar(): void {
        if (compact) return;
        if (tight && columnVisibility !== "detailOnly" && columnVisibility !== "doubleColumn") peeking = !peeking;
        else if (sidebarShown) columnVisibility = three ? "doubleColumn" : "detailOnly";
        else { columnVisibility = "all"; if (tight) peeking = true; }
    }
    function show(column: string): void { compactColumn = column; if (floating && peeking) peeking = false; }
    function back(): void { if (compact && backAt > 0) compactColumn = order[backAt - 1]; }
    Keys.onPressed: e => { // Control+Command+S
        if (e.key === Qt.Key_S && e.modifiers & Qt.ControlModifier && e.modifiers & (Qt.MetaModifier | Qt.AltModifier)) { e.accepted = true; toggleSidebar(); }
        else if (e.key === Qt.Key_Escape && peeking) { e.accepted = true; peeking = false; }
        else if (e.key === Qt.Key_BracketLeft && e.modifiers & Qt.ControlModifier && backAt > 0) { e.accepted = true; back(); }
    }

    SNavSpring { id: side; value: 1; response: 0.4; dampingFraction: 0.92 }
    SNavSpring { id: middle; value: 1; response: 0.4; dampingFraction: 0.92 }
    SNavSpring { id: deck; response: 0.42 } // Compact: which column is on top, as in SNavigationStack
    function stackX(index: int): real { const p = deck.value - index; return p <= 0 ? -p * width : -p * width * 0.3; }
    function onStack(index: int): bool { return Math.abs(deck.value - index) < 0.999; }

    Item {
        id: scene // Everything the glass of the sidebar may show
        anchors.fill: parent
        Rectangle { anchors.fill: parent; color: root.background }
        Loader { anchors.fill: parent; sourceComponent: root.backdropContent; visible: !root.compact }
        FocusScope {
            id: middleColumn
            readonly property real start: root.floating ? 0 : root.sidebarEnd + (root.sidebarEnd > 0 ? root.gap * side.value : 0)
            visible: root.three && (root.compact ? root.onStack(1) : middle.value > 0.001)
            enabled: !root.compact || root.compactColumn === "content"
            x: root.compact ? root.stackX(1) : start - root.contentWidth * (1 - middle.value)
            width: root.compact ? root.width : root.contentWidth; height: parent.height
            z: root.compact ? 1 : 0
            Rectangle { anchors.fill: parent; color: root.background; visible: root.compact || root.backdropContent === null }
            Loader { id: middleLoader; anchors.fill: parent; sourceComponent: root.content }
            Rectangle { visible: !root.compact; anchors.right: parent.right; width: 1; height: parent.height; color: Theme.separator }
            Rectangle { anchors.fill: parent; visible: root.compact && opacity > 0; color: Theme.scrim; opacity: Math.max(0, deck.value - 1) * 0.5 }
        }
        FocusScope {
            id: detailColumn
            readonly property real start: middleColumn.start + (root.three ? root.contentWidth * middle.value : 0)
            visible: !root.compact || root.onStack(root.order.length - 1)
            enabled: !root.compact || root.compactColumn === "detail"
            x: root.compact ? root.stackX(root.order.length - 1) : start
            width: root.compact ? root.width : root.width - start; height: parent.height
            z: root.compact ? 2 : 0
            Rectangle { anchors.fill: parent; color: root.background; visible: root.compact }
            Loader { id: detailLoader; anchors.fill: parent; sourceComponent: root.detail }
        }
    }
    MouseArea { anchors.fill: parent; cursorShape: Qt.ArrowCursor; enabled: root.peeking && !root.compact; visible: enabled; onClicked: root.peeking = false } // A click beside the floating sidebar puts it away
    FocusScope {
        id: sidebarColumn
        visible: root.sidebar !== null && (root.compact ? root.onStack(0) : side.value > 0.001)
        enabled: root.compact ? root.compactColumn === "sidebar" : root.sidebarShown
        x: root.compact ? root.stackX(0) : root.gap - (root.sidebarWidth + root.gap * 2) * (1 - side.value)
        y: root.compact ? 0 : root.gap
        width: root.compact ? root.width : root.sidebarWidth; height: root.height - y * 2
        z: root.compact ? -1 : 1
        opacity: Theme.reduceMotion && !root.compact ? side.fade : 1
        SGlass { anchors.fill: parent; visible: !root.compact; radius: Theme.radius.window - 2; backdrop: root.compact || !sidebarColumn.visible ? null : scene; shadow: root.floating }
        Rectangle { anchors.fill: parent; visible: root.compact; color: Theme.groupedBg }
        Loader { id: sideLoader; anchors.fill: parent; focus: true; sourceComponent: root.sidebar }
        Rectangle { anchors.fill: parent; visible: root.compact && opacity > 0; color: Theme.scrim; opacity: Math.max(0, Math.min(1, deck.value)) * 0.5 }
    }
    Binding { target: scene; property: "z"; value: root.compact ? 1 : 0 }

    // Edges
    component Edge: MouseArea {
        id: edge
        property real size
        property var limits
        property real grab
        property real before // Folding by a drag must not leave the column at its limit
        property bool folds: true
        signal resized(real size)
        signal fold
        width: 9
        hoverEnabled: true
        preventStealing: true
        cursorShape: size <= limits.min ? Qt.SizeHorCursor : Qt.SplitHCursor
        onPressed: e => { glide.hold(); before = size; grab = mapToItem(root, e.x, 0).x - size; }
        onPositionChanged: e => {
            if (!pressed) return;
            const want = mapToItem(root, e.x, 0).x - grab;
            if (folds && want < limits.min * 0.55) { edge.fold(); edge.resized(before); }
            else edge.resized(Math.max(limits.min, Math.min(limits.max, want)));
        }
        onDoubleClicked: { glide.jump(size); glide.target = limits.ideal; }
        SSpringValue { id: glide; duration: 0.35; onValueChanged: if (running) edge.resized(value); onSettled: edge.resized(value) }
        Rectangle { anchors.centerIn: parent; width: 3; height: 36; radius: 2; color: Theme.label3; opacity: edge.pressed ? 1 : edge.containsMouse ? 0.7 : 0; Behavior on opacity { NumberAnimation { duration: Theme.duration(140) } } }
    }
    Edge {
        id: sideEdge
        visible: !root.compact && root.sidebar !== null && (root.sidebarShown || pressed)
        enabled: visible
        z: 2
        x: root.sidebarEnd - 4; y: 24; height: parent.height - 48
        size: root.sidebarWidth; limits: root.sidebarColumnWidth
        onResized: size => { root.sidebarWidth = size; if (!root.sidebarShown && !folded) root.toggleSidebar(); }
        property bool folded: false
        onFold: { folded = true; if (root.sidebarShown) root.toggleSidebar(); }
        onPositionChanged: if (mapToItem(root, mouseX, 0).x - grab >= limits.min * 0.55) folded = false
        onPressed: folded = false
    }
    Edge {
        visible: !root.compact && root.contentShown
        enabled: visible
        folds: false
        z: root.floating && root.sidebarShown ? 0 : 2
        x: detailColumn.x - 5; y: root.topInset; height: parent.height - y
        size: root.contentWidth; limits: root.contentColumnWidth
        onResized: size => root.contentWidth = size
    }
    SControl { // Rides on the edge of the sidebar and stays after the window buttons when it folds
        id: toggle
        z: 3
        visible: root.showsToggle && !root.compact && root.sidebar !== null
        width: 30; height: 30
        x: Math.max(root.buttonsEnd, root.sidebarEnd - width - 10)
        y: Math.max(6, (Math.max(48, root.topInset) - height) / 2)
        label: root.sidebarShown ? Theme.tr("Сховати бокову панель") : Theme.tr("Показати бокову панель")
        onClicked: root.toggleSidebar()
        plate: bed
        Rectangle { id: bed; anchors.fill: parent; radius: height / 2; color: toggle.down ? Theme.fillPressed : toggle.hovered ? Theme.fill : "transparent"; SFocusRing { shown: toggle.focusVisible; gap: -1 } }
        SIcon { anchors.centerIn: parent; name: "dock_to_right"; size: 19; color: Theme.label2; filled: root.sidebarShown }
    }
    SNavBack { z: 3; x: root.buttonsEnd; y: Math.max(6, (Math.max(48, root.topInset) - height) / 2); shown: root.compact && root.backAt > 0; onTriggered: root.back() }
    SNavSwipe {
        id: swipe
        anchors.fill: parent
        z: -5
        property real from
        enabled: root.compact && (root.backAt > 0 || active)
        onBegan: { from = deck.value; deck.hold(); }
        onMoved: dx => deck.jump(Math.max(root.backAt - 1, Math.min(root.backAt, from - dx / root.width)))
        onEnded: (dx, velocity) => {
            const speed = -velocity / root.width;
            if (deck.value + speed * 0.25 < root.backAt - 0.5) { deck.velocity = speed; root.back(); } else deck.go(root.backAt, speed);
        }
    }
}
