pragma ComponentBehavior: Bound
import qs
import qs.modules.common
import qs.services
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower

Item {
    id: root
    property color colIcon: Appearance.colors.colOnLayer2
    property bool borderless: Config.options.bar.borderless
    readonly property var options: Config.options.bar.utilButtons
    implicitWidth: row.implicitWidth + row.spacing * 2
    implicitHeight: row.implicitHeight

    component Tool: Loader {
        id: tool
        required property string icon
        required property string label
        property bool filled: false
        signal clicked
        visible: active
        sourceComponent: CircleUtilButton {
            icon: tool.icon
            filled: tool.filled
            label: tool.label
            ink: root.colIcon
            onClicked: tool.clicked()
        }
    }

    Row {
        id: row
        spacing: 4
        anchors.centerIn: parent

        Tool {
            active: root.options.showScreenSnip
            icon: "screenshot_region"
            filled: true
            label: Translation.tr("Take a screenshot")
            onClicked: Quickshell.execDetached(["qs", "-p", Quickshell.shellPath(""), "ipc", "call", "region", "screenshot"])
        }
        Tool {
            active: root.options.showScreenRecord
            icon: "videocam"
            filled: true
            label: Translation.tr("Record the screen")
            onClicked: Quickshell.execDetached([Directories.recordScriptPath])
        }
        Tool {
            active: root.options.showColorPicker
            icon: "colorize"
            filled: true
            label: Translation.tr("Color picker")
            onClicked: Quickshell.execDetached(["hyprpicker", "-a"])
        }
        Tool {
            active: root.options.showKeyboardToggle
            icon: "keyboard"
            label: Translation.tr("Show or hide the keyboard")
            onClicked: GlobalStates.oskOpen = !GlobalStates.oskOpen
        }
        Tool {
            active: root.options.showMicToggle
            icon: Pipewire.defaultAudioSource?.audio?.muted ? "mic_off" : "mic"
            label: Translation.tr("Turn the microphone on or off")
            onClicked: Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_SOURCE@", "toggle"])
        }
        Tool {
            active: root.options.showDarkModeToggle
            icon: Appearance.m3colors.darkmode ? "light_mode" : "dark_mode"
            label: Translation.tr("Change between the light and dark theme")
            onClicked: MaterialThemeLoader.toggleLightDark()
        }
        Tool {
            active: root.options.showPerformanceProfileToggle
            icon: PowerProfiles.profile === PowerProfile.PowerSaver ? "energy_savings_leaf" : PowerProfiles.profile === PowerProfile.Performance ? "local_fire_department" : "airwave"
            label: Translation.tr("Change the power mode")
            onClicked: {
                const order = [PowerProfile.PowerSaver, PowerProfile.Balanced, ...(PowerProfiles.hasPerformanceProfile ? [PowerProfile.Performance] : [])];
                PowerProfiles.profile = order[(order.indexOf(PowerProfiles.profile) + 1) % order.length];
            }
        }
    }
}
