import QtQuick
import QtQuick.Templates as T
import "SMenuMotion.js" as Motion

/**
 * A cluster of quick actions in liquid glass. A round button swells and lets the actions out one after another: they are joined to it
 * while they are near, part, and melt back. Press, slide to an action and release, or click and choose. Up to 7 actions.
 *
 *   SQuickActions { icon: "add"; items: [{ icon: "photo_camera", text: "Фото", action: item => … }, … ]; onChosen: item => … }
 *   SQuickActions { contextual: true; items: [ … ]; Rectangle { … } }   // right click: a ring around the pointer
 *
 * Items: { icon, text, tint, enabled, action, role: "destructive", intent: destructive, change, create or info }. arrangement: automatic (an arc into the free space), ring, row, column.
 * Keyboard: Space opens, arrows, Home and End move, Enter chooses, Escape closes; Shift+F10 or the Menu key for the contextual one.
 */
FocusScope {
    id: root
    property var items: []
    property string icon: "add"
    property string label: Theme.tr("Швидкі дії")
    property string arrangement: "automatic"
    property bool contextual: false
    property real size: 52 // Of the button
    property real actionSize: 48
    property color tint: "transparent" // Of the button
    property Item backdrop: Theme.backdrop
    property Item under: null // What lies under the button at rest. It must not contain the button; null: plain, not transparent
    default property alias content: holder.data
    readonly property bool isOpen: opened
    readonly property var actions: items.slice(0, 7)
    readonly property alias hot: root.hotIndex
    readonly property alias surface: surface
    property bool opened: false
    readonly property bool taken: popup.visible && glass.ready // The cluster has the place of the button
    property int hotIndex: -1
    signal chosen(var item)

    implicitWidth: contextual ? holder.childrenRect.width : size
    implicitHeight: contextual ? holder.childrenRect.height : size

    // Place of the cluster, in the window
    property point origin
    property var slots: []
    function arrange(): void {
        const n = actions.length, W = popup.bounds.width, H = popup.bounds.height, d = actionSize, step = d + 15, list = [], c = origin;
        const how = arrangement !== "automatic" ? arrangement : contextual ? "ring" : "arc";
        if (how === "row" || how === "column") {
            const across = how === "row", first = (contextual ? 0 : size / 2) + d / 2 + 15, back = across ? c.x > W / 2 : c.y > H / 2;
            for (let i = 0; i < n; i++) { const far = (first + i * step) * (back ? -1 : 1); list.push(across ? Qt.point(c.x + far, c.y) : Qt.point(c.x, c.y + far)); }
        } else {
            // The free side: the whole circle, a half at an edge, a quarter in a corner
            const room = Math.max(76, step * n / (2 * Math.PI)) + d / 2 + 10;
            const left = c.x > room, right = c.x < W - room, up = c.y > room, down = c.y < H - room;
            let from = -90, span = 360;
            const sides = [left, right, up, down].filter(v => v).length;
            if (sides === 4 && how === "arc") { from = -180; span = 180; }
            else if (sides === 3) { span = 180; from = !left ? -90 : !right ? 90 : !up ? 0 : 180; }
            else if (sides <= 2) { span = 90; from = right && down ? 0 : left && down ? 90 : left && up ? 180 : 270; }
            const gaps = span === 360 ? n : Math.max(1, n - 1), radius = Math.max(contextual ? 72 : size / 2 + d / 2 + 24, step / 2 / Math.sin(Math.min(Math.PI / 2, span / gaps / 2 * Math.PI / 180)));
            for (let i = 0; i < n; i++) { const a = (from + (n === 1 && span < 360 ? span / 2 : span / gaps * i)) * Math.PI / 180; list.push(Qt.point(c.x + Math.cos(a) * radius, c.y + Math.sin(a) * radius)); }
        }
        slots = list.map(p => Qt.point(Motion.clamp(p.x, d / 2 + 8, W - d / 2 - 8), Motion.clamp(p.y, d / 2 + 8, H - d / 2 - 8)));
    }

    // One clock: x, y, size of each action and the size of the middle
    property var now: []
    property var speed: []
    property var aim: []
    property real age: 0
    readonly property real stagger: Motion.appear * 0.032 // Between two actions
    function goals(): var {
        const list = [], middle = contextual ? 22 : size;
        for (let i = 0; i < actions.length; i++) {
            const out = opened && (age >= i * stagger || !Theme.liquidGlass), s = slots[i] ?? origin, on = i === hotIndex;
            // The one under the pointer swells and leans to it, near enough to join with its neighbours
            const pull = on && byPointer && Theme.liquidGlass ? [Motion.rubber(pointer.x - s.x, 9), Motion.rubber(pointer.y - s.y, 9)] : [0, 0];
            list.push(out ? s.x + pull[0] : origin.x, out ? s.y + pull[1] : origin.y, out ? actionSize + (on ? pressing ? 12 : 8 : 0) : Math.min(middle, actionSize) * 0.55);
        }
        list.push(opened ? middle * (contextual ? 1 : 0.86) : contextual ? 0 : middle);
        return list;
    }
    function wake(): void {
        if (Theme.liquidGlass) { clock.running = popup.visible; return; }
        const g = goals();
        if (opened) now = g; // Calm: everything is in its place and only fades
        speed = g.map(() => 0);
    }
    FrameAnimation {
        id: clock
        running: false
        onTriggered: {
            const time = Math.min(frameTime, 0.05) / Theme.slow, g = root.goals(), n = root.now.slice(), v = root.speed.slice();
            root.age += time;
            const birth = root.opened && root.age < Motion.appear * 1.4, a = root.age <= time || root.aim.length !== g.length ? n.slice() : root.aim.slice(); // Born as softly as a menu, lively under the pointer
            const s = Motion.spring(Theme, birth ? Motion.appear : root.opened ? 0.32 : Motion.vanish, birth ? 0.88 : root.opened ? 0.78 : 1), lag = (birth ? Motion.appear * 0.11 : root.opened ? 0 : Motion.vanish * 0.07) * Theme.springPace;
            const moving = Motion.chase(n, v, a, g, g.map(() => s[0]), g.map(() => s[1]), g.map(() => lag), time) || root.opened && root.age < root.actions.length * root.stagger;
            root.now = n; root.speed = v; root.aim = a;
            running = moving;
            if (!moving && !root.opened) popup.close();
        }
    }
    onHotIndexChanged: wake()

    // Opening and choosing
    property point pointer
    property bool byPointer: false
    property bool pressing: false
    readonly property bool telling: Theme.actionColors && (pressing || !opened) // The one that is pressed, slid to or just chosen shows what it does, see `intent`
    property Item lastFocus: null
    property bool lastRing: false
    function open(): void { openAt(face.mapToItem(null, size / 2, size / 2)); }
    function openAt(p: point): void {
        if (!actions.length || !enabled) return;
        if (!opened) { lastFocus = root.Window.window?.activeFocusItem ?? null; lastRing = lastFocus?.byKeyboard === true; }
        fade.stop();
        const fresh = !popup.visible;
        popup.open();
        origin = p;
        arrange();
        hotIndex = -1; age = 0; byPointer = false; pressing = false; surface.last = null;
        opened = true;
        if (fresh) { now = goals().map((v, i, all) => i === all.length - 1 ? contextual ? 0 : size : i % 3 === 0 ? origin.x : i % 3 === 1 ? origin.y : actionSize * 0.5); speed = now.map(() => 0); }
        surface.forceActiveFocus(Qt.PopupFocusReason);
        wake();
    }
    function close(): void {
        if (!opened) return;
        opened = false;
        pressing = false;
        if (lastFocus) { lastFocus.forceActiveFocus(Qt.PopupFocusReason); if ("byKeyboard" in lastFocus) lastFocus.byKeyboard = lastRing; }
        wake();
        if (!Theme.liquidGlass) fade.restart();
    }
    Timer { id: fade; interval: Theme.duration(150) + 20; onTriggered: if (!root.opened) popup.close() }
    function choose(i: int): void {
        const item = actions[i];
        if (!opened || !item || item.enabled === false) return;
        close(); // The action does not wait for the glass
        if (item.action) item.action(item);
        chosen(item);
    }
    function indexAt(p: point): int { // Generous: the nearest one, a gap between two is never empty
        let best = -1, near = actionSize * 0.5 + 12;
        slots.forEach((s, i) => { const d = Math.hypot(p.x - s.x, p.y - s.y); if (d < near && actions[i]?.enabled !== false) { near = d; best = i; } });
        return best;
    }
    function follow(p: point): void {
        if (!opened) return;
        pointer = p; byPointer = true;
        const i = indexAt(p);
        if (i !== hotIndex) hotIndex = i; else if (i >= 0) wake();
    }
    function release(p: point): void { const i = indexAt(p); if (i >= 0) choose(i); else if (Math.hypot(p.x - origin.x, p.y - origin.y) > size / 2 + 8) close(); }
    function step(by: int): void {
        byPointer = false;
        let i = hotIndex;
        for (let k = 0; k < actions.length; k++) { i = i < 0 ? by > 0 ? 0 : actions.length - 1 : (i + by + actions.length) % actions.length; if (actions[i].enabled !== false) { hotIndex = i; return; } }
    }

    Item { id: holder; anchors.fill: parent }
    SMenuDrop { // The button at rest
        visible: !root.contextual && !root.taken
        backdrop: root.under
        area: Qt.rect(0, 0, face.width, face.height)
        drops: [{ x: 0, y: 0, w: face.width, h: face.height, r: face.width / 2, tint: root.tint }]
    }
    SControl {
        id: face
        visible: !root.contextual
        width: root.size; height: root.size
        label: root.label; role: Accessible.ButtonMenu
        focus: true
        liquid: false // The cluster itself is the answer
        plate: Rectangle { parent: face; width: face.width; height: width; radius: width / 2; opacity: root.taken ? 0 : 1; color: face.hovered && !root.taken ? Theme.fill2 : "transparent"; SFocusRing { shown: face.focusVisible } }
        property real since: 0
        property bool slid: false
        onPressed: { const byKey = keyDown; since = Date.now(); slid = false; root.open(); root.pressing = !byKey; if (byKey) root.step(1); }
        onPressPointChanged: {
            if (!root.pressing) return;
            const p = mapToItem(null, pressPoint.x, pressPoint.y);
            if (!slid && Math.hypot(p.x - root.origin.x, p.y - root.origin.y) < size / 2 + 4) return;
            slid = true;
            root.follow(p);
        }
        readonly property real size: root.size
        onReleased: { root.pressing = false; if (slid) root.release(mapToItem(null, pressPoint.x, pressPoint.y)); }
        onClicked: if (!root.opened && !slid && !popup.visible) root.open() // From a screen reader
        SIcon { anchors.centerIn: parent; name: root.icon; size: Math.round(root.size * 0.46); color: root.tint.a > 0 ? Theme.onColor(root.tint) : Theme.label; visible: !root.taken }
    }
    MouseArea {
        anchors.fill: parent
        enabled: root.contextual
        visible: enabled
        acceptedButtons: Qt.RightButton
        cursorShape: undefined // Without this every MouseArea sets an arrow over what is below
        property bool slid: false
        onPressed: event => { slid = false; root.openAt(mapToItem(null, event.x, event.y)); root.pressing = true; }
        onPositionChanged: event => { const p = mapToItem(null, event.x, event.y); if (!slid && Math.hypot(p.x - root.origin.x, p.y - root.origin.y) < 18) return; slid = true; root.follow(p); }
        onReleased: event => { root.pressing = false; if (slid) root.release(mapToItem(null, event.x, event.y)); }
    }
    Keys.onPressed: event => {
        if (!contextual || event.key !== Qt.Key_Menu && !(event.key === Qt.Key_F10 && event.modifiers & Qt.ShiftModifier)) return;
        event.accepted = true;
        openAt(mapToItem(null, width / 2, height / 2));
        step(1);
    }

    T.Popup {
        id: popup
        parent: T.Overlay.overlay
        readonly property size bounds: Qt.size(parent?.width ?? 0, parent?.height ?? 0)
        width: root.opened ? bounds.width : 0; height: root.opened ? bounds.height : 0 // While it melts, clicks go past it
        padding: 0; margins: -1
        focus: root.opened
        closePolicy: T.Popup.NoAutoClose
        contentItem: Item {
            id: surface
            property var last: null
            opacity: Theme.liquidGlass || root.opened ? 1 : 0
            Behavior on opacity { enabled: !Theme.liquidGlass; NumberAnimation { duration: Theme.duration(140) } }
            Accessible.role: Accessible.PopupMenu
            Accessible.name: root.label
            Keys.onPressed: event => {
                event.accepted = true;
                if (event.key === Qt.Key_Right || event.key === Qt.Key_Down || event.key === Qt.Key_Tab) root.step(1);
                else if (event.key === Qt.Key_Left || event.key === Qt.Key_Up || event.key === Qt.Key_Backtab) root.step(-1);
                else if (event.key === Qt.Key_Home) { root.hotIndex = -1; root.step(1); }
                else if (event.key === Qt.Key_End) { root.hotIndex = -1; root.step(-1); }
                else if (event.key === Qt.Key_Escape) root.close();
                else if (!event.isAutoRepeat && (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space)) root.choose(root.hotIndex);
            }
            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                cursorShape: containsMouse && root.indexAt(Qt.point(mouseX, mouseY)) >= 0 ? Qt.PointingHandCursor : Qt.ArrowCursor
                onPressed: event => {
                    const p = Qt.point(event.x, event.y), i = root.indexAt(p);
                    if (i < 0) return root.close();
                    root.pressing = true; root.follow(p); root.wake();
                }
                onPositionChanged: event => { // The first one only says where the still pointer is
                    const first = surface.last === null, same = !first && surface.last.x === event.x && surface.last.y === event.y;
                    surface.last = Qt.point(event.x, event.y);
                    if (!first && !same) root.follow(surface.last);
                }
                onReleased: event => { const was = root.pressing; root.pressing = false; root.wake(); if (was && root.opened) root.release(Qt.point(event.x, event.y)); }
            }
            SMenuDrop {
                id: glass
                backdrop: root.backdrop
                body: 0.6
                melt: Theme.liquidGlass ? 28 : 0
                lightAt: root.pointer
                light: root.byPointer && root.hotIndex >= 0 && root.opened && Theme.liquidGlass ? root.pressing ? washed ? 0.25 : 1 : 0.6 : 0
                readonly property bool washed: { const i = root.telling ? Theme.intentOfItem(root.actions[root.hotIndex]) : ""; return i !== "" && Theme.onColor(Theme.intentFill(i)).hslLightness > 0.5; } // White on a color takes little light
                lightReach: root.actionSize * 0.6
                Behavior on light { NumberAnimation { duration: Theme.duration(140) } }
                area: {
                    const xs = root.slots.map(p => p.x).concat(root.origin.x), ys = root.slots.map(p => p.y).concat(root.origin.y), half = root.actionSize / 2 + 14;
                    return Qt.rect(Math.min(...xs) - half, Math.min(...ys) - half, Math.max(...xs) - Math.min(...xs) + half * 2, Math.max(...ys) - Math.min(...ys) + half * 2);
                }
                drops: {
                    const list = [], n = root.now, last = n[n.length - 1] ?? 0;
                    if (last > 1.5) list.push({ x: root.origin.x - last / 2, y: root.origin.y - last / 2, w: last, h: last, r: last / 2, tint: root.tint });
                    for (let i = 0; i < root.actions.length && last > 1.5 && Theme.liquidGlass; i++) { // The necks. They get thin with the distance and let go last
                        const x = n[i * 3] - root.origin.x, y = n[i * 3 + 1] - root.origin.y, slot = root.slots[i], far = slot ? Math.hypot(x, y) / Math.max(1, Math.hypot(slot.x - root.origin.x, slot.y - root.origin.y)) : 1;
                        const w = (n[i * 3 + 2] ?? 0) * 0.5 * (1 - Motion.smooth(0.35, 0.96, far)), at = 0.54;
                        if (w > 3) list.push({ x: root.origin.x + x * at - w / 2, y: root.origin.y + y * at - w / 2, w: w, h: w, r: w / 2, tint: undefined, sticky: 1.6 });
                    }
                    for (let i = 0; i < root.actions.length; i++) {
                        const s = n[i * 3 + 2] ?? 0, item = root.actions[i], on = i === root.hotIndex;
                        if (s > 1.5) list.push({ x: n[i * 3] - s / 2, y: n[i * 3 + 1] - s / 2, w: s, h: s, r: s / 2, sticky: root.opened ? Motion.mix(0.2, 1, Motion.smooth(1, 1.8, root.age / Motion.appear)) : 1, tint: on ? root.telling && item.role !== "destructive" && Theme.intentOfItem(item) ? Theme.intentFill(Theme.intentOfItem(item)) : item.role === "destructive" ? Theme.mix(Theme.dangerFill, "#000000", Theme.increaseContrast ? 0 : 0.16) : item.tint ?? Theme.accent : item.tint !== undefined ? Qt.alpha(item.tint, 0.55) : undefined });
                    }
                    return list;
                }
            }
            SIcon {
                visible: !root.contextual && glass.ready
                x: root.origin.x - width / 2; y: root.origin.y - height / 2
                name: root.icon; size: Math.round(root.size * 0.46)
                rotation: root.opened ? root.icon === "add" ? 45 : 0 : 0 // The plus becomes a cross
                scale: root.opened ? 0.86 : 1
                color: root.tint.a > 0 ? Theme.onColor(root.tint) : Theme.label
                Behavior on rotation { SSpring { response: 0.35; dampingFraction: 0.7 } }
                Behavior on scale { SSpring { response: 0.35; epsilon: 0.001 } }
            }
            Repeater {
                model: root.actions.length
                Item {
                    id: one
                    required property int index
                    readonly property var item: root.actions[index] ?? ({})
                    readonly property bool on: index === root.hotIndex
                    readonly property real grown: Motion.clamp(((root.now[index * 3 + 2] ?? 0) / root.actionSize - 0.62) / 0.34, 0, 1)
                    readonly property point slot: root.slots[index] ?? root.origin
                    x: root.now[index * 3] ?? 0; y: root.now[index * 3 + 1] ?? 0
                    opacity: grown * (item.enabled === false ? Theme.disabledOpacity : 1)
                    z: on ? 2 : 1
                    Accessible.role: Accessible.MenuItem
                    Accessible.name: item.text ?? ""
                    Accessible.focused: on
                    Accessible.onPressAction: root.choose(index)
                    SIcon {
                        anchors.centerIn: parent
                        name: one.item.icon ?? ""; size: Math.round(root.actionSize * 0.46); filled: one.on
                        scale: 0.5 + 0.5 * one.grown + (one.on ? 0.1 : 0)
                        color: one.item.role === "destructive" ? one.on ? Theme.onColor(Theme.dangerFill) : glass.dangerInk : one.on && root.telling && Theme.intentOfItem(one.item) ? Theme.onColor(Theme.intentFill(Theme.intentOfItem(one.item))) : one.on || one.item.tint !== undefined ? Theme.onColor(one.item.tint ?? Theme.accent) : Theme.label
                    }
                    Rectangle { // The name, on the outer side
                        readonly property real dx: one.slot.x - root.origin.x
                        readonly property real dy: one.slot.y - root.origin.y
                        readonly property real gap: root.actionSize / 2 + 12
                        readonly property bool tight: dy < -1 && one.slot.y < gap + height + 8 // No room above: beside is better than between it and the button
                        readonly property bool aside: (Math.abs(dx) > Math.abs(dy) * 1.2 || tight) && popup.bounds.width - one.slot.x > gap + width + 8 && one.slot.x > gap + width + 8 && root.arrangement !== "row"
                        visible: opacity > 0
                        opacity: one.on && root.opened ? 1 : 0
                        x: Motion.clamp(aside ? dx > -1 ? gap : -gap - width : -width / 2, 8 - one.slot.x, Math.max(8 - one.slot.x, popup.bounds.width - 8 - width - one.slot.x))
                        y: aside ? -height / 2 : (dy > 1 && one.slot.y + gap + height < popup.bounds.height || one.slot.y < gap + height + 8) ? gap : -gap - height
                        width: name.implicitWidth + 20; height: name.implicitHeight + 10; radius: height / 2
                        color: Theme.raisedBg; border.width: 1; border.color: Theme.separator
                        SText { id: name; anchors.centerIn: parent; text: one.item.text ?? ""; style: "callout"; font.weight: 600 }
                        Behavior on opacity { NumberAnimation { duration: Theme.duration(90) } }
                    }
                }
            }
        }
    }
}
