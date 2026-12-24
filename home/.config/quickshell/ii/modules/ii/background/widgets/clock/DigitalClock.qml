pragma ComponentBehavior: Bound

import qs.services
import qs.modules.common
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: clockColumn
    spacing: 4

    property var digital: Config.options.background.widgets.clock.digital // Those of the lock screen are its own
    property var quote: Config.options.background.widgets.clock.quote
    property bool isVertical: digital.vertical
    property int renderType: Text.NativeRendering // Curves where it is scaled
    property color colText: Appearance.colors.colOnSecondaryContainer
    property var textHorizontalAlignment: Text.AlignHCenter

    // Empty parts of the lines above and below the letters, for who fills a place with them
    readonly property real blankAbove: line.ascent + ruler.tightBoundingRect.y
    readonly property real blankBelow: dateText.visible || quoteText.visible ? 0 : line.descent
    FontMetrics { id: line; font: timeTextTop.font }
    TextMetrics { id: ruler; font: timeTextTop.font; text: "0" }

    // Time
    ClockText {
        renderType: clockColumn.renderType
        animateChange: clockColumn.digital.animateChange
        id: timeTextTop
        text: clockColumn.isVertical ? DateTime.time.split(":")[0].padStart(2, "0") : DateTime.time
        color: clockColumn.colText
        horizontalAlignment: Text.AlignHCenter
        font {
            pixelSize: clockColumn.digital.font.size
            weight: clockColumn.digital.font.weight
            family: clockColumn.digital.font.family
            variableAxes: ({
                    "wdth": clockColumn.digital.font.width,
                    "ROND": clockColumn.digital.font.roundness
                })
        }
    }

    Loader {
        Layout.topMargin: -40
        Layout.fillWidth: true
        active: clockColumn.isVertical
        visible: active
        sourceComponent: ClockText {
            renderType: clockColumn.renderType
            animateChange: clockColumn.digital.animateChange
            id: timeTextBottom
            text: DateTime.time.split(":")[1].split(" ")[0].padStart(2, "0")
            color: clockColumn.colText
            horizontalAlignment: clockColumn.textHorizontalAlignment
            font {
                pixelSize: timeTextTop.font.pixelSize
                weight: timeTextTop.font.weight
                family: timeTextTop.font.family
                variableAxes: timeTextTop.font.variableAxes
            }
        }
    }

    // Date
    ClockText {
        id: dateText
        animateChange: clockColumn.digital.animateChange
        renderType: clockColumn.renderType
        visible: clockColumn.digital.showDate
        Layout.topMargin: -20
        Layout.fillWidth: true
        text: DateTime.longDate
        color: clockColumn.colText
        horizontalAlignment: clockColumn.textHorizontalAlignment
    }

    // Quote
    ClockText {
        id: quoteText
        renderType: clockColumn.renderType
        visible: clockColumn.quote.enable && clockColumn.quote.text.length > 0
        font.pixelSize: Appearance.font.pixelSize.normal
        text: clockColumn.quote.text
        animateChange: false
        color: clockColumn.colText
        horizontalAlignment: clockColumn.textHorizontalAlignment
    }
}
