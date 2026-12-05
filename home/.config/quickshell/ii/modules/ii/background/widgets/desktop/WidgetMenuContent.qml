pragma ComponentBehavior: Bound
import qs
import qs.services
import qs.kit
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.modules.ii.sidebarRight
import qs.modules.ii.sidebarRight.bluetoothDevices
import qs.modules.ii.sidebarRight.nightLight
import qs.modules.ii.sidebarRight.wifiNetworks
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower

/**
 * What a button of a desktop widget lets one choose, by `kind`. Networks, devices and night light are those of the right sidebar.
 * A menu that is only a list closes with the choice. One with switches, levels or devices stays, so that the result is seen.
 */
Item {
    id: root
    required property string kind
    readonly property string title: loader.item?.title ?? ""
    signal leave(var then) // Close it, and then do this. null: only close
    implicitHeight: loader.item?.implicitHeight ?? 0

    Loader {
        id: loader
        width: parent.width
        sourceComponent: ({ network, bluetooth, audio, mic, nightLight, darkMode, idleInhibitor, powerProfile, musicRecognition, screenSnip, session, music, pomodoro })[root.kind] ?? null
    }

    component Page: ColumnLayout {
        property string title
        spacing: 12
    }
    component Header: RowLayout { // The title, with a switch for what the button turns on and off
        id: header
        property alias text: name.text
        property alias working: name.working
        property bool switches: false
        property bool isOn: false
        property bool ready: true
        signal switched(bool on)
        Layout.fillWidth: true
        spacing: 10
        DialogHeader { id: name; Layout.fillWidth: true }
        DialogSwitch {
            visible: header.switches
            width: implicitWidth
            text: name.text
            labelsHidden: true
            source: header.isOn
            enabled: header.ready
            onToggled: on => header.switched(on)
        }
    }
    component More: SButton {
        property string page // Of the settings
        text: Translation.tr("Settings…")
        borderShape: "capsule"
        onTriggered: root.leave(() => Quickshell.execDetached([`${Directories.scriptPath}/settings.sh`, page]))
    }
    component Choices: DialogListFrame { // items: { icon, title, status, selected, enabled, action, asks }. asks: name of the button that confirms it
        id: choices
        property var items: []
        property string empty
        property string emptyIcon
        Layout.fillHeight: false
        implicitHeight: items.length === 0 ? 120 : Math.min(rows.contentHeight, 270)
        StyledListView {
            id: rows
            anchors.fill: parent
            clip: true
            spacing: 0
            animateAppearance: false
            interactive: contentHeight > height
            model: choices.items.length // By number: a changed state must not make the rows anew
            delegate: DialogRow {
                id: row
                required property int index
                readonly property var entry: choices.items[index] ?? {}
                icon: entry.icon ?? ""
                title: entry.title ?? ""
                status: entry.status ?? ""
                selected: entry.selected ?? false
                mark: selected ? "check" : ""
                markColor: selected ? Theme.accent : Theme.label2
                expandable: entry.asks !== undefined
                onClicked: expandable ? expanded = !expanded : entry.action()
                Row {
                    anchors.right: parent.right
                    spacing: 8
                    visible: row.expandable
                    SButton { text: Translation.tr("Cancel"); borderShape: "capsule"; onTriggered: row.expanded = false }
                    SButton { text: row.entry.asks ?? ""; buttonStyle: "borderedProminent"; buttonRole: "destructive"; borderShape: "capsule"; onTriggered: row.entry.action() }
                }
            }
        }
        SContentUnavailable { anchors.fill: parent; visible: choices.items.length === 0; icon: choices.emptyIcon; title: choices.empty }
    }

    // ---- Network and devices

    Component {
        id: network
        Page {
            title: Translation.tr("Wi-Fi")
            readonly property bool on: Network.wifiEnabled
            onOnChanged: look()
            function look(): void { if (on) Network.rescanWifi(); }
            Header { text: parent.title; working: Network.wifiScanning; switches: true; isOn: Network.wifiEnabled; onSwitched: on => Network.enableWifi(on) }
            WifiList {
                Layout.fillHeight: false
                Layout.preferredHeight: count === 0 ? 140 : Math.min(contentHeight, 310)
                onLeaving: root.leave(null)
            }
            More { page: "wifi" }
        }
    }
    Component {
        id: bluetooth
        Page {
            id: devices
            title: Translation.tr("Bluetooth")
            readonly property bool on: BluetoothStatus.enabled
            readonly property var adapter: Bluetooth.defaultAdapter
            function search(on: bool): void { if (adapter && adapter.discovering !== on) adapter.discovering = on; }
            onOnChanged: if (on) search(true)
            Component.onDestruction: search(false)
            Header { text: devices.title; working: list.searching; switches: true; isOn: devices.on; ready: BluetoothStatus.available; onSwitched: on => devices.adapter.enabled = on }
            BluetoothList {
                id: list
                Layout.fillHeight: false
                Layout.preferredHeight: count === 0 ? 140 : Math.min(contentHeight, 310)
            }
            More { page: "bluetooth" }
        }
    }

    // ---- Sound

    component Sound: ColumnLayout { // The level and the devices of one direction
        id: sound
        property bool isSink: true
        readonly property var node: isSink ? Audio.sink : Audio.source
        readonly property var devices: isSink ? Audio.outputDevices : Audio.inputDevices
        spacing: 12
        DialogSection {
            enabled: sound.node !== null
            opacity: enabled ? 1 : Theme.disabledOpacity
            DialogLevel {
                title: sound.isSink ? Translation.tr("Volume") : Translation.tr("Microphone")
                source: Audio.level(sound.node)
                note: `${Math.round(source * 100)}%`
                onMoved: at => Audio.setLevel(sound.node, at)
            }
        }
        Choices {
            empty: Translation.tr("No devices")
            emptyIcon: sound.isSink ? "volume_off" : "mic_off"
            items: sound.devices.map(device => ({
                icon: !sound.isSink ? "mic" : device.name.startsWith("bluez") ? "headphones" : "speaker",
                title: Audio.friendlyDeviceName(device), selected: device.id === sound.node?.id,
                action: () => sound.isSink ? Audio.setDefaultSink(device) : Audio.setDefaultSource(device)
            }))
        }
    }
    component SoundPage: Page {
        id: page
        property bool isSink: true
        readonly property var node: isSink ? Audio.sink : Audio.source
        title: isSink ? Translation.tr("Sound output") : Translation.tr("Sound input")
        Header { text: page.title; switches: true; ready: page.node?.audio ? true : false; isOn: page.node?.audio ? !page.node.audio.muted : false; onSwitched: on => page.node.audio.muted = !on }
        Sound { isSink: page.isSink }
        More { page: parent.isSink ? "sound" : "microphone" }
    }
    Component { id: audio; SoundPage {} }
    Component { id: mic; SoundPage { isSink: false } }
    Component {
        id: music
        Page {
            title: Translation.tr("Music")
            Header { text: parent.title }
            Choices {
                empty: Translation.tr("Nothing is playing")
                emptyIcon: "music_off"
                items: Array.from(MprisController.players).map(player => ({
                    icon: player.isPlaying ? "play_arrow" : "music_note", title: player.identity || Translation.tr("Player"), status: player.trackTitle ?? "",
                    selected: player === MprisController.activePlayer, action: () => MprisController.trackedPlayer = player
                }))
            }
            SText { Layout.leftMargin: 10; Layout.bottomMargin: -6; text: Translation.tr("Sound output"); style: "subheadline"; emphasized: true; level: "secondary" }
            Sound {}
        }
    }
    Component {
        id: musicRecognition
        Page {
            title: Translation.tr("Recognize music")
            Header { text: parent.title }
            Choices {
                items: [[SongRec.MonitorSource.Monitor, "music_note", Translation.tr("System sound")], [SongRec.MonitorSource.Input, "mic", Translation.tr("Microphone")]].map(([source, icon, title]) => ({
                    icon, title, selected: SongRec.monitorSource === source, action: () => { SongRec.toggleMonitorSource(source); root.leave(null); }
                }))
            }
        }
    }

    // ---- Look, time and power

    Component {
        id: nightLight
        Page {
            title: Translation.tr("Night light")
            NightLightControls {}
            More { page: "display" }
        }
    }
    Component {
        id: darkMode
        Page {
            title: Translation.tr("Theme")
            Component.onCompleted: Hyprsunset.fetchState()
            Header { text: parent.title }
            Choices {
                items: [[false, "light_mode", Translation.tr("Light")], [true, "dark_mode", Translation.tr("Dark")]].map(([dark, icon, title]) => ({
                    icon, title, selected: Appearance.m3colors.darkmode === dark, action: () => { if (Appearance.m3colors.darkmode !== dark) MaterialThemeLoader.setDarkMode(dark); }
                }))
            }
            NightLightControls {}
        }
    }
    Component {
        id: idleInhibitor
        Page {
            id: awake
            title: Translation.tr("Keep awake")
            function row(minutes: int, title: string): var { return { icon: "timer", title, action: () => { Idle.keepFor(minutes); root.leave(null); } }; }
            Header { text: parent.title; switches: true; isOn: Idle.inhibit; onSwitched: on => Idle.toggleInhibit(on) }
            SText { visible: Idle.until > 0; Layout.leftMargin: 10; text: Translation.tr("Until %1").arg(Translation.locale.toString(new Date(Idle.until), Config.options.time.format)); level: "secondary" }
            Choices {
                items: [
                    awake.row(30, Translation.tr("%1 min").arg(30)), awake.row(60, Translation.tr("%1 h").arg(1)), awake.row(120, Translation.tr("%1 h").arg(2)), awake.row(240, Translation.tr("%1 h").arg(4)),
                    Object.assign(awake.row(0, Translation.tr("Until I turn it off")), { icon: "all_inclusive", selected: Idle.inhibit && Idle.until === 0 })
                ]
            }
        }
    }
    Component {
        id: powerProfile
        Page {
            title: Translation.tr("Power mode")
            Header { text: parent.title }
            Choices {
                items: [[PowerProfile.PowerSaver, "energy_savings_leaf", Translation.tr("Power saver")], [PowerProfile.Balanced, "airwave", Translation.tr("Balanced")], [PowerProfile.Performance, "local_fire_department", Translation.tr("High performance")]]
                    .filter(([profile]) => profile !== PowerProfile.Performance || PowerProfiles.hasPerformanceProfile)
                    .map(([profile, icon, title]) => ({ icon, title, selected: PowerProfiles.profile === profile, action: () => { PowerProfiles.profile = profile; root.leave(null); } }))
            }
            More { page: "power" }
        }
    }
    Component {
        id: pomodoro
        Page {
            title: Translation.tr("Pomodoro")
            component Minutes: Item {
                id: line
                property string text
                property string key // In Config.options.time.pomodoro
                property int most: 60
                property int step: 1
                width: parent.width
                height: stepper.height
                SText { anchors { left: parent.left; right: stepper.left; rightMargin: 8; verticalCenter: parent.verticalCenter } text: line.text; elide: Text.ElideRight }
                SStepper {
                    id: stepper
                    anchors.right: parent.right
                    text: line.text
                    labelsHidden: true
                    from: 1
                    to: line.most
                    step: line.step
                    value: Math.round(Config.options.time.pomodoro[line.key] / 60)
                    onEdited: minutes => {
                        const fresh = !TimerService.pomodoroRunning && TimerService.pomodoroSecondsLeft === TimerService.pomodoroLapDuration;
                        Config.options.time.pomodoro[line.key] = minutes * 60;
                        if (fresh) TimerService.pomodoroSecondsLeft = TimerService.pomodoroLapDuration; // Or a timer that has not begun would look paused
                    }
                }
            }
            Header { text: parent.title }
            DialogSection { // Limits as in the settings
                Minutes { text: Translation.tr("Focus, min"); key: "focus"; most: 180; step: 5 }
                Minutes { text: Translation.tr("Break, min"); key: "breakTime" }
                Minutes { text: Translation.tr("Long break, min"); key: "longBreak"; most: 120; step: 5 }
            }
            More { page: "general" }
        }
    }

    // ---- Actions

    Component {
        id: screenSnip
        Page {
            title: Translation.tr("Screenshot")
            // By IPC, as the button: the selector is in another part of the shell. A moment later, when the menu is off the screen
            function row(what: string, icon: string, title: string): var { return { icon, title, action: () => root.leave(() => Quickshell.execDetached(["qs", "-p", Quickshell.shellPath(""), "ipc", "call", "region", what])) }; }
            Header { text: parent.title }
            Choices {
                items: [
                    parent.row("screenshot", "screenshot_region", Translation.tr("Screenshot of an area")), parent.row("ocr", "text_fields", Translation.tr("Recognize text")),
                    parent.row("search", "image_search", Translation.tr("Search with Google Lens")), parent.row("record", "videocam", Translation.tr("Record region")),
                    parent.row("recordWithSound", "mic", Translation.tr("Record region with sound"))
                ]
            }
        }
    }
    Component {
        id: session
        Page {
            title: Translation.tr("Session")
            Component.onCompleted: SessionWarnings.refresh()
            // What ends the work asks once more, here as there is no screen of its own to think on
            function row(what: string, icon: string, title: string, asks: bool): var { return { icon, title, asks: asks ? title : undefined, action: () => root.leave(() => Session[what]()) }; }
            Header { text: parent.title }
            component Warning: RowLayout {
                property alias text: said.text
                Layout.fillWidth: true
                Layout.leftMargin: 10
                spacing: 8
                SIcon { name: "warning"; filled: true; size: 16; color: Theme.orange }
                SText { id: said; Layout.fillWidth: true; wrapMode: Text.Wrap; style: "subheadline" }
            }
            Warning { visible: SessionWarnings.downloadRunning; text: Translation.tr("A download is possibly in progress. Examine the Downloads folder.") }
            Warning { visible: SessionWarnings.packageManagerRunning; text: Translation.tr("The package manager is in use") }
            Choices {
                items: [
                    parent.row("lock", "lock", Translation.tr("Lock"), false), parent.row("suspend", "dark_mode", Translation.tr("Sleep"), false), parent.row("logout", "logout", Translation.tr("Sign out"), true),
                    parent.row("reboot", "restart_alt", Translation.tr("Restart"), true), parent.row("poweroff", "power_settings_new", Translation.tr("Shut down"), true)
                ]
            }
        }
    }
}
