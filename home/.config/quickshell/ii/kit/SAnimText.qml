import QtQuick
import QtQuick.Effects
import "SAnimMath.js" as Anim

/**
 * Text effects by character, what TextRenderer with a transition does.
 * effect: rise, blur, scale, wave, typewriter. `shown` brings the text in and out, `play()` repeats it.
 */
Item {
    id: root
    property string text
    property string effect: "rise"
    property string style: "title"
    property bool emphasized: true
    property color color: Theme.label
    property bool shown: true
    property real stagger: 0.03 // Seconds between two characters
    readonly property int count: text.length
    readonly property bool running: head.running
    implicitWidth: words.implicitWidth
    implicitHeight: words.implicitHeight
    Accessible.role: Accessible.StaticText
    Accessible.name: text

    // An edge that goes through the text. Every character behind it has its own spring, so it can turn back at any moment
    readonly property SAnimatedValue head: SAnimatedValue { target: root.shown ? root.count : 0; animation: Anim.linear(Math.max(0.01, root.count * root.stagger)) }
    readonly property SAnimatedValue crest: SAnimatedValue { animation: Anim.linear(Math.max(0.01, (root.count + 12) * root.stagger)) }
    function play(): void {
        if (effect === "wave") { crest.set(0); if (!Theme.reduceMotion) crest.target = 1; return; }
        head.set(0);
        head.animation = Anim.linear(Math.max(0.01, count * stagger));
        for (const w of words.children) for (const c of w.children) c.arrival?.skip();
        head.target = Qt.binding(() => root.shown ? root.count : 0);
    }
    Flow {
        id: words
        anchors.fill: parent
        Repeater {
            model: { // Words stay whole when the line breaks
                let at = 0;
                return root.text.split(/(?<= )/).map(w => { const r = { word: w, first: at }; at += w.length; return r; });
            }
            Row {
                id: word
                required property var modelData
                Repeater {
                    model: word.modelData.word.split("")
                    SText {
                        id: letter
                        required property string modelData
                        required property int index
                        readonly property int place: word.modelData.first + index
                        readonly property SSpringValue arrival: SSpringValue {
                            target: root.head.value > letter.place ? 1 : 0
                            response: root.effect === "typewriter" ? 0.01 : 0.45
                            dampingFraction: root.effect === "scale" ? 0.6 : 0.85
                        }
                        readonly property real away: 1 - arrival.value
                        // One hump that runs over the letters
                        readonly property real hump: { const d = (root.crest.value * (root.count + 12) - 6 - place) / 3; return root.crest.running && Math.abs(d) < 1 ? (Math.cos(d * Math.PI) + 1) / 2 : 0; }
                        text: modelData
                        style: root.style
                        emphasized: root.emphasized
                        color: hump > 0 ? Theme.mix(root.color, Theme.accent, hump) : root.color
                        opacity: Math.max(0, Math.min(1, arrival.value))
                        scale: root.effect === "scale" && !Theme.reduceMotion ? Math.max(0.01, arrival.value) : 1 + hump * 0.12
                        transform: Translate { y: (Theme.reduceMotion || root.effect === "scale" || root.effect === "typewriter" ? 0 : letter.away * letter.height * 0.5) - letter.hump * 9 }
                        layer.enabled: root.effect === "blur" && letter.away > 0.02 && !Theme.reduceMotion
                        layer.effect: MultiEffect { blurEnabled: true; blurMax: 16; blur: Math.max(0, Math.min(1, letter.away)) }
                        Accessible.ignored: true
                    }
                }
            }
        }
    }
}
