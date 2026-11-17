import QtQuick

/**
 * .dropDestination(for:action:isTargeted:) and .onDrop(of:delegate:). Takes `types` from SDraggable and from other apps.
 * DropDelegate: `validate(session)`, `propose(session)` gives copy, move or forbidden, signals entered, updated, exited, dropped.
 */
Item {
    id: root
    property var types: ["item"]
    property var validate: session => true
    property var propose: session => session.external || session.wantsCopy ? "copy" : "move"
    property real radius: Theme.radius.control
    property bool showsHighlight: true
    property bool springLoading: false // .springLoadingBehavior(.enabled): hold over it to open it
    property real springDelay: 0.8
    readonly property bool isTargeted: area.containsDrag && session !== null && session.operation !== "forbidden"
    readonly property bool isRefused: area.containsDrag && session !== null && session.operation === "forbidden"
    property var session: null
    default property alias content: holder.data
    signal entered(var session)
    signal updated(var session, point at)
    signal exited
    signal dropped(var session, point at)
    signal springLoaded
    implicitWidth: holder.childrenRect.width
    implicitHeight: holder.childrenRect.height

    function takes(s: var): bool { return types.indexOf(s.type) >= 0 && validate(s); }
    function outside(event: var): var { // From another app
        const urls = event.hasUrls ? event.urls.map(u => u.toString()) : [];
        const files = urls.filter(u => u.startsWith("file:"));
        const type = files.length ? "file" : urls.length ? "url" : event.hasText ? "text" : "";
        stranger.items = files.length ? files : urls.length ? urls : event.hasText ? [event.text] : [];
        stranger.type = type;
        stranger.done = false;
        return stranger;
    }
    function enter(s: var): bool {
        session = s;
        s.operation = takes(s) ? propose(s) : "forbidden";
        entered(s);
        return s.operation !== "forbidden";
    }
    function leave(): void {
        if (!session) return;
        session.operation = "";
        session.acceptedCount = session.items.length;
        session = null;
        exited();
    }
    function perform(at: point): bool {
        if (!session || session.operation === "forbidden") { leave(); return false; }
        session.operation = propose(session); // Option counts at the time of the drop
        session.done = true;
        const s = session, picture = s.preview;
        session = null;
        Qt.callLater(() => { dropped(s, at); picture?.arrive(root); }); // The answer may remove the dragged view, which must finish its own work first
        return true;
    }
    SDragSession { id: stranger; external: true }
    DropArea {
        id: area
        anchors.fill: parent
        onEntered: drag => { const own = drag.source as SDragSession; if (!root.enter(own ?? root.outside(drag)) && !own) { drag.accepted = false; root.leave(); } }
        onPositionChanged: drag => {
            if (!root.session) return;
            if (root.session.operation !== "forbidden") root.session.operation = root.propose(root.session);
            root.updated(root.session, Qt.point(drag.x, drag.y));
        }
        onExited: root.leave()
        onDropped: drop => { if (root.perform(Qt.point(drop.x, drop.y))) drop.accept(Qt.CopyAction); else drop.accepted = false; }
    }
    Item { id: holder; anchors.fill: parent }
    Rectangle {
        anchors.fill: parent
        visible: root.showsHighlight && opacity > 0
        opacity: root.isTargeted && !flash.dark ? 1 : 0
        radius: root.radius
        color: Qt.alpha(Theme.accent, 0.14)
        border.width: 2
        border.color: Theme.accent
        Behavior on opacity { enabled: !flash.running; NumberAnimation { duration: Theme.duration(120) } }
    }
    Timer { // Blinks twice, then opens
        id: flash
        property int turn: 0
        readonly property bool dark: running && turn > 0 && turn % 2 === 1
        interval: turn === 0 ? root.springDelay * 1000 : 90
        repeat: true
        running: root.springLoading && root.isTargeted
        onRunningChanged: turn = 0
        onTriggered: if (++turn > 4) { root.springLoaded(); stop(); }
    }
}
