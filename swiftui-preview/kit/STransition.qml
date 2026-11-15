import QtQuick
import QtQuick.Effects
import "SAnimTransitions.js" as T

/**
 * .transition(…): how the content comes and leaves. Change `shown` inside of Anim.withAnimation, or set `animation`.
 * transition: a name (opacity, scale, slide, blurReplace, identity) or T.move("bottom").combined(T.opacity()).
 * Turned back on the way it returns along the same path, with its speed.
 */
Item {
    id: root
    property bool shown: true
    property var transition: "opacity"
    property var animation: null
    property bool keepsSpace: true // false: a hidden view takes no room
    property bool present: false // In the tree: shown or still leaving
    readonly property bool moving: coming.running || leaving.running
    default property alias content: holder.data
    signal appeared
    signal removed

    implicitWidth: keepsSpace || present ? holder.childrenRect.width : 0
    implicitHeight: keepsSpace || present ? holder.childrenRect.height : 0

    readonly property var kind: Theme.reduceMotion ? T.opacity() : T.resolve(transition)
    readonly property size area: Qt.size(holder.width, holder.height)
    readonly property var from: kind.enter(area)
    readonly property var to: kind.leave(area)
    function part(name: string): real {
        const rest = T.identityLook[name];
        return rest + (from[name] - rest) * coming.value + (to[name] - rest) * leaving.value;
    }
    readonly property var anchor: (leaving.value > 0 ? to.anchor : from.anchor) ?? [0.5, 0.5]
    readonly property real blur: Math.max(0, Math.min(1, part("blur")))

    readonly property SAnimatedValue coming: SAnimatedValue { animation: root.animation; onCompleted: if (root.shown) root.appeared() }
    readonly property SAnimatedValue leaving: SAnimatedValue { animation: root.animation; onCompleted: root.check() }
    function check(): void {
        if (shown || !present || leaving.running) return;
        present = false;
        removed();
    }
    function update(): void {
        if (shown) {
            if (!present) { leaving.set(0); coming.set(1); present = true; }
            coming.target = 0;
            leaving.target = 0;
        } else {
            leaving.target = 1;
            check();
        }
    }
    property bool ready: false
    onShownChanged: if (ready) update()
    Component.onCompleted: { present = shown; ready = true; }

    Item {
        id: holder
        width: root.width
        height: root.height
        visible: root.present
        enabled: root.shown
        opacity: Math.max(0, Math.min(1, root.part("opacity")))
        transform: [
            Rotation { angle: root.part("rotation"); origin { x: root.anchor[0] * holder.width; y: root.anchor[1] * holder.height } },
            Scale { xScale: Math.max(0, root.part("scale")); yScale: xScale; origin { x: root.anchor[0] * holder.width; y: root.anchor[1] * holder.height } },
            Translate { x: root.part("x"); y: root.part("y") }
        ]
        layer.enabled: root.blur > 0.01
        layer.effect: MultiEffect { blurEnabled: true; blurMax: 24; blur: root.blur; autoPaddingEnabled: true }
    }
}
