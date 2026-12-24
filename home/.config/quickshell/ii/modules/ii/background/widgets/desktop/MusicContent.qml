pragma ComponentBehavior: Bound
import qs.services
import qs.kit
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import QtQuick
import Quickshell.Services.Mpris
import Quickshell.Widgets

/**
 * What is playing, with a pause and the next one; in the medium size also the album and the previous one.
 * No position: players do not tell it, one would have to ask. SQuickMedia of the kit has only sample data and a clock of its own.
 */
WidgetContent {
    id: root
    readonly property MprisPlayer player: MprisController.activePlayer
    readonly property string title: StringUtils.cleanMusicTitle(player?.trackTitle) || (artist ? Translation.tr("Untitled") : "")
    readonly property string artist: player?.trackArtist ?? ""
    readonly property string album: player?.trackAlbum ?? ""
    readonly property string cover: player?.trackArtUrl ?? ""
    readonly property bool empty: title === "" // Also a player that has just been opened
    readonly property bool medium: size === "medium"
    readonly property bool colorful: plated && !empty && options.colors && !Theme.increaseContrast
    readonly property real iconSize: Math.round(20 * Math.max(1, Theme.textScale)) // As in the other widgets: each other size is another copy of the big font in memory

    summary: empty ? Translation.tr("Nothing is playing") : [title, artist, player?.isPlaying ? "" : Translation.tr("Paused")].filter(t => t).join(", ")
    picture: art.status === Image.Ready ? coverPlate : null
    clickable: !empty && MprisController.canOpenPlayer
    onClicked: MprisController.openPlayer()
    presses: empty || !readOnly ? [] : [
        ...(medium ? [{ item: back, action: "previous" }] : []), { item: toggle, action: "toggle" }, { item: forward, action: "next" }
    ].filter(one => one.item.enabled)

    // ---- Background of the colors of the cover

    property var tones: [] // Nine colors of the cover, by their places
    /** As much darker or lighter as the text on it needs */
    function readable(c: color): color {
        const end = Theme.dark ? "#000000" : "#ffffff";
        let tone = c;
        for (let part = 0.05; part < 1; part += 0.05) {
            const a = Theme.luminance(tone), b = Theme.luminance(Theme.mix(tone, Theme.label, 0.8)); // Not more than in `secondary`
            if ((Math.max(a, b) + 0.05) / (Math.min(a, b) + 0.05) >= 5) break;
            tone = Theme.mix(c, end, part);
        }
        return tone;
    }
    Loader {
        active: root.colorful && root.cover !== ""
        onActiveChanged: if (!active) root.tones = []
        sourceComponent: Canvas { // ColorQuantizer reads only local files, and most covers are on the web
            id: sampler
            readonly property string cover: root.cover
            property string asked
            width: 12
            height: 12
            opacity: 0
            function ask(): void {
                if (!available || asked === cover) return;
                asked = cover;
                if (isImageLoaded(cover)) requestPaint();
                else loadImage(cover);
            }
            onCoverChanged: ask()
            onAvailableChanged: ask()
            onImageLoaded: if (isImageLoaded(asked)) requestPaint(); else if (isImageError(asked)) root.tones = []
            onPaint: {
                if (!asked || !isImageLoaded(asked)) return;
                const context = getContext("2d");
                context.clearRect(0, 0, 12, 12);
                context.drawImage(asked, 0, 0, 12, 12);
                const data = context.getImageData(0, 0, 12, 12).data, found = [];
                for (let i = 0; i < 9; i++) {
                    let r = 0, g = 0, b = 0;
                    for (let k = 0; k < 16; k++) {
                        const at = ((Math.floor(i / 3) * 4 + (k >> 2)) * 12 + i % 3 * 4 + k % 4) * 4;
                        r += data[at]; g += data[at + 1]; b += data[at + 2];
                    }
                    found.push(Qt.rgba(r / 4080, g / 4080, b / 4080, 1)); // 16 × 255
                }
                root.tones = found;
                unloadImage(asked); // Decoded in its full size
            }
        }
    }
    Loader {
        active: root.colorful && root.tones.length === 9
        anchors { fill: parent; margins: -root.margin }
        sourceComponent: SMeshGradient {
            radius: root.outerRadius
            colors: root.tones.map(root.readable)
            NumberAnimation on opacity { from: 0; to: 1; duration: Theme.duration(220) }
        }
    }

    // ---- Content

    WidgetNotice { visible: root.empty; widget: root; icon: "music_off"; title: Translation.tr("Nothing is playing") }
    Item {
        visible: !root.empty
        anchors.fill: parent
        ClippingRectangle { // Not SAsyncImage: it decodes the cover in its full size
            id: coverPlate
            width: root.medium ? parent.height : Math.round(parent.height * 0.42)
            height: width
            radius: Math.max(Theme.radius.small, Theme.concentric(root.outerRadius, root.margin))
            color: Theme.fill2
            SIcon { anchors.centerIn: parent; visible: art.status !== Image.Ready; name: "music_note"; size: root.iconSize; filled: true; renderType: Text.NativeRendering; color: root.secondary }
            StyledImage { id: art; anchors.fill: parent; source: root.cover; fillMode: Image.PreserveAspectCrop }
        }
        Column {
            anchors { left: root.medium ? coverPlate.right : parent.left; leftMargin: root.medium ? root.margin : 0; right: parent.right; top: root.medium ? parent.top : coverPlate.bottom; topMargin: root.medium ? 0 : Math.round(6 * Theme.textScale) }
            SText { width: parent.width; text: root.title; emphasized: true; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight }
            SText { width: parent.width; visible: text !== ""; text: root.artist; style: "callout"; color: root.secondary; elide: Text.ElideRight }
            SText { width: parent.width; visible: root.medium && text !== ""; text: root.album; font.pixelSize: root.smallText; color: root.secondary; elide: Text.ElideRight }
        }
        component Button: MediaButton { // Each lets one choose the player and where the sound goes
            property alias held: quick.held
            WidgetMenuSpot { id: quick; anchors.fill: parent; widget: root; kind: "music"; control: parent }
        }
        MouseArea { // A disabled button lets the press through, and it would open the player
            width: buttons.width
            height: buttons.height
            x: root.medium ? coverPlate.width + root.margin : parent.width - width // Not anchors: undefined does not give the place back when the size changes
            y: root.medium ? parent.height - height : (coverPlate.height - height) / 2
            Row {
                id: buttons
                spacing: root.medium ? 6 : 0 // 6: as in the player of the menu bar
                Button {
                    id: back
                    visible: root.medium
                    anchors.verticalCenter: parent.verticalCenter
                    icon: "fast_rewind"
                    label: Translation.tr("Previous")
                    enabled: MprisController.canGoPrevious
                    onClicked: if (!held) MprisController.previous()
                }
                Button {
                    id: toggle
                    main: true
                    icon: root.player?.isPlaying ? "pause" : "play_arrow"
                    label: root.player?.isPlaying ? Translation.tr("Pause") : Translation.tr("Play")
                    enabled: MprisController.canTogglePlaying
                    onClicked: if (!held) MprisController.togglePlaying()
                }
                Button {
                    id: forward
                    anchors.verticalCenter: parent.verticalCenter
                    icon: "fast_forward"
                    label: Translation.tr("Next")
                    enabled: MprisController.canGoNext
                    onClicked: if (!held) MprisController.next()
                }
            }
        }
    }
}
