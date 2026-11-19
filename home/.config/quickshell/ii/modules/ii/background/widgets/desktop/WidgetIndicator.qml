import qs.kit
import QtQuick

/**
 * A share of the whole in one of the indicators of the kit, the same in every widget. `shape`: bar, cells, column, ring, arc.
 * Its children go to the middle of a round one. Without `animates` a new value is there at once: a reading that comes every few seconds must not cost 30 frames.
 */
Item {
    id: root
    property real value: 0 // 0 to 1
    property string shape: "bar"
    property bool glass: false
    required property Item widget // The WidgetContent
    readonly property Item backdrop: widget.backdrop
    property color tint: Theme.accent
    property bool ramp: false // From green to red instead of `tint`
    property bool lowIsBad: false // Then from red to green
    property bool animates: false
    property bool big: false // A thicker bar
    property string label
    default property alias middle: middle.data
    readonly property bool round: ["ring", "arc"].includes(shape)
    readonly property real part: Math.max(0, Math.min(1, value || 0))
    readonly property var colors: !ramp ? [] : lowIsBad ? [Theme.red, Theme.yellow, Theme.green] : [Theme.green, Theme.yellow, Theme.red]
    readonly property string design: glass ? "glass" : "plain"
    implicitWidth: round ? Math.round(96 * Math.max(1, Theme.textScale * 0.9)) : shape === "column" ? (big ? 28 : glass ? 14 : 8) : 120
    implicitHeight: round ? implicitWidth : shape === "column" ? 100 : body.item?.implicitHeight ?? 8
    Accessible.role: Accessible.ProgressBar
    Accessible.name: label

    Loader {
        id: body
        width: parent.width
        height: root.round || root.shape === "column" ? parent.height : implicitHeight
        anchors.verticalCenter: parent.verticalCenter
        sourceComponent: root.shape === "cells" ? cells : root.shape === "column" ? column : gauge
    }
    Component {
        id: gauge
        Item {
            implicitHeight: meter.implicitHeight
            SGauge {
                id: meter
                anchors.centerIn: parent
                width: root.round ? diameter : parent.width
                height: root.round ? diameter : implicitHeight
                diameter: root.round ? Math.min(parent.width, parent.height) : 0
                gaugeStyle: root.round ? "accessoryCircularCapacity" : "linearCapacity"
                open: root.shape === "arc"
                controlSize: root.big ? "extraLarge" : "regular"
                value: root.part
                tint: root.tint
                colors: root.colors
                design: root.design
                backdrop: root.backdrop
                animateChanges: root.animates
                Accessible.ignored: true
            }
        }
    }
    Component {
        id: cells
        SLevelIndicator {
            to: root.width < 100 ? 5 : 10
            value: root.part * to
            warningValue: !root.ramp ? null : to * (root.lowIsBad ? 0.4 : 0.7)
            criticalValue: !root.ramp ? null : to * (root.lowIsBad ? 0.2 : 0.9)
            tiered: root.ramp
            tint: root.ramp ? Theme.green : root.tint
            controlSize: root.big ? "large" : "regular"
            design: root.design
            backdrop: root.backdrop
            animateChanges: root.animates
            Accessible.ignored: true
        }
    }
    Component {
        id: column
        Item { // The kit has no upright progress, only the tube of its liquid glass
            id: pillar // Not `tube`: SLiquidTrack has a property of this name
            readonly property color ink: !root.ramp ? root.tint : root.part <= 0.5 ? Theme.mix(root.colors[0], root.colors[1], root.part * 2) : Theme.mix(root.colors[1], root.colors[2], root.part * 2 - 1)
            readonly property bool liquid: root.glass && root.backdrop !== null && Theme.liquidGlass
            Loader {
                anchors.fill: parent
                sourceComponent: pillar.liquid ? pool : flat
            }
            Component { id: pool; SLiquidTrack { upright: true; backdrop: root.backdrop; fraction: root.part; paints: [pillar.ink]; animateChanges: root.animates } }
            Component {
                id: flat
                Rectangle {
                    radius: width / 2
                    color: Theme.track
                    border { width: Theme.increaseContrast ? 1 : 0; color: Theme.controlBorder }
                    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: root.part > 0 ? Math.max(width, parent.height * root.part) : 0; radius: parent.radius; color: pillar.ink }
                }
            }
        }
    }
    WidgetVivid { // The glass shows the wallpaper as it is
        readonly property real side: Math.min(root.width, root.height)
        widget: root.widget
        wanted: root.glass
        anchors.centerIn: parent
        width: root.round ? side : root.width
        height: root.round ? side : body.height
        band: root.round ? side * 0.14 : 0
    }
    Item { id: middle; anchors.centerIn: parent; width: Math.min(parent.width, parent.height); height: width }
}
