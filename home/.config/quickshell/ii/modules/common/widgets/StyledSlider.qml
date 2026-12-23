pragma ComponentBehavior: Bound
import qs.modules.common
import qs.modules.common.widgets
import qs.services
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell.Widgets

/**
 * Material 3 slider. See https://m3.material.io/components/sliders/overview
 * It doesn't exactly match the spec because it does not make sense to have stuff on a computer that fucking huge.
 * Should be at 3/4 scale...
 */

Slider {
    id: root

    property list<real> stopIndicatorValues: [1]
    property list<real> dividerValues: []
    enum Configuration {
        Wavy = 4,
        XS = 12,
        S = 18,
        M = 30,
        L = 42,
        XL = 72
    }

    property var configuration: StyledSlider.Configuration.S

    // Apple mode: small sizes are a thin track with a knob, tall ones a filled capsule like in Control Center
    readonly property bool tall: configuration >= StyledSlider.Configuration.M
    readonly property real handleTravel: availableWidth - handleWidth
    opacity: (Appearance.apple && !root.enabled && (root.parent?.enabled ?? true)) ? 0.4 : 1

    property real handleDefaultWidth: 3
    property real handlePressedWidth: 1.5
    property color highlightColor: Appearance.colors.colPrimary
    property color trackColor: Appearance.apple ? Appearance.colors.colFillActive : Appearance.colors.colSecondaryContainer
    property color handleColor: Appearance.colors.colPrimary
    property color dotColor: Appearance.m3colors.m3onSecondaryContainer
    property color dotColorHighlighted: Appearance.m3colors.m3onPrimary
    property real unsharpenRadius: Appearance.rounding.unsharpen
    property real trackWidth: (Appearance.apple && !tall) ? 6 : configuration
    property real trackRadius: Appearance.apple ? trackWidth / 2
        : trackWidth >= StyledSlider.Configuration.XL ? 21
        : trackWidth >= StyledSlider.Configuration.L ? 12
        : trackWidth >= StyledSlider.Configuration.M ? 9
        : trackWidth >= StyledSlider.Configuration.S ? 6
        : height / 2
    property real handleHeight: Appearance.apple ? (tall ? trackWidth - handleMargins * 2 : 16)
        : (configuration === StyledSlider.Configuration.Wavy) ? 24 : Math.max(33, trackWidth + 9)
    property real handleWidth: Appearance.apple ? (tall ? handleHeight : 22) : root.pressed ? handlePressedWidth : handleDefaultWidth
    property real handleMargins: !Appearance.apple ? 4 : tall ? 3 : 0
    property real dividerMargins: 2
    property real trackDotSize: 3
    property bool usePercentTooltip: true
    property string tooltipContent: usePercentTooltip ? `${Math.round(((value - from) / (to - from)) * 100)}%` : `${Math.round(value)}`
    property bool wavy: configuration === StyledSlider.Configuration.Wavy // If true, the progress bar will have a wavy fill effect
    property bool animateWave: true
    property real waveAmplitudeMultiplier: wavy ? 0.5 : 0
    property real waveFrequency: 6
    property real waveFps: 60

    leftPadding: handleMargins
    rightPadding: handleMargins
    property real effectiveDraggingWidth: width - leftPadding - rightPadding

    Layout.fillWidth: true
    from: 0
    to: 1

    Behavior on value { // This makes the adjusted value (like volume) shift smoothly
        enabled: !Appearance.apple // The knob is always where the value is
        SmoothedAnimation {
            velocity: Appearance.animation.elementMoveFast.velocity
        }
    }

    Behavior on handleMargins {
        animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
    }

    component TrackDot: Rectangle {
        required property real value
        property real normalizedValue: (value - root.from) / (root.to - root.from)
        anchors.verticalCenter: parent.verticalCenter
        x: root.handleMargins + (normalizedValue * root.effectiveDraggingWidth) - (root.trackDotSize / 2)
        width: root.trackDotSize
        height: root.trackDotSize
        radius: Appearance.rounding.full
        color: normalizedValue > root.visualPosition ? root.dotColor : root.dotColorHighlighted

        Behavior on color {
            animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
        }
    }

    MouseArea {
        anchors.fill: parent
        onPressed: (mouse) => mouse.accepted = false
        cursorShape: Appearance.apple ? Qt.ArrowCursor : root.pressed ? Qt.ClosedHandCursor : Qt.PointingHandCursor 
    }

    Component {
        id: materialTrack

        Item {
            id: background
            implicitHeight: trackWidth
            property var normalized: root.dividerValues.map(v => (v - root.from) / (root.to - root.from))
            property var filtered: normalized.filter(v => Math.abs(v - root.visualPosition) * effectiveDraggingWidth > handleMargins + handleWidth / 2 - dividerMargins)
            property var leftValues: [0, ...filtered.filter(v => v < root.visualPosition), root.visualPosition]
            property var rightValues: [root.visualPosition, ...filtered.filter(v => v > root.visualPosition), 1]
            property var leftWidths: leftValues.map((v, i, a) => a[i + 1] - v).slice(0, -1)
            property var rightWidths: rightValues.map((v, i, a) => a[i + 1] - v).slice(0, -1)

            // Fill left
            Repeater {
                model: background.leftWidths.length

                Loader {
                    required property real index
                    anchors.verticalCenter: background.verticalCenter
                    property real leftMargin: index > 0 ? root.dividerMargins : 0
                    property real rightMargin: index < background.leftWidths.length - 1 ? root.dividerMargins : root.handleMargins
                    x: background.leftValues[index] * root.effectiveDraggingWidth + leftMargin + (index > 0 ? leftPadding : 0)
                    width: background.leftWidths[index] * root.effectiveDraggingWidth - leftMargin - rightMargin - (index === background.leftWidths.length - 1 ? handleWidth / 2 : 0) + (index === 0 ? leftPadding : 0)
                    height: root.trackWidth
                    active: !root.wavy
                    sourceComponent: Rectangle {
                        color: root.highlightColor
                        topLeftRadius: index === 0 ? root.trackRadius : root.unsharpenRadius
                        bottomLeftRadius: index === 0 ? root.trackRadius : root.unsharpenRadius
                        topRightRadius: root.unsharpenRadius
                        bottomRightRadius: root.unsharpenRadius
                    }
                }
            }

            Repeater {
                model: background.leftWidths.length

                Loader {
                    required property int index
                    anchors.verticalCenter: background.verticalCenter
                    property real leftMargin: index > 0 ? root.dividerMargins : 0
                    property real rightMargin: index < background.leftWidths.length - 1 ? root.dividerMargins : root.handleMargins
                    x: background.leftValues[index] * root.effectiveDraggingWidth + leftMargin + (index > 0 ? leftPadding : 0)
                    width: background.leftWidths[index] * root.effectiveDraggingWidth - leftMargin - rightMargin - (index === background.leftWidths.length - 1 ? handleWidth / 2 : 0) + (index === 0 ? leftPadding : 0)
                    height: root.height
                    active: root.wavy
                    sourceComponent: WavyLine {
                        id: wavyFill
                        frequency: root.waveFrequency
                        fullLength: root.width
                        color: root.highlightColor
                        amplitudeMultiplier: root.wavy ? 0.5 : 0
                        width: parent.width
                        height: root.trackWidth
                        Connections {
                            target: root
                            function onValueChanged() { wavyFill.requestPaint(); }
                            function onHighlightColorChanged() { wavyFill.requestPaint(); }
                        }
                        FrameAnimation {
                            running: root.animateWave
                            onTriggered: {
                                wavyFill.requestPaint()
                            }
                        }
                    }
                }
            }

            // Fill right
            Repeater {
                model: background.rightWidths.length

                Rectangle {
                    required property int index
                    anchors.verticalCenter: background.verticalCenter
                    property real leftMargin: index > 0 ? root.dividerMargins : root.handleMargins
                    property real rightMargin: index < background.rightWidths.length - 1 ? root.dividerMargins : 0
                    x: background.rightValues[index] * root.effectiveDraggingWidth + leftMargin + (index === 0 ? handleWidth / 2 : 0) + leftPadding
                    width: background.rightWidths[index] * root.effectiveDraggingWidth - leftMargin - rightMargin - (index === 0 ? handleWidth / 2 : 0) + (index === background.rightWidths.length - 1 ? rightPadding : 0)
                    height: trackWidth
                    color: root.trackColor
                    topRightRadius: index === background.rightWidths.length - 1 ? root.trackRadius : root.unsharpenRadius
                    bottomRightRadius: index === background.rightWidths.length - 1 ? root.trackRadius : root.unsharpenRadius
                    topLeftRadius: root.unsharpenRadius
                    bottomLeftRadius: root.unsharpenRadius
                }
            }

            // Stop indicators
            Repeater {
                model: root.stopIndicatorValues
                TrackDot {
                    required property real modelData
                    value: modelData
                    anchors.verticalCenter: parent?.verticalCenter
                }
            }
        }
    }

    Component {
        id: appleTrack

        Item {
            implicitHeight: root.tall ? root.configuration + 9 + root.topPadding + root.bottomPadding : Appearance.sizes.controlHeight

            Rectangle {
                id: track
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                height: root.trackWidth
                radius: root.trackRadius
                color: root.trackColor

                Rectangle {
                    visible: root.tall || root.visualPosition > 0
                    width: root.handleTravel * root.visualPosition + (root.tall ? root.handleWidth + root.handleMargins * 2 : root.handleWidth / 2)
                    height: parent.height
                    radius: parent.radius
                    color: root.highlightColor
                    GlassRim {
                        strength: 0.55
                    }
                }

                Repeater { // Tick marks
                    model: root.dividerValues
                    Rectangle {
                        required property real modelData
                        anchors.verticalCenter: parent.verticalCenter
                        x: root.leftPadding + root.handleWidth / 2 + root.handleTravel * (modelData - root.from) / (root.to - root.from)
                        width: 1
                        height: root.tall ? parent.height / 3 : parent.height + 6
                        color: Appearance.colors.colOutline
                    }
                }
            }
        }
    }

    background: Loader {
        anchors.verticalCenter: parent.verticalCenter
        anchors.horizontalCenter: parent.horizontalCenter
        width: root.width
        sourceComponent: Appearance.apple ? appleTrack : materialTrack
    }

    Timer { // Keys and the wheel hold the knob only for a moment
        id: nudge
        interval: 350
    }
    onMoved: if (Appearance.liquidGlass && !finger.active) nudge.restart()

    PointHandler {
        id: finger
        enabled: Appearance.liquidGlass
    }

    handle: Rectangle {
        id: handle

        implicitWidth: root.handleWidth
        implicitHeight: root.handleHeight
        x: Appearance.apple ? root.leftPadding + root.visualPosition * root.handleTravel
            : root.leftPadding + (root.visualPosition * root.effectiveDraggingWidth) - (root.handleWidth / 2)
        anchors.verticalCenter: parent.verticalCenter
        radius: Appearance.rounding.full
        color: Appearance.apple ? "transparent" : root.handleColor

        Loader {
            id: knob
            active: Appearance.apple
            sourceComponent: LiquidKnob {
                width: handle.width
                height: handle.height
                held: root.pressed || nudge.running
                trackHeight: root.trackWidth
                place: handle.x
                trackLength: root.width
                pull: { // Past the end of the track, after the pointer
                    if (!finger.active) return 0;
                    const first = root.leftPadding + root.handleWidth / 2, at = finger.point.position.x;
                    return rubber(Math.min(0, at - first) + Math.max(0, at - first - root.handleTravel));
                }
                fillX: root.tall ? width / 2 : 0
                fillColor: root.highlightColor
                trackColor: root.trackColor
                growX: root.tall ? 20 : 22
                growY: root.tall ? 14 : 12
            }
        }

        FocusRing {
            shown: root.visualFocus && !knob.item?.lifted // Would show inside the lens
            radius: handle.height / 2
        }

        Behavior on implicitWidth {
            animation: Appearance?.animation.elementMoveFast.numberAnimation.createObject(this)
        }

        StyledToolTip {
            extraVisibleCondition: root.pressed
            text: root.tooltipContent
            font {
                family: Appearance.font.family.numbers
                variableAxes: Appearance.font.variableAxes.numbers
            }
        }
    }
}
