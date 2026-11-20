import qs.modules.common
import qs.services
import qs
import qs.modules.common.functions

import qs.kit
import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris

import qs.modules.ii.bar as Bar

MouseArea {
    id: root
    property bool borderless: Config.options.bar.borderless
    readonly property MprisPlayer activePlayer: MprisController.activePlayer
    readonly property string cleanedTitle: StringUtils.cleanMusicTitle(activePlayer?.trackTitle) || Translation.tr("Nothing is playing")

    Layout.fillHeight: true
    implicitHeight: ring.height
    implicitWidth: Appearance.sizes.verticalBarWidth

    Timer {
        running: activePlayer?.playbackState == MprisPlaybackState.Playing
        interval: Config.options.resources.updateInterval
        repeat: true
        onTriggered: activePlayer.positionChanged()
    }

    acceptedButtons: Qt.MiddleButton | Qt.BackButton | Qt.ForwardButton | Qt.RightButton | Qt.LeftButton
    hoverEnabled: !Config.options.bar.tooltips.clickToShow
    cursorShape: Qt.PointingHandCursor
    onPressed: (event) => {
        if (event.button === Qt.MiddleButton) {
            activePlayer?.togglePlaying();
        } else if (event.button === Qt.BackButton) {
            activePlayer?.previous();
        } else if (event.button === Qt.ForwardButton || event.button === Qt.RightButton) {
            activePlayer?.next();
        } else if (event.button === Qt.LeftButton) {
            GlobalStates.mediaControlsOpen = !GlobalStates.mediaControlsOpen
        }
    }

    Accessible.role: Accessible.Button
    Accessible.name: Translation.tr("Now playing")

    SProgressRing { // Track
        anchors.fill: ring
        thickness: ring.thickness
        color: Theme.fill2
    }
    SProgressRing {
        id: ring
        anchors.centerIn: parent
        width: 24
        height: 24
        thickness: 2
        sweep: root.activePlayer?.length > 0 ? 360 * Math.max(0, Math.min(1, root.activePlayer.position / root.activePlayer.length)) : 0
        color: Theme.label
    }
    SIcon {
        anchors.centerIn: parent
        name: root.activePlayer?.isPlaying ? "pause" : "music_note"
        filled: true
        size: 13
    }

    Bar.StyledPopup {
        hoverTarget: root

        Column {
            anchors.centerIn: parent
            spacing: 4

            Bar.StyledPopupHeaderRow {
                icon: "music_note"
                label: Translation.tr("Media")
            }

            SText {
                level: "secondary"
                text: `${cleanedTitle}${activePlayer?.trackArtist ? '\n' + activePlayer.trackArtist : ''}`
            }
        }
    }

}
