pragma ComponentBehavior: Bound
import qs.modules.common
import qs.kit
import qs.modules.common.widgets
import qs.modules.common.functions
import qs.services
import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris
import Quickshell.Widgets

/**
 * Now Playing card. Repaints only when the position is polled:
 * no blurred cover, visualizer or waves.
 */
Item {
    id: root
    required property MprisPlayer player
    property real radius
    readonly property real padding: 14
    property alias shown: flow.shown
    property alias spot: flow.spot // The button, in the coordinates of this item
    readonly property alias flow: flow

    Timer { // Players don't announce position changes
        running: root.player?.playbackState == MprisPlaybackState.Playing
        interval: Config.options.resources.updateInterval
        repeat: true
        onTriggered: root.player.positionChanged()
    }

    StyledRectangularShadow {
        target: background
        visible: !flow.on
    }
    PanelFlow {
        id: flow
        target: background
        kind: "player"
        depth: Appearance.sizes.elevationMargin / 2 // Or the window would cut the shadow
        color: Appearance.glass.mediaControls.color
    }
    Rectangle {
        id: background
        anchors.fill: parent
        anchors.margins: Appearance.sizes.elevationMargin
        color: flow.on ? "transparent" : Appearance.glass.mediaControls.color
        layer.enabled: flow.moving
        layer.smooth: true
        opacity: flow.contentOpacity
        transform: flow.contentTransform
        border.width: flow.on ? 0 : 1
        border.color: Theme.increaseContrast ? Theme.label2 : Appearance.colors.colLayer0Border
        radius: root.radius

        GlassRim {}

        RowLayout {
            anchors.fill: parent
            anchors.margins: root.padding
            spacing: 14

            ClippingRectangle {
                Layout.fillHeight: true
                implicitWidth: height
                radius: Math.max(Theme.concentric(background.radius, root.padding), Theme.radius.small)
                color: Theme.fill
                scale: root.player?.isPlaying || Theme.reduceMotion ? 1 : 0.92
                Behavior on scale { SSpring { response: 0.45; dampingFraction: 0.6; epsilon: 0.001 } }

                SIcon {
                    anchors.centerIn: parent
                    visible: cover.status !== Image.Ready
                    name: "music_note"
                    filled: true
                    size: 34
                    color: Theme.label2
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

                SText {
                    Layout.fillWidth: true
                    emphasized: true
                    elide: Text.ElideRight
                    text: StringUtils.cleanMusicTitle(root.player?.trackTitle) || Translation.tr("No title")
                }
                SText {
                    Layout.fillWidth: true
                    style: "callout"
                    level: "secondary"
                    elide: Text.ElideRight
                    text: root.player?.trackArtist ?? ""
                }

                Item {
                    Layout.fillHeight: true
                }

                SControl { // Seeking: the bar thickens under the hand, the player hears only the place of the release
                    id: bar
                    Layout.fillWidth: true
                    implicitHeight: 16
                    liquid: false
                    preventStealing: true
                    label: Translation.tr("Playback position")
                    role: Accessible.Slider
                    enabled: (root.player?.canSeek ?? false) && root.player.length > 0
                    opacity: 1
                    cursorShape: Qt.PointingHandCursor
                    property real draft: -1
                    readonly property real share: draft >= 0 ? draft : root.player?.length > 0 ? Math.max(0, Math.min(1, root.player.position / root.player.length)) : 0
                    function follow(): void { draft = Math.max(0, Math.min(1, pressPoint.x / width)); }
                    function jump(seconds: real): void { root.player.position = Math.max(0, Math.min(root.player.length, root.player.position + seconds)); }
                    onPressed: if (!keyDown) follow()
                    onPressPointChanged: if (draft >= 0) follow()
                    onReleased: {
                        if (draft >= 0) root.player.position = draft * root.player.length;
                        draft = -1;
                    }
                    Keys.onLeftPressed: jump(-5)
                    Keys.onRightPressed: jump(5)

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width
                        height: bar.draft >= 0 ? 10 : bar.hovered ? 8 : 5
                        radius: height / 2
                        color: Theme.track
                        border.width: Theme.increaseContrast ? 1 : 0
                        border.color: Theme.controlBorder
                        Behavior on height { SSpring { response: 0.28; dampingFraction: 0.6 } }
                        Rectangle {
                            width: Math.max(height, parent.width * bar.share)
                            height: parent.height
                            radius: height / 2
                            color: Theme.label
                        }
                        SFocusRing { shown: bar.focusVisible }
                    }
                    Item { // The end of the bar under the finger. Stays there while the tag goes out
                        id: finger
                        property real share
                        Binding on share { when: bar.draft >= 0; value: bar.draft; restoreMode: Binding.RestoreNone }
                        x: bar.width * share
                        height: bar.height
                    }
                    SValueTag { knob: finger; saying: bar.draft >= 0; text: StringUtils.friendlyTimeForSeconds(finger.share * (root.player?.length ?? 0)) }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    TimeText {
                        text: StringUtils.friendlyTimeForSeconds(bar.draft >= 0 ? bar.draft * root.player.length : root.player?.position)
                    }
                    MediaButton {
                        icon: "fast_rewind"
                        label: Translation.tr("Previous")
                        enabled: root.player?.canGoPrevious ?? false
                        onClicked: root.player.previous()
                    }
                    MediaButton {
                        main: true
                        icon: root.player?.isPlaying ? "pause" : "play_arrow"
                        label: root.player?.isPlaying ? Translation.tr("Pause") : Translation.tr("Play")
                        enabled: root.player?.canTogglePlaying ?? false
                        onClicked: root.player.togglePlaying()
                    }
                    MediaButton {
                        icon: "fast_forward"
                        label: Translation.tr("Next")
                        enabled: root.player?.canGoNext ?? false
                        onClicked: root.player.next()
                    }
                    TimeText {
                        horizontalAlignment: Text.AlignRight
                        text: StringUtils.friendlyTimeForSeconds(root.player?.length)
                    }
                }
            }
        }
    }

    component TimeText: SText {
        Layout.fillWidth: true
        Layout.preferredWidth: 1 // Both take the same width, so the buttons stay centered
        Layout.alignment: Qt.AlignTop
        style: "subheadline"
        level: "secondary"
        font.features: ({ tnum: 1 })
    }
}
