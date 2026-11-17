import QtQuick

/**
 * NavigationStack(path:). `path` is an array of values; for each one `destination` makes a page and gets `value` and `stack`.
 * Pages may have: title, subtitle, titleShown (0 to 1, for a large title), backHidden. push(), pop(), popTo(), popToRoot(), or set `path`.
 * One number moves everything: `depth`. A finger can take it at any moment, also in the middle of an animation.
 */
FocusScope {
    id: root
    property Component rootPage: null
    property Component destination: null
    property var path: []
    property bool barVisible: true // Turn it off when the toolbar of the window shows the title and Back
    property bool interactivePop: true
    property real safeAreaTop: 0
    property color background: Theme.contentBg
    property var actions: [] // [{ icon, text, action }] at the trailing side of the bar
    property var cards: []
    readonly property alias depth: slide.value
    readonly property bool moving: slide.running || swipe.active
    property Item currentPage: null
    readonly property string title: currentPage?.title ?? ""
    readonly property string subtitle: currentPage?.subtitle ?? ""
    readonly property bool canGoBack: path.length > 0 && currentPage?.backHidden !== true
    readonly property real barHeight: barVisible ? 48 : 0
    readonly property real topInset: safeAreaTop + barHeight
    /** The pages behind, the nearest first: for the menu of a long press */
    readonly property var history: cards.slice(0, path.length).map((c, i) => ({ text: c.page?.title || Theme.tr("Назад"), action: () => root.popTo(i) })).reverse()
    clip: true
    Accessible.role: Accessible.Pane
    Accessible.name: title

    function push(value: var): void { path = [...path, value]; }
    function pop(): void { if (path.length) path = path.slice(0, -1); }
    function popTo(length: int): void { if (length < path.length) path = path.slice(0, Math.max(0, length)); }
    function popToRoot(): void { popTo(0); }

    onPathChanged: sync()
    Component.onCompleted: { sync(); slide.jump(path.length); }
    property var values: []
    function sync(): void {
        const same = (a, b) => a === b || JSON.stringify(a) === JSON.stringify(b);
        let keep = 0;
        while (keep < path.length && keep < values.length && same(path[keep], values[keep])) keep++;
        let list = cards;
        if (list.length === 0) list = [card.createObject(deck, { index: 0, page_: rootPage })];
        const grows = path.length > keep;
        if (grows) { for (const c of list.slice(keep + 1)) c.destroy(); list = list.slice(0, keep + 1); } // Another page takes this place
        for (let i = keep; i < path.length; i++) list = [...list, card.createObject(deck, { index: i + 1, value: path[i], page_: destination })];
        values = [...path];
        cards = list;
        currentPage = list[path.length].page;
        if (!swipe.active) slide.go(path.length);
        currentPage?.forceActiveFocus();
    }
    function clean(): void { // Pages that are gone
        if (cards.length <= path.length + 1) return;
        for (const c of cards.slice(path.length + 1)) c.destroy();
        cards = cards.slice(0, path.length + 1);
    }
    SNavSpring { id: slide; response: 0.42; dampingFraction: 1; onSettled: root.clean() }

    Component {
        id: card
        FocusScope {
            id: one
            property int index
            property var value: undefined
            property Component page_
            readonly property alias page: page.item
            readonly property real position: slide.value - index // 0 on top, below 0 still to the right, above 0 covered
            width: deck.width; height: deck.height
            z: index
            x: position <= 0 ? -position * width : -position * width * 0.3
            visible: position > -0.999 && position < 0.999
            enabled: index === root.path.length
            focus: enabled
            opacity: enabled ? slide.fade : 1
            Rectangle { anchors.fill: parent; color: root.background }
            Rectangle { // The edge throws a shadow on the page below
                visible: one.position < 0 && one.index > 0
                x: -16; width: 16; height: parent.height
                gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: "transparent" } GradientStop { position: 1; color: Qt.alpha(Theme.shadow, 0.3) } }
            }
            MouseArea { anchors.fill: parent; acceptedButtons: Qt.NoButton; onWheel: e => swipe.take(e) }
            Loader {
                id: page
                anchors.fill: parent
                focus: true
                Component.onCompleted: { // `value` must be there before the bindings of the page run
                    if (!one.page_) return;
                    sourceComponent = one.page_;
                    if (!item) return;
                    if ("stack" in item) item.stack = root;
                    if ("value" in item && one.value !== undefined) item.value = one.value;
                }
            }
            Rectangle { anchors.fill: parent; color: Theme.scrim; opacity: Math.max(0, Math.min(1, one.position)) * 0.5; visible: opacity > 0 }
        }
    }
    Item { id: deck; anchors.fill: parent }

    SNavSwipe {
        id: swipe
        property real from: 0
        enabled: root.interactivePop && (root.canGoBack || active)
        onBegan: { from = slide.value; slide.hold(); }
        onMoved: dx => {
            const to = from - dx / Math.max(1, root.width);
            slide.jump(to > root.path.length ? root.path.length + (to - root.path.length) * 0.15 : Math.max(root.path.length - 1, to));
        }
        onEnded: (dx, velocity) => {
            const speed = -velocity / Math.max(1, root.width), landing = slide.value + speed * 0.25;
            if (landing < root.path.length - 0.5) { slide.velocity = speed; root.path = root.path.slice(0, -1); if (!slide.running) slide.go(root.path.length, speed); }
            else slide.go(root.path.length, speed);
        }
    }

    // Bar: Back on glass, the title of the page on top
    Item {
        id: bar
        visible: root.barVisible
        y: root.safeAreaTop
        width: parent.width; height: root.barHeight
        SNavBack {
            id: back
            x: 10
            anchors.verticalCenter: parent.verticalCenter
            shown: root.canGoBack
            history: root.history
            backdrop: deck
            onTriggered: root.pop()
        }
        Repeater { // Titles fly with their pages, over a shorter way
            model: root.cards
            Column {
                required property var modelData
                required property int index
                readonly property real position: slide.value - index
                readonly property real room: bar.width - 2 * Math.max(56, extras.width + 18)
                x: (bar.width - width) / 2 - position * bar.width * 0.3
                anchors.verticalCenter: parent.verticalCenter
                opacity: Math.max(0, 1 - Math.abs(position) * 1.7) * (modelData?.page?.titleShown ?? 1)
                visible: opacity > 0
                SText { text: modelData?.page?.title ?? ""; emphasized: true; elide: Text.ElideRight; width: Math.min(implicitWidth, room); anchors.horizontalCenter: parent.horizontalCenter; Accessible.role: Accessible.Heading }
                SText { visible: text !== ""; text: modelData?.page?.subtitle ?? ""; style: "caption"; level: "secondary"; elide: Text.ElideRight; width: Math.min(implicitWidth, room); anchors.horizontalCenter: parent.horizontalCenter }
            }
        }
        Row {
            id: extras
            anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
            spacing: 8
            Repeater { model: root.actions; SButton { required property var modelData; icon: modelData.icon; label: modelData.text; buttonStyle: "glass"; borderShape: "circle"; height: 32; width: 32; backdrop: deck; onTriggered: modelData.action() } }
        }
    }
    Keys.onPressed: e => {
        const back = (e.key === Qt.Key_BracketLeft && e.modifiers & Qt.ControlModifier) || (e.key === Qt.Key_Left && e.modifiers & Qt.AltModifier) || e.key === Qt.Key_Back;
        if (back && canGoBack) { e.accepted = true; pop(); }
    }
}
