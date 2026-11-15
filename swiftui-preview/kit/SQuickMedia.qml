import QtQuick

/** Now Playing, a tile of SQuickPanel. Sample data: it keeps its own time while it plays. tracks: [{ title, artist, length, colors: [a, b] }] */
SHull {
    id: root
    property var tracks: []
    property int index: 0
    property bool playing: false
    property real position: 0 // Seconds
    property bool liquidApart: true // Too large to flow
    readonly property var track: tracks[index] ?? { title: Theme.tr("Нічого не грає"), artist: "", length: 0, colors: [Theme.gray, Theme.gray] }
    readonly property real length: Math.max(1, track.length)
    implicitHeight: 116 + extra
    readonly property real extra: Math.max(0, Math.ceil(name.implicitHeight + artist.implicitHeight) - 34) // Larger text
    radius: 24
    color: Theme.fill
    borderWidth: Theme.increaseContrast ? 1 : 0; borderColor: Theme.controlBorder
    function skip(by: int): void { if (!tracks.length) return; if (by < 0 && position > 3) { position = 0; return; } index = (index + by + tracks.length) % tracks.length; position = 0; }
    function time(s: real): string { return `${Math.floor(s / 60)}:${String(Math.floor(s % 60)).padStart(2, "0")}`; }
    Timer { interval: 1000; repeat: true; running: root.playing && root.visible; onTriggered: if (root.position + 1 >= root.length) root.skip(1); else root.position += 1 } // Once a second: no waves
    rim: Theme.dark ? 0.3 : 0.5

    Rectangle { // Cover
        id: cover
        x: 12; y: 12; width: 92; height: width
        radius: Theme.concentric(root.radius, 12)
        gradient: Gradient { GradientStop { position: 0; color: root.track.colors[0] } GradientStop { position: 1; color: root.track.colors[1] } }
        scale: root.playing ? 1 : 0.9
        Behavior on scale { SSpring { response: 0.45; dampingFraction: 0.6; epsilon: 0.001 } }
        SIcon { anchors.centerIn: parent; name: "music_note"; size: 34; filled: true; color: "#ffffff"; opacity: 0.9 }
        SGlassRim { strength: 0.6 }
    }
    Item {
        x: cover.x + cover.width + 14; width: parent.width - x - 14; height: parent.height
        SText { id: name; y: 13; width: parent.width; text: root.track.title; emphasized: true; elide: Text.ElideRight }
        SText { id: artist; anchors.top: name.bottom; anchors.topMargin: 1; width: parent.width; text: root.track.artist; style: "callout"; level: "secondary"; elide: Text.ElideRight }
        SControl { // Seeking: the bar thickens under the hand
            id: bar
            y: 51 + root.extra; width: parent.width; height: 16
            label: Theme.tr("Час"); role: Accessible.Slider
            liquid: false
            enabled: root.tracks.length > 0
            readonly property real share: Math.max(0, Math.min(1, root.position / root.length))
            function seek(): void { root.position = Math.max(0, Math.min(1, pressPoint.x / width)) * root.length; }
            preventStealing: true
            property bool grabbed: false
            onPressed: if (!keyDown) { grabbed = true; seek(); }
            onReleased: grabbed = false
            onPressPointChanged: if (grabbed) seek()
            Keys.onLeftPressed: root.position = Math.max(0, root.position - 5)
            Keys.onRightPressed: root.position = Math.min(root.length, root.position + 5)
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width; height: bar.grabbed ? 10 : bar.hovered ? 8 : 5; radius: height / 2
                color: Theme.track
                Behavior on height { SSpring { response: 0.28; dampingFraction: 0.6 } }
                Rectangle { width: Math.max(height, parent.width * bar.share); height: parent.height; radius: height / 2; color: Theme.label }
                SFocusRing { shown: bar.focusVisible }
            }
        }
        SText { y: 78 + root.extra; text: root.time(root.position); style: "subheadline"; level: "secondary"; font.features: ({ tnum: 1 }) }
        SText { y: 78 + root.extra; anchors.right: parent.right; text: root.time(root.track.length); style: "subheadline"; level: "secondary"; font.features: ({ tnum: 1 }) }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 68 + root.extra; spacing: 6
            Repeater {
                model: [["fast_rewind", Theme.tr("Попередня"), 32], ["", "", 40], ["fast_forward", Theme.tr("Наступна"), 32]]
                SControl {
                    id: key
                    required property var modelData
                    required property int index
                    hull: root; preventStealing: true
                    width: modelData[2]; height: width; anchors.verticalCenter: parent.verticalCenter
                    label: index === 1 ? root.playing ? Theme.tr("Пауза") : Theme.tr("Грати") : modelData[1]
                    enabled: root.tracks.length > 0
                    onClicked: if (index === 1) root.playing = !root.playing; else root.skip(index - 1)
                    plate: Rectangle { parent: key; anchors.fill: parent; radius: width / 2; color: key.down ? Theme.fillPressed : key.hovered || key.index === 1 ? Theme.fill : "transparent"; SFocusRing { shown: key.focusVisible } }
                    SIcon { anchors.centerIn: parent; name: key.index === 1 ? root.playing ? "pause" : "play_arrow" : key.modelData[0]; size: key.index === 1 ? 30 : 24; filled: true }
                }
            }
        }
    }
}
