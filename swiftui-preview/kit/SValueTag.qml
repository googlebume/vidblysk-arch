import QtQuick

/**
 * The value of something that is being moved, on a tag that goes along with it. SSlider has one, see `valueText`.
 * An own control declares it inside of itself: `knob` is what moves, `saying` is true while it does. Made only for that time.
 */
Item {
    id: root
    property Item knob: null
    property bool saying: false
    property string text
    property bool upright: false // The knob goes up and down: the tag stands beside it
    property real reach: (upright ? knob?.width ?? 0 : knob?.height ?? 0) / 2 // px from the middle of the knob that stay free, with its lens
    property Item ground: null // The content of the window: nothing cuts the tag off there and the lens stays below
    readonly property Item tag: plate.item
    function wake(): void {
        if (!saying || text === "" || !knob) return;
        let top = knob;
        while (top.parent) top = top.parent;
        ground = top;
        plate.active = true;
    }
    function rest(): void { if (!saying) plate.active = false; }
    onSayingChanged: wake()
    onTextChanged: wake()
    Component.onCompleted: wake()

    Loader {
        id: plate
        active: false
        sourceComponent: Item {
            id: tag
            property bool born: false
            readonly property point at: {
                const k = root.knob, place = [k.x, k.y]; // Read, so that a move counts
                return k.mapToItem(root.ground, k.width / 2, k.height / 2);
            }
            readonly property real gap: root.reach + 5
            readonly property real first: (root.upright ? at.x : at.y) - gap - (root.upright ? width : height) // Above or on the left, on the other side without room
            readonly property real along: root.upright ? at.y - height / 2 : at.x - width / 2
            readonly property real across: first >= 6 ? first : (root.upright ? at.x : at.y) + gap
            function inside(v: real, room: real): real { return Math.round(Math.max(6, Math.min(room - 6, v))); }
            parent: root.ground
            z: 100000
            enabled: false
            x: root.upright ? across : inside(along, root.ground.width - width)
            y: root.upright ? inside(along, root.ground.height - height) : across
            width: words.implicitWidth + 14
            height: words.implicitHeight + 8
            opacity: born && root.saying && root.text !== "" ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.duration(root.saying ? 90 : 140) } }
            onOpacityChanged: if (opacity === 0 && !root.saying) Qt.callLater(root.rest)
            Component.onCompleted: born = true
            SShadow { anchors.fill: parent; radius: 6; blur: 10; offset.y: 3; color: Theme.shadow; opacity: 0.6 }
            Rectangle { anchors.fill: parent; radius: 6; color: Theme.raisedBg; border.width: 1; border.color: Theme.increaseContrast ? Theme.controlBorder : Theme.separator }
            SText { id: words; anchors.centerIn: parent; text: root.text; style: "subheadline"; font.features: ({ tnum: 1 }) }
        }
    }
}
