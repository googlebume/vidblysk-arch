import qs.kit
import qs.services
import qs.modules.common
import QtQuick
import Quickshell

/** Brightness, volume and microphone on one surface. Dimming below the lowest brightness is in the settings and on the keys. */
Item {
    id: root

    property var screen: root.QsWindow.window?.screen
    property var brightnessMonitor: Brightness.getMonitorForScreen(screen)
    property real outerRadius: 0 // Of the panel, `gap` around this surface
    property real gap: 0

    implicitWidth: 300
    implicitHeight: rows.implicitHeight + rows.y * 2

    SHull {
        id: bed
        anchors.fill: parent
        radius: Math.min(height / 2, Theme.concentric(root.outerRadius, root.gap))
        rim: Theme.dark ? 0.3 : 0.5
        borderWidth: Theme.increaseContrast ? 1 : 0
        borderColor: Theme.controlBorder
    }
    Column {
        id: rows
        anchors { left: parent.left; right: parent.right; leftMargin: 6; rightMargin: 14 }
        y: 4

        Loader {
            width: parent.width
            visible: active
            active: Config.options.sidebar.quickSliders.showBrightness
            sourceComponent: QuickSlider {
                text: Translation.tr("Brightness")
                icon: "light_mode"
                enabled: (root.brightnessMonitor ?? null) !== null
                source: root.brightnessMonitor?.brightness ?? 0
                percent: source * 100
                onMoved: value => {
                    if (Hyprsunset.gamma !== 100) Hyprsunset.setGamma(100); // Dimmed by the keys: the slider takes over
                    root.brightnessMonitor.setBrightness(value);
                }
            }
        }
        Loader {
            width: parent.width
            visible: active
            active: Config.options.sidebar.quickSliders.showVolume
            sourceComponent: AudioSlider {
                node: Audio.sink
                text: Translation.tr("Volume")
                icon: muted ? "volume_off" : "volume_up"
            }
        }
        Loader {
            width: parent.width
            visible: active
            active: Config.options.sidebar.quickSliders.showMic
            sourceComponent: AudioSlider {
                node: Audio.source
                text: Translation.tr("Microphone")
                icon: muted ? "mic_off" : "mic"
            }
        }
    }

    component AudioSlider: QuickSlider {
        required property var node
        readonly property bool muted: node?.audio?.muted ?? false
        enabled: (node ?? null) !== null
        mutes: true
        source: Audio.level(node)
        percent: source * 100
        onMoved: value => Audio.setLevel(node, value)
        onMuteClicked: node.audio.muted = !node.audio.muted
    }
    component QuickSlider: Item {
        id: row
        property string text
        property string icon
        property real source // What the service says
        property real percent
        property bool mutes: false
        signal moved(real value)
        signal muteClicked
        implicitHeight: 38
        onSourceChanged: if (!slider.editing) slider.value = source // A drag breaks the binding
        SControl {
            id: mute
            width: 34
            height: 34
            anchors.verticalCenter: parent.verticalCenter
            enabled: row.enabled && row.mutes
            opacity: row.enabled ? 1 : Theme.disabledOpacity
            hull: bed
            label: `${row.text}: ${row.source > 0 ? Translation.tr("Click to turn off the sound") : Translation.tr("Click to turn on the sound")}`
            Accessible.ignored: !row.mutes
            onClicked: row.muteClicked()
            plate: Rectangle {
                parent: mute
                anchors.fill: parent
                radius: width / 2
                color: mute.down ? Theme.fillPressed : mute.hovered ? Theme.fill : Qt.alpha(Theme.fill, 0)
                Behavior on color { enabled: !mute.down; SFade {} }
                SFocusRing { shown: mute.focusVisible }
            }
            SSymbolEffect { visible: !slider.editing; anchors.centerIn: parent; name: row.icon; size: 20; filled: true }
            SText { visible: slider.editing; anchors.centerIn: parent; text: `${Math.round(row.percent)}%`; style: "subheadline"; emphasized: true; font.features: ({ tnum: 1 }) }
        }
        SSlider {
            id: slider
            x: 40
            width: parent.width - x
            anchors.verticalCenter: parent.verticalCenter
            enabled: row.enabled
            labelsHidden: true
            text: row.text
            value: row.source
            surface: Theme.mix(Appearance.m3colors.m3surfaceContainer, Theme.label, Theme.fill.a)
            onEdited: value => row.moved(value)
            valueText: at => `${Math.round(at * 100)}%`
            Accessible.description: `${Math.round(row.percent)}%`
            SHelpTag { text: `${row.text} ${Math.round(row.percent)}%` }
        }
    }
}
