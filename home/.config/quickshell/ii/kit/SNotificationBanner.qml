import QtQuick

/**
 * Notifications in the top right corner. `post({ title, body, icon, tint, time, actions: [{ text, role, intent, action }], duration, action })`.
 * Add `source` and it flows out of this control, otherwise out of the edge of the window, as a drop of glass.
 * Older ones melt with the newest into one body and part on hover. A hover pauses the time, a swipe to the right throws away.
 */
Item {
    id: root
    property int count: list.count
    property real bannerWidth: 340
    property real duration: 6000 // 0: stays, as an alert style notification
    property real topInset: 14
    readonly property bool spread: (area.hovered || focusInside) && list.count > 0
    property bool focusInside: false
    property int serial: 0
    property var handlers: ({}) // Functions do not fit into a ListModel
    property var measured: ({})
    signal activated(int id)
    signal closed(int id)

    function post(note: var): int {
        const id = ++serial;
        handlers[id] = { actions: note.actions ?? [], action: note.action ?? null, source: note.source ?? null };
        list.insert(0, { uid: id, heading: note.title ?? "", words: note.body ?? "", symbol: note.icon ?? "notifications", shade: String(note.tint ?? Theme.accent), when: note.time ?? Theme.tr("зараз"), life: note.duration ?? duration, leaving: false });
        attach();
        return id;
    }
    function indexOf(id: int): int { for (let i = 0; i < list.count; i++) if (list.get(i).uid === id) return i; return -1; }
    function close(id: int): void { const i = indexOf(id); if (i >= 0) list.setProperty(i, "leaving", true); }
    function closeAll(): void { for (let i = 0; i < list.count; i++) list.setProperty(i, "leaving", true); }
    function drop(id: int): void {
        const i = indexOf(id);
        if (i < 0) return;
        list.remove(i); delete handlers[id]; delete measured[id];
        measured = Object.assign({}, measured);
        closed(id);
    }
    function attach(): void { let top = home; while (top && top.parent) top = top.parent; parent = top; x = 0; y = 0; z = 90000; }
    property Item home: null // As in SSheetPresenter: leaves the parent before a Column can mark it as not drawn
    property bool completed: false
    Component.onCompleted: { home = parent; parent = null; completed = true; }
    function topOf(index: int): real { // Place in the open stack
        let y = 0;
        for (let i = 0; i < index; i++) y += (measured[list.get(i).uid] ?? 70) + 8;
        return y;
    }

    transform: Translate { x: (root.parent?.width ?? 0) - root.width - 14; y: root.topInset } // A Column may have broken x and y
    width: Math.min(bannerWidth, (parent?.width ?? 400) - 28)
    height: !completed ? 1 : spread ? topOf(list.count) : list.count ? (measured[list.get(0).uid] ?? 70) + 16 : 0
    visible: !completed || list.count > 0
    ListModel { id: list }
    property real tight: spread ? 0 : 1 // 1: the stack is one body
    Behavior on tight { SSpring { response: 0.45; dampingFraction: 0.9; epsilon: 0.002 } }
    SGlassField { // All the banners and what they flow out of
        id: glass
        readonly property var notes: { cards.count; const all = []; for (let i = 0; i < cards.count; i++) all.push(cards.itemAt(i)); return all.filter(n => n); }
        // Covers the open stack and every source, and does not change on the way: its size is the size of the textures
        readonly property var reach: {
            let l = 0, t = -20, r = root.width + 40, b = Math.max(120, root.topOf(list.count) + 20);
            for (const n of notes) if (n.origin && (n.coming < 0.999 || n.leaving)) { const f = n.from; l = Math.min(l, f.x); t = Math.min(t, f.y); r = Math.max(r, f.x + f.width); b = Math.max(b, f.y + f.height); }
            return [Math.floor(l), Math.floor(t), Math.ceil(r), Math.ceil(b)];
        }
        x: reach[0]; y: reach[1]; width: reach[2] - reach[0]; height: reach[3] - reach[1]
        backdrop: Theme.backdrop
        blurRadius: 26
        body: Theme.dark ? 0.3 : 0.4
        melt: !Theme.liquidGlass ? 0 : 12 + 14 * root.tight + 40 * Math.max(0, ...notes.map(n => n.rootSize))
        pieces: {
            const all = [];
            for (const n of notes) {
                if (!n.visible || n.fade < 0.02) continue;
                const b = n.body;
                all.push({ box: [b.x - x, b.y - y, b.x - x + b.width, b.y - y + b.height], radius: Math.min(18 + 12 * n.rootSize, b.width / 2, b.height / 2), flow: [0, 0, 0, 0] });
                const r = n.rootSize, f = n.from; // The rest of the drop at the place where it hangs
                const w = f.width / 2 * (n.origin ? 0.35 + 0.65 * r : r), h = f.height / 2 * r, cx = f.x + f.width / 2 - x;
                const cy = n.origin ? (f.y > b.y ? f.y + h : f.y + f.height - h) - y : f.y + f.height / 2 - y; // Draws back to the edge it hangs on
                if (r > 0.03 && (!n.origin || Math.max(f.y - b.y - b.height, b.y - f.y - f.height) < 26)) all.push({ box: [cx - w, cy - h, cx + w, cy + h], radius: Math.min(w, h) });
            }
            return all.slice(0, 16);
        }
    }
    HoverHandler { id: area; margin: 6 }

    Repeater {
        id: cards
        model: list
        FocusScope {
            id: note
            required property int index
            required property int uid
            required property string heading
            required property string words
            required property string symbol
            required property string shade
            required property string when
            required property real life
            required property bool leaving
            readonly property var actions: root.handlers[uid]?.actions ?? []
            readonly property bool front: index === 0 || root.spread
            property bool here: false
            property real coming: here && !leaving ? 1 : 0
            readonly property bool dragging: swipe.active
            // Behind the first one: a little lower and smaller, three at most
            property real slot: root.spread ? root.topOf(index) : Math.min(index, 2) * 9
            property real depth: root.spread ? 0 : Math.min(index, 3)

            function remember(): void { root.measured[uid] = height; root.measured = Object.assign({}, root.measured); }
            Component.onCompleted: { here = true; remember(); }
            onHeightChanged: remember()
            z: 1000 - index
            width: root.width
            height: Math.max(58, column.implicitHeight + 22)
            y: slot
            x: slide.value
            // The drop: one side is ahead, the other follows, so it gets long on the way
            property real first: here && !leaving ? 1 : 0
            property real last: here && !leaving ? 1 : 0
            Behavior on first { SSpring { response: 0.4; dampingFraction: 0.74; epsilon: 0.001 } }
            Behavior on last { SSpring { response: 0.56; dampingFraction: 0.82; epsilon: 0.001 } }
            readonly property Item origin: root.handlers[uid]?.source ?? null
            readonly property rect from: {
                if (origin && origin.parent && root.parent && !leaving && coming < 0.999) { const p = origin.parent.mapToItem(root, origin.x, origin.y); return Qt.rect(p.x, p.y, origin.width, origin.height); }
                return Qt.rect(root.width + 6, height * 0.5 - 24, 28, 48); // Behind the edge of the window
            }
            readonly property bool drops: !Theme.reduceMotion && slide.value < 60
            readonly property rect body: { // What the glass draws
                const small = depth * 0.0225 * width, lerp = (a, b, t) => a + (b - a) * t;
                const l = small + x, r = width - small + x, t = y + depth * 3, b = y + height;
                if (!drops) return Qt.rect(l, t, r - l, b - t);
                const f = from, left = f.x + f.width / 2 > width / 2, a = left ? first : last, c = left ? last : first;
                const low = f.y > y, u = low ? first : last, d = low ? last : first;
                const x0 = lerp(f.x, l, a), x1 = lerp(f.x + f.width, r, c), y0 = lerp(f.y, t, u), y1 = lerp(f.y + f.height, b, d);
                return Qt.rect(x0, y0, Math.max(1, x1 - x0), Math.max(1, y1 - y0));
            }
            readonly property real rootSize: drops && Theme.liquidGlass ? Math.max(0, Math.min(1, coming * 12)) * Math.max(0, 1 - coming * 1.35) : 0
            readonly property real fade: (depth > 2.6 && !root.spread ? 0 : 1) * (Theme.reduceMotion ? coming : Math.min(1, coming * 10)) * (slide.value > width * 0.9 ? 0 : 1)
            readonly property real words1: Math.max(0, Math.min(1, coming * 2.2 - 1.1))
            opacity: 1
            visible: fade > 0.01
            enabled: !leaving
            Behavior on coming { SSpring { response: 0.45; dampingFraction: 0.86; epsilon: 0.001 } }
            Behavior on slot { enabled: note.here; SSpring { response: 0.38; dampingFraction: 0.9 } }
            Behavior on depth { SSpring { response: 0.38; epsilon: 0.002 } }
            onLeavingChanged: if (leaving) gone.start()
            Timer { id: gone; interval: Theme.duration(420); onTriggered: root.drop(note.uid) }
            Timer { // Starts again after a hover, as there was no time to read
                interval: Math.max(1, note.life); running: note.life > 0 && !root.spread && !note.leaving && !note.dragging
                onTriggered: root.close(note.uid)
            }
            SSheetMotion { id: slide; response: 0.4; dampingFraction: 0.9 }

            Accessible.role: Accessible.Notification
            Accessible.name: heading + ". " + words
            activeFocusOnTab: front
            onActiveFocusChanged: root.focusInside = activeFocus
            Keys.onDeletePressed: root.close(uid)
            Keys.onEscapePressed: root.close(uid)
            Keys.onReturnPressed: note.open()
            Keys.onSpacePressed: note.open()
            function open(): void { const h = root.handlers[uid]; root.activated(uid); root.close(uid); if (h?.action) h.action(); }

            SFocusRing { shown: note.activeFocus && !closer.activeFocus && !Array.from(buttons.children).some(b => b.activeFocus); targetRadius: 18 }
            MouseArea { id: plate; cursorShape: note.front ? Qt.PointingHandCursor : Qt.ArrowCursor; anchors.fill: parent; hoverEnabled: true; onClicked: note.front ? note.open() : undefined; onWheel: wheel => wheel.accepted = true }
            Item {
            id: face // Those behind are only glass
            anchors.fill: parent
            opacity: note.words1 * Math.max(0, 1 - note.depth * 2.2) * Math.max(0, 1 - Math.max(0, slide.value) / (width * 1.1))
            visible: opacity > 0.01
            scale: Math.min(1, note.body.width / Math.max(1, width))
            transform: Translate { x: note.drops ? note.body.x + note.body.width / 2 - note.x - note.width / 2 : 0; y: note.drops ? note.body.y + note.body.height / 2 - note.y - note.height / 2 - note.depth * 1.5 : 0 }
            Rectangle { anchors.fill: parent; radius: 18; color: plate.pressed ? Theme.fill2 : "transparent" }
            Rectangle {
                x: 12; y: 12; width: 34; height: 34; radius: 9
                color: note.shade
                SIcon { anchors.centerIn: parent; name: note.symbol; size: 21; filled: true; color: Theme.onColor(parent.color) }
            }
            Column {
                id: column
                x: 56; y: 11
                width: parent.width - x - 14
                spacing: 2
                Item {
                    width: parent.width; height: name.implicitHeight
                    SText { id: name; width: parent.width - time.implicitWidth - 8; text: note.heading; style: "headline"; elide: Text.ElideRight }
                    SText { id: time; anchors { right: parent.right; baseline: name.baseline } text: note.when; style: "subheadline"; level: "secondary" }
                }
                SText { width: parent.width; text: note.words; wrapMode: Text.Wrap; maximumLineCount: root.spread ? 6 : 2; elide: Text.ElideRight }
                Row {
                    id: buttons
                    visible: note.actions.length > 0 && note.front
                    topPadding: 6
                    spacing: 6
                    Repeater {
                        model: note.actions
                        SButton { required property var modelData; text: modelData.text; controlSize: "small"; borderShape: "capsule"; buttonRole: modelData.role ?? ""; intent: Theme.intentOfItem(modelData)
                            onTriggered: { const act = modelData.action; root.close(note.uid); if (act) act(); } }
                    }
                }
            }
            }
            SControl {
                id: closer
                x: -6; y: -6; width: 20; height: 20
                visible: root.spread && (plate.containsMouse || hovered || activeFocus || note.activeFocus)
                label: Theme.tr("Закрити сповіщення")
                onClicked: root.close(note.uid)
                Rectangle { anchors.fill: parent; radius: 10; color: closer.down ? Theme.mix(Theme.raisedBg, Theme.label, 0.25) : Theme.raisedBg; border.width: 1; border.color: Theme.separator
                    SIcon { anchors.centerIn: parent; name: "close"; size: 13; weight: 600 } SFocusRing { shown: closer.focusVisible } }
            }
            DragHandler {
                id: swipe
                target: null
                yAxis.enabled: false
                dragThreshold: 5
                onActiveChanged: {
                    if (active) return;
                    const v = slide.velocity(), end = slide.projected();
                    if (end > note.width * 0.45) { slide.animateTo(note.width + 40, Math.max(v, 500)); root.close(note.uid); } else slide.animateTo(0, v);
                }
                onCentroidChanged: if (active) { const d = centroid.scenePosition.x - centroid.scenePressPosition.x; slide.track(d < 0 ? slide.rubber(d, 60) : d); }
            }
        }
    }
}
