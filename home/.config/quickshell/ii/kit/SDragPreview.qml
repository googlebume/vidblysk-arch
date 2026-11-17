import QtQuick
import QtQuick.Effects

/** What is carried under the pointer: pictures of the items, a count and the operation. Made by SDraggable, lives over the whole window. */
Item {
    id: root
    property var bodies: [] // The items to show, the grabbed one is first
    property var homes: [] // Their places in the scene
    property var loads: [] // The payload of each: by it the new view is found after a drop
    property Item owner: null // SDraggable
    property point grip
    property string formation: "stack" // default, stack, pile, list
    property SDragSession session
    property string stage: "carried" // carried, returning, landed
    z: 100000
    Drag.dragType: Drag.Internal
    Drag.source: session
    Drag.keys: [session?.type ?? "item"]
    Drag.supportedActions: Qt.CopyAction | Qt.MoveAction

    function formed(i: int): point {
        const own = Qt.point(-grip.x, -grip.y);
        if (i === 0 || formation === "default") return i === 0 ? own : Qt.point(homes[i].x - homes[0].x + own.x, homes[i].y - homes[0].y + own.y);
        if (formation === "list") return Qt.point(own.x, own.y + i * (homes[0].height + 4));
        return Qt.point(own.x + Math.min(i, 3) * 5, own.y + Math.min(i, 3) * 5);
    }
    function giveBack(vx: real, vy: real): void {
        stage = "returning";
        for (let i = 0; i < ghosts.count; i++) ghosts.itemAt(i).goHome(i === 0 ? vx : 0, i === 0 ? vy : 0);
        end.start();
    }
    function land(vx: real, vy: real): void {
        stage = "landed";
        lean.target = 0;
        for (let i = 0; i < ghosts.count; i++) ghosts.itemAt(i).goTo(session.landing, i === 0 ? vx : vx * 0.8, i === 0 ? vy : vy * 0.8);
        end.start();
    }
    /** The destination has taken the items: fly to the views that show them now. Without such views shrink into the destination */
    function arrive(place: Item): void {
        const cards = [], look = item => { for (const child of item.children) if (child.arriving !== undefined && child.items) cards.push(child); else look(child); };
        look(place);
        for (let i = 0; i < ghosts.count; i++) {
            const load = JSON.stringify(loads[i]), found = cards.filter(c => JSON.stringify(c.items) === load && !c.arriving), card = found[found.length - 1] ?? null;
            if (card) ghosts.itemAt(i).meet(card, i); else ghosts.itemAt(i).fade();
        }
    }
    function vanish(): void {
        end.stop();
        for (let i = 0; i < ghosts.count; i++) { const g = ghosts.itemAt(i); if (g?.card) g.card.arriving = false; }
        visible = false;
        destroy();
    }
    // Hangs from the hand and swings behind it
    function sway(speed: real): void { if (Theme.reduceMotion) return; lean.target = Math.max(-9, Math.min(9, speed * 0.007)); still.restart(); }
    SSpringValue { id: lean; response: 0.42; dampingFraction: 0.42; epsilon: 0.05 }
    Timer { id: still; interval: 70; onTriggered: lean.target = 0 }
    Timer { // The springs decide when it is over
        id: end
        interval: 30; repeat: true
        onTriggered: { for (let i = 0; i < ghosts.count; i++) if (ghosts.itemAt(i).busy) return; stop(); if (root.owner) root.owner.clear(); else root.vanish(); }
    }
    Repeater {
        id: ghosts
        model: root.bodies.length
        Item {
            id: ghost
            required property int index
            readonly property rect home: root.homes[index]
            property Item card: null // Where it lands
            property bool here: false
            readonly property bool busy: !here && (gx.running || gy.running || out.running || lift.running || wait.running || card !== null)
            property real toWide: home.width
            property real toHigh: home.height
            width: gw.value; height: gh.value
            visible: !here
            SSpringValue { id: gw; target: ghost.toWide; response: 0.35 }
            SSpringValue { id: gh; target: ghost.toHigh; response: 0.35 }
            // The place may still move while the others part, so it is looked up in every frame
            FrameAnimation {
                running: ghost.card !== null && !wait.running && !ghost.here
                onTriggered: {
                    const c = ghost.card;
                    if (!c) return;
                    const p = c.mapToItem(root, 0, 0);
                    if (gx.target !== p.x) gx.target = p.x;
                    if (gy.target !== p.y) gy.target = p.y;
                    ghost.toWide = c.width; ghost.toHigh = c.height;
                    if (gx.running || gy.running || lift.running || lean.running || Math.abs(gx.value - p.x) > 0.5 || Math.abs(gy.value - p.y) > 0.5) return;
                    ghost.here = true;
                    c.arriving = false;
                    ghost.card = null;
                }
            }
            Timer { id: wait; interval: ghost.index * 45 * Theme.slow } // One after another
            onCardChanged: if (!card && !here && root.stage === "landed") fade() // It was removed in flight
            x: gx.value; y: gy.value
            z: -index
            scale: lift.value * (root.stage === "landed" && !card && !Theme.reduceMotion ? 1 - 0.5 * out.value : 1)
            rotation: lean.value + turn
            property real turn: root.formation === "pile" && root.stage === "carried" && index > 0 && !Theme.reduceMotion ? (index % 2 ? 5 : -5) : 0
            Behavior on turn { SSpring { response: 0.3 } }
            opacity: ((card ? 1 : 0.9) - (root.stage === "carried" && root.formation !== "list" && root.formation !== "default" ? Math.min(0.86, Math.max(0, index - 2) * 0.86) : 0)) * (1 - out.value)
            transformOrigin: Item.Center
            SSpringValue { id: gx; response: root.stage === "carried" ? 0.35 : 0.4; dampingFraction: root.stage === "carried" ? 1 : 0.78; epsilon: root.stage === "carried" ? 0 : 0.2 }
            SSpringValue { id: gy; response: gx.response; dampingFraction: gx.dampingFraction }
            SSpringValue { id: lift; target: 1; response: 0.3; dampingFraction: 0.7; epsilon: 0.001 }
            SAnimatedValue { id: out; animation: "smooth" }
            function goHome(vx: real, vy: real): void { gx.animateTo(home.x - root.x, vx); gy.animateTo(home.y - root.y, vy); lift.target = 1; if (Theme.reduceMotion) out.target = 1; }
            function goTo(rect: var, vx: real, vy: real): void {
                lift.target = 1;
                gx.animateTo(rect ? rect.x + rect.width / 2 - width / 2 - root.x : gx.value + (Theme.reduceMotion ? 0 : Math.max(-60, Math.min(60, vx * 0.05))), vx);
                gy.animateTo(rect ? rect.y + rect.height / 2 - height / 2 - root.y : gy.value + (Theme.reduceMotion ? 0 : Math.max(-60, Math.min(60, vy * 0.05))), vy);
            }
            function meet(to: Item, order: int): void {
                if (Theme.reduceMotion) { fade(); return; }
                card = to;
                to.arriving = true;
                if (order > 0) wait.start();
            }
            function fade(): void { out.target = 1; }
            Component.onCompleted: {
                const dpr = Screen.devicePixelRatio;
                root.bodies[index]?.grabToImage(result => ghost.shot = result, Qt.size(Math.ceil(home.width * dpr), Math.ceil(home.height * dpr)));
                gx.jump(home.x - root.x); gy.jump(home.y - root.y);
                const to = root.formed(index);
                if (index === 0) { gx.jump(to.x); gy.jump(to.y); } else { gx.target = to.x; gy.target = to.y; } // The others flock to the pointer
                if (!Theme.reduceMotion) lift.target = 1.04;
            }
            SShadow { anchors.fill: parent; radius: 10; blur: 18; offset.y: 6; color: Theme.shadow; opacity: root.stage === "carried" || ghost.card ? 0.7 : 0; Behavior on opacity { NumberAnimation { duration: Theme.duration(160) } } }
            // A picture on its own: after the drop the view it was taken from may be gone
            property var shot: null
            ShaderEffectSource { anchors.fill: parent; visible: photo.status !== Image.Ready; sourceItem: root.bodies[ghost.index] ?? null; live: false; hideSource: false }
            Image { id: photo; anchors.fill: parent; source: ghost.shot?.url ?? ""; smooth: true }
        }
    }
    Rectangle { // How many
        visible: root.stage === "carried" && (root.session?.items.length ?? 0) > 1
        x: 8; y: -height - 4
        width: Math.max(height, number.implicitWidth + 12); height: 20; radius: 10
        color: Theme.red
        SText { id: number; anchors.centerIn: parent; text: String(root.session?.operation === "" ? root.session?.items.length : root.session?.acceptedCount ?? 0); style: "subheadline"; emphasized: true; color: Theme.onColor(Theme.red) }
    }
    Rectangle { // What will happen
        readonly property string operation: root.session?.operation ?? ""
        visible: root.stage === "carried" && (operation === "copy" || operation === "forbidden")
        x: 12; y: 12; width: 20; height: 20; radius: 10
        color: operation === "copy" ? Theme.green : Theme.gray
        SIcon { anchors.centerIn: parent; name: parent.operation === "copy" ? "add" : "block"; size: 15; weight: 600; color: Theme.onColor(parent.color) }
    }
}
