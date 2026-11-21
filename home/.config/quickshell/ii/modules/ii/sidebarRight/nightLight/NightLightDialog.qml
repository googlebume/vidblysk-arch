import qs.kit
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.ii.sidebarRight
import QtQuick
import QtQuick.Layouts
import Quickshell

WindowDialog {
    id: root
    property var screen: root.QsWindow.window?.screen
    property var brightnessMonitor: Brightness.getMonitorForScreen(screen)
    readonly property real warmest: 1200
    readonly property real coldest: 6500

    DialogHeader {
        id: heading
        text: Translation.tr("Eye protection")
    }

    Section {
        title: Translation.tr("Night light")
        Switch {
            icon: "bedtime"
            tint: Theme.green
            text: Translation.tr("Turn on now")
            source: Hyprsunset.temperatureActive
            onToggled: on => Hyprsunset.toggleTemperature(on)
        }
        Switch {
            icon: "night_sight_auto"
            tint: Theme.green
            text: Translation.tr("Automatic")
            source: Config.options.light.night.automatic
            onToggled: on => Config.options.light.night.automatic = on
        }
        Level { // To the right it is warmer, so the numbers go down
            title: Translation.tr("Intensity")
            readonly property real kelvin: Config.options.light.night.colorTemperature
            source: (root.coldest - kelvin) / (root.coldest - root.warmest)
            note: `${Math.round(kelvin)} K`
            onMoved: at => Config.options.light.night.colorTemperature = Math.round(root.coldest - at * (root.coldest - root.warmest))
        }
    }
    Section {
        title: Translation.tr("Flash protection (experimental)")
        Switch {
            icon: "filter"
            text: Translation.tr("Dim the content")
            source: HyprlandAntiFlashbangShader.enabled
            onToggled: on => on ? HyprlandAntiFlashbangShader.enable() : HyprlandAntiFlashbangShader.disable()
            SHelpTag { text: root.plain(Translation.tr("<b>Dims the content of the screen</b> when it is too bright.<br><br>Good: the effect is immediate.<br>Bad: it uses more power and can change colors.<br><br><i>This uses a Hyprland screen shader.</i>")) }
        }
        Switch {
            icon: "light_mode"
            text: Translation.tr("Change the brightness")
            source: Config.options.light.antiFlashbang.enable
            onToggled: on => Config.options.light.antiFlashbang.enable = on
            SHelpTag { text: root.plain(Translation.tr("Changes <b>the brightness of the display</b>.<br><br>Good: it uses less power and does not change colors.<br>Bad: the effect is not immediate.<br><br><i>The brightness changes after each Hyprland event.</i>")) }
        }
    }
    Section {
        Level {
            title: Translation.tr("Brightness")
            source: root.brightnessMonitor?.brightness ?? 0
            enabled: (root.brightnessMonitor ?? null) !== null
            note: `${Math.round(source * 100)}%`
            onMoved: at => root.brightnessMonitor.setBrightness(at)
        }
        Level {
            title: Translation.tr("Gamma")
            from: Hyprsunset.gammaLowerLimit / 100
            source: Hyprsunset.gamma / 100
            note: `${Math.round(source * 100)}%`
            onMoved: at => Hyprsunset.setGamma(at * 100)
        }
    }

    DialogButtons {
        onDone: root.dismiss()
    }

    function plain(html: string): string { return html.replace(/<br>/g, "\n").replace(/<[^>]*>/g, ""); } // A tag of the kit is plain text

    component Section: ColumnLayout {
        id: section
        property string title
        default property alias rows: rows.data
        Layout.fillWidth: true
        spacing: 6
        SText { visible: text !== ""; Layout.leftMargin: 10; text: section.title; style: "subheadline"; emphasized: true; level: "secondary" }
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: rows.implicitHeight + 20
            radius: Theme.radius.card
            color: Theme.fill2
            border { width: Theme.increaseContrast ? 1 : 0; color: Theme.controlBorder }
            Column { id: rows; anchors { fill: parent; leftMargin: 12; rightMargin: 12; topMargin: 10 } spacing: 10 }
        }
    }
    component Switch: SToggle {
        property bool source
        width: parent.width
        toggleStyle: "switch"
        isOn: source
        onSourceChanged: isOn = source // A click breaks the binding
    }
    component Level: Column {
        id: level
        property string title
        property string note
        property real from: 0
        property real source
        signal moved(real at)
        width: parent.width
        spacing: 2
        Item {
            width: parent.width
            height: name.height
            SText { id: name; text: level.title }
            SText { anchors.right: parent.right; text: level.note; level: "secondary"; font.features: ({ tnum: 1 }) }
        }
        SSlider {
            id: slider
            width: parent.width
            labelsHidden: true
            text: level.title
            surface: Theme.mix(Appearance.m3colors.m3surfaceContainerHigh, Theme.label, Theme.fill2.a)
            from: level.from
            value: level.source
            onEdited: at => level.moved(at)
            valueText: at => `${Math.round(at * 100)}%`
            Connections { target: level; function onSourceChanged() { if (!slider.editing) slider.value = level.source; } }
        }
    }
}
