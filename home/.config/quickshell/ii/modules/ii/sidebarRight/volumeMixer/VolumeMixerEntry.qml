import qs.kit
import qs.modules.common
import qs.modules.common.widgets
import qs.services
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

/** One application of the mixer: its icon mutes it, the slider sets the volume. */
Item {
    id: root
    required property PwNode node
    readonly property bool muted: node?.audio?.muted ?? false
    readonly property real volume: node?.audio?.volume ?? 0
    readonly property string name: { // application.name -> description -> name
        const app = Audio.appNodeDisplayName(root.node), media = root.node?.properties["media.name"];
        return media != undefined ? `${app} • ${media}` : app;
    }
    PwObjectTracker {
        objects: [root.node]
    }
    implicitHeight: 44

    SControl {
        id: mute
        width: 36
        height: 36
        anchors.verticalCenter: parent.verticalCenter
        label: `${root.name}: ${tag.text}`
        onClicked: if (root.node?.audio) root.node.audio.muted = !root.node.audio.muted
        plate: Rectangle {
            parent: mute
            anchors.fill: parent
            radius: Theme.radius.control
            color: mute.down ? Theme.fillPressed : mute.hovered ? Theme.fill : Qt.alpha(Theme.fill, 0)
            Behavior on color { enabled: !mute.down; SFade {} }
            SFocusRing { shown: mute.focusVisible }
        }
        StyledImage {
            anchors { fill: parent; margins: 3 }
            opacity: root.muted ? 0.3 : 1
            Behavior on opacity { NumberAnimation { duration: Theme.duration(150) } }
            source: {
                const icon = AppSearch.guessIcon(root.node?.properties["application.icon-name"] ?? "");
                return Quickshell.iconPath(AppSearch.iconExists(icon) ? icon : AppSearch.guessIcon(root.node?.properties["node.name"] ?? ""), "image-missing");
            }
        }
        SIcon { visible: root.muted; anchors.centerIn: parent; name: root.node?.isSink ? "volume_off" : "mic_off"; size: 22; filled: true }
        SHelpTag { id: tag; text: root.muted ? Translation.tr("Click to turn on the sound") : Translation.tr("Click to turn off the sound") }
    }
    Column {
        x: 44
        width: parent.width - x
        anchors.verticalCenter: parent.verticalCenter
        SText { width: parent.width; text: root.name; style: "subheadline"; level: "secondary"; elide: Text.ElideRight }
        SSlider {
            id: slider
            width: parent.width
            text: root.name
            labelsHidden: true
            surface: Theme.mix(Appearance.m3colors.m3surfaceContainerHigh, Theme.label, Theme.fill2.a)
            value: root.volume
            valueText: at => `${Math.round(at * 100)}%`
            onEdited: at => { if (root.node?.audio) root.node.audio.volume = at; }
        }
    }
    onVolumeChanged: if (!slider.editing) slider.value = volume // A drag breaks the binding
}
