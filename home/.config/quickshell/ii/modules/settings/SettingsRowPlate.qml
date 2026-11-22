import QtQuick
import qs.modules.common
import qs.kit

/**
 * Highlight of a pressed row of a settings card. Put inside the button of the row, it reaches the edges of the card.
 * Flat on purpose: rows are content, the glass is for the controls in them. The pointer over a row changes nothing.
 */
Rectangle {
    id: root
    required property SControl owner
    property bool first: false // Row of the card, takes its corners
    property bool last: false
    property real gap: 14 // Between the rows, see ContentSection
    readonly property real cardPadding: 10
    readonly property real cardRadius: Appearance.rounding.normal - 1 // Inside of the border

    z: -1
    anchors.fill: parent
    anchors.leftMargin: 1 - cardPadding
    anchors.rightMargin: 1 - cardPadding
    anchors.topMargin: first ? 1 - cardPadding : -gap / 2
    anchors.bottomMargin: last ? 1 - cardPadding : -gap / 2
    topLeftRadius: first ? cardRadius : 0
    topRightRadius: topLeftRadius
    bottomLeftRadius: last ? cardRadius : 0
    bottomRightRadius: bottomLeftRadius

    color: Appearance.colors.colLayer1Active
    opacity: 0
    states: State {
        name: "pressed"
        when: root.owner.down
        PropertyChanges { root.opacity: 1 }
    }
    transitions: Transition { // A press shows at once, only the release eases out
        from: "pressed"
        NumberAnimation {
            property: "opacity"
            duration: Appearance.animation.elementMoveFast.duration
        }
    }
}
