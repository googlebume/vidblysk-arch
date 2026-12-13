pragma ComponentBehavior: Bound
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import qs.services
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell.Services.Mpris
import Quickshell.Widgets

/**
 * Now Playing card of the Apple mode. Repaints only when the position is polled:
 * no blurred cover, visualizer or waves.
 */
Item {
    id: root
    required property MprisPlayer player
    property real radius
    readonly property real padding: 14

    Timer { // Players don't announce position changes
        running: root.player?.playbackState == MprisPlaybackState.Playing
        interval: Config.options.resources.updateInterval
        repeat: true
        onTriggered: root.player.positionChanged()
    }

    StyledRectangularShadow {
        target: background
    }
    Rectangle {
        id: background
        anchors.fill: parent
        anchors.margins: Appearance.sizes.elevationMargin
        color: Appearance.glass.mediaControls.color
        border.width: 1
        border.color: Appearance.colors.colLayer0Border
        radius: root.radius

        GlassRim {}

        RowLayout {
            anchors.fill: parent
            anchors.margins: root.padding
            spacing: 14

            ClippingRectangle {
                Layout.fillHeight: true
                implicitWidth: height
                radius: Math.max(background.radius - root.padding, Appearance.rounding.verysmall)
                color: Appearance.colors.colLayer1

                MaterialSymbol {
                    anchors.centerIn: parent
                    visible: cover.status !== Image.Ready
                    text: "music_note"
                    iconSize: 40
                    color: Appearance.colors.colSubtext
                }
                StyledImage {
                    id: cover
                    anchors.fill: parent
                    source: root.player?.trackArtUrl ?? ""
                    fillMode: Image.PreserveAspectCrop
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 0

                StyledText {
                    Layout.fillWidth: true
                    font.pixelSize: Appearance.font.pixelSize.normal
                    font.variableAxes: Appearance.font.variableAxes.title
                    color: Appearance.colors.colOnLayer0
                    elide: Text.ElideRight
                    text: StringUtils.cleanMusicTitle(root.player?.trackTitle) || Translation.tr("Untitled")
                }
                StyledText {
                    Layout.fillWidth: true
                    font.pixelSize: Appearance.font.pixelSize.smallie
                    color: Appearance.colors.colSubtext
                    elide: Text.ElideRight
                    text: root.player?.trackArtist ?? ""
                }

                Item {
                    Layout.fillHeight: true
                }

                Slider {
                    id: progress
                    Layout.fillWidth: true
                    implicitHeight: 16
                    padding: 0
                    enabled: root.player?.canSeek ?? false
                    value: root.player?.length > 0 ? root.player.position / root.player.length : 0
                    onMoved: root.player.position = value * root.player.length

                    background: Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: progress.width
                        height: progress.hovered || progress.pressed ? 8 : 5
                        radius: height / 2
                        color: Appearance.colors.colFillActive

                        Rectangle {
                            width: Math.max(height, parent.width * progress.visualPosition)
                            height: parent.height
                            radius: height / 2
                            color: Appearance.colors.colOnLayer0
                        }
                    }
                    handle: null

                    HoverHandler {
                        enabled: progress.enabled
                        cursorShape: Qt.PointingHandCursor
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 4

                    TimeText {
                        text: StringUtils.friendlyTimeForSeconds(root.player?.position)
                    }
                    MediaButton {
                        iconName: "fast_rewind"
                        downAction: () => root.player?.previous()
                    }
                    MediaButton {
                        implicitWidth: 40
                        implicitHeight: 40
                        symbolSize: 34
                        iconName: root.player?.isPlaying ? "pause" : "play_arrow"
                        downAction: () => root.player?.togglePlaying()
                    }
                    MediaButton {
                        iconName: "fast_forward"
                        downAction: () => root.player?.next()
                    }
                    TimeText {
                        horizontalAlignment: Text.AlignRight
                        text: StringUtils.friendlyTimeForSeconds(root.player?.length)
                    }
                }
            }
        }
    }

    component TimeText: StyledText {
        Layout.fillWidth: true
        Layout.preferredWidth: 1 // Both take the same width, so the buttons stay centered
        Layout.alignment: Qt.AlignTop
        font.pixelSize: Appearance.font.pixelSize.smaller
        color: Appearance.colors.colSubtext
    }

    component MediaButton: RippleButton {
        id: mediaButton
        required property string iconName
        property real symbolSize: 26
        implicitWidth: 34
        implicitHeight: 34
        buttonRadius: height / 2
        colBackgroundHover: Appearance.colors.colFill
        colRipple: Appearance.colors.colFillActive

        contentItem: MaterialSymbol {
            iconSize: mediaButton.symbolSize
            fill: 1
            horizontalAlignment: Text.AlignHCenter
            color: Appearance.colors.colOnLayer0
            text: mediaButton.iconName
        }
    }
}
