pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.kit

ContentPage {
    id: page
    forceWidth: true

    readonly property var options: [scrollFactor, naturalScroll, tap, tapDrag, dragLock, clickfinger, middleButton, typing, swipeInvert, swipeForever, swipeNew, swipeDistance, swipeCancel]
    readonly property list<string> keys: [...options.map(option => option.key), ...Object.keys(HyprSettings.values).filter(key => key.startsWith("device:"))]
    HyprOption { id: mouseSpeed; key: "input:sensitivity"; fallback: 0 } // Applies to the touchpad without its own speed
    HyprOption { id: scrollFactor; key: "input:touchpad:scroll_factor"; fallback: 1 }
    HyprOption { id: naturalScroll; key: "input:touchpad:natural_scroll"; fallback: true }
    HyprOption { id: tap; key: "input:touchpad:tap_to_click"; fallback: true }
    HyprOption { id: tapDrag; key: "input:touchpad:tap_and_drag"; fallback: true }
    HyprOption { id: dragLock; key: "input:touchpad:drag_lock"; fallback: 0 }
    HyprOption { id: clickfinger; key: "input:touchpad:clickfinger_behavior"; fallback: true }
    HyprOption { id: middleButton; key: "input:touchpad:middle_button_emulation"; fallback: false }
    HyprOption { id: typing; key: "input:touchpad:disable_while_typing"; fallback: true }
    HyprOption { id: swipeInvert; key: "gestures:workspace_swipe_invert"; fallback: true }
    HyprOption { id: swipeForever; key: "gestures:workspace_swipe_forever"; fallback: true }
    HyprOption { id: swipeNew; key: "gestures:workspace_swipe_create_new"; fallback: true }
    HyprOption { id: swipeDistance; key: "gestures:workspace_swipe_distance"; fallback: 700 }
    HyprOption { id: swipeCancel; key: "gestures:workspace_swipe_cancel_ratio"; fallback: 0.2 }

    property list<var> touchpads: []
    property bool polled: false
    // The one with a speed of its own stays adjustable while it is missing
    readonly property list<string> names: touchpads.length > 0 ? touchpads.map(device => device.name)
        : Object.keys(HyprSettings.values).map(key => key.match(/^device:(.+):sensitivity$/)?.[1]).filter(name => name)
    readonly property real speed: HyprSettings.values[`device:${names[0]}:sensitivity`] ?? mouseSpeed.value
    Timer { // Hyprland doesn't tell when a device comes or goes
        interval: 3000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: devicesProc.running = true
    }
    Process {
        id: devicesProc
        command: [Quickshell.shellPath("scripts/hyprland/pointer_devices.py")]
        stdout: StdioCollector {
            onStreamFinished: {
                if (!text) return;
                const found = JSON.parse(text).touchpads;
                if (JSON.stringify(found) !== JSON.stringify(page.touchpads)) page.touchpads = found;
                page.polled = true;
            }
        }
    }

    property bool recovers: false // See "Lenovo 82XF touchpad" in README.md
    Process {
        running: true
        command: ["systemctl", "is-enabled", "--quiet", "touchpad-recover"]
        onExited: exitCode => page.recovers = exitCode === 0
    }

    component GestureRow: RowLayout {
        id: gesture
        property string label
        property string note
        Layout.fillWidth: true
        Layout.leftMargin: 8
        Layout.rightMargin: 8
        spacing: 16
        StyledText {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: gesture.label
            color: Appearance.colors.colOnLayer1
        }
        StyledText {
            Layout.maximumWidth: 300
            horizontalAlignment: Text.AlignRight
            wrapMode: Text.WordWrap
            text: gesture.note
            color: Appearance.colors.colSubtext
        }
    }

    ContentSection {
        title: Translation.tr("Touchpad")
        icon: "trackpad_input"
        Repeater {
            model: page.touchpads
            DeviceRow {
                required property var modelData
                icon: "trackpad_input"
                active: true
                name: modelData.title
                status: Translation.tr("Connected")
            }
        }
        DeviceRow {
            visible: page.touchpads.length === 0
            icon: "trackpad_input"
            name: page.polled ? Translation.tr("No touchpad found") : Translation.tr("Searching for a touchpad…")
            status: !page.polled ? "" : page.recovers ? Translation.tr("On this computer, the touchpad sometimes disappears after startup or sleep. The touchpad-recover service tries to restore it. The shell saves the changes on this page. They apply when the touchpad appears.") : Translation.tr("The system does not see the touchpad now. The shell saves the changes on this page. They apply when the touchpad appears.")
        }
        SettingsSlider {
            // search: чутливість курсора тачпада sensitivity pointer speed
            enabled: page.names.length > 0
            icon: "speed"
            label: Translation.tr("Pointer speed")
            note: enabled ? Translation.tr("Different from the mouse") : Translation.tr("You can change this when there is a touchpad. Until then, the speed of the mouse applies.")
            from: -1
            to: 1
            stepSize: 0.05
            format: v => `${Math.round((v + 1) * 50)}%`
            value: page.speed
            onCommitted: newValue => {
                const entries = {};
                for (const name of page.names) entries[`device:${name}:sensitivity`] = newValue;
                HyprSettings.setMany(entries);
            }
        }
        SettingsOption {
            // search: вимкнути під час друку disable while typing долоня palm набір ignore typing
            icon: "keyboard"
            label: Translation.tr("Turn off while you type")
            note: Translation.tr("Your palm does not move the pointer while you type")
            value: typing.value
            onEdited: newValue => typing.set(newValue)
        }
    }

    ContentSection {
        title: Translation.tr("Scrolling")
        icon: "swipe_vertical"
        SettingsSlider {
            // search: скрол scroll speed factor
            icon: "unfold_more"
            label: Translation.tr("Scrolling speed")
            from: 0.1
            to: 3
            stepSize: 0.1
            format: v => `${Math.round(v * 100)}%`
            value: scrollFactor.value
            onCommitted: newValue => scrollFactor.set(newValue)
        }
        SettingsOption {
            // search: природний скрол напрямок інвертувати natural scroll reverse direction
            icon: "swap_vert"
            label: Translation.tr("Natural scrolling")
            note: Translation.tr("The content follows your fingers, as on a phone")
            value: naturalScroll.value
            onEdited: newValue => naturalScroll.set(newValue)
        }
        SettingsSlider {
            // search: touchpad scroll factor shell panels скрол у бічних панелях
            enabled: Config.options.interactions.scrolling.fasterTouchpadScroll
            icon: "side_navigation"
            label: Translation.tr("Speed in panels")
            note: enabled ? "" : Translation.tr("Turn on “%1” on the page “%2” first").arg(Translation.tr("Custom speed in panels")).arg(Translation.tr("Mouse"))
            from: 50
            to: 1000
            stepSize: 50
            format: v => `${Math.round(v)}`
            value: Config.options.interactions.scrolling.touchpadScrollFactor
            onCommitted: newValue => Config.options.interactions.scrolling.touchpadScrollFactor = newValue
        }
    }

    ContentSection {
        title: Translation.tr("Clicks")
        icon: "touch_app"
        SettingsOption {
            // search: клацання торканням тап tap to click
            icon: "touch_app"
            label: Translation.tr("Tap to click")
            note: Translation.tr("One finger is the left button, two are the right button, three are the middle button")
            value: tap.value
            onEdited: newValue => tap.set(newValue)
        }
        SettingsOption {
            // search: перетягування tap and drag
            shown: tap.value
            icon: "drag_pan"
            label: Translation.tr("Tap and drag")
            note: Translation.tr("Tap two times. On the second tap, move your finger.")
            value: tapDrag.value
            onEdited: newValue => tapDrag.set(newValue)
        }
        SettingsChoice {
            // search: drag lock фіксація перетягування відпустити палець
            shown: tap.value && tapDrag.value
            title: Translation.tr("When you lift your finger while you drag")
            options: [
                { displayName: Translation.tr("Stop"), value: 0 },
                { displayName: Translation.tr("Wait a short time"), value: 1 },
                { displayName: Translation.tr("Hold until the next tap"), value: 2 }
            ]
            currentValue: dragLock.value
            onSelected: newValue => dragLock.set(newValue)
        }
        SettingsChoice {
            // search: права кнопка правий клік right click clickfinger corner secondary click
            title: Translation.tr("Right click")
            note: Translation.tr("When you press the touchpad until it clicks")
            options: [
                { displayName: Translation.tr("Two fingers"), value: true },
                { displayName: Translation.tr("In the bottom right corner"), value: false }
            ]
            currentValue: clickfinger.value
            onSelected: newValue => clickfinger.set(newValue)
        }
        SettingsOption {
            // search: середня кнопка емуляція middle button emulation
            icon: "mouse"
            label: Translation.tr("Middle click with the left and right buttons")
            value: middleButton.value
            onEdited: newValue => middleButton.set(newValue)
        }
    }

    ContentSection { // Set in hypr/hyprland/general.lua
        title: Translation.tr("Gestures")
        icon: "gesture"
        GestureRow {
            // search: жест перемістити вікно three finger swipe
            label: Translation.tr("Swipe with three fingers")
            note: Translation.tr("Move the window")
        }
        GestureRow {
            // search: жест щипок повний екран pinch fullscreen
            label: Translation.tr("Pinch with three fingers")
            note: Translation.tr("Full-screen window")
        }
        GestureRow {
            // search: жест робочі столи four finger swipe workspace
            label: Translation.tr("Swipe left or right with four fingers")
            note: Translation.tr("Next or previous workspace")
        }
        GestureRow {
            // search: жест огляд four finger overview
            label: Translation.tr("Swipe up or down with four fingers")
            note: Translation.tr("Workspace overview")
        }
    }

    ContentSection {
        title: Translation.tr("Swipe between workspaces")
        icon: "swipe"
        SettingsOption {
            // search: напрямок свайпу інвертувати workspace swipe invert столи
            icon: "swap_horiz"
            label: Translation.tr("Workspaces follow your fingers")
            note: Translation.tr("When this is off, a swipe to the right opens the workspace on the right")
            value: swipeInvert.value
            onEdited: newValue => swipeInvert.set(newValue)
        }
        SettingsOption {
            // search: workspace swipe forever свайп далі столи several
            icon: "keyboard_double_arrow_right"
            label: Translation.tr("More than one workspace in one swipe")
            note: Translation.tr("A longer swipe goes farther")
            value: swipeForever.value
            onEdited: newValue => swipeForever.set(newValue)
        }
        SettingsOption {
            // search: workspace swipe create new новий робочий стіл
            icon: "add_to_queue"
            label: Translation.tr("Add a workspace after the last one")
            value: swipeNew.value
            onEdited: newValue => swipeNew.set(newValue)
        }
        SettingsSlider {
            // search: workspace swipe distance довжина свайпу чутливість столи стіл
            icon: "width"
            label: Translation.tr("Swipe length for one workspace")
            note: Translation.tr("At a lower value, a shorter swipe is sufficient")
            from: 200
            to: 1500
            stepSize: 50
            format: v => `${Math.round(v)}`
            value: swipeDistance.value
            onCommitted: newValue => swipeDistance.set(newValue)
        }
        SettingsSlider {
            // search: workspace swipe cancel ratio поріг скасування поріг перемикання threshold
            icon: "undo"
            label: Translation.tr("Minimum swipe")
            note: Translation.tr("The part of the swipe that is necessary to change the workspace")
            from: 0.05
            to: 0.9
            stepSize: 0.05
            format: v => `${Math.round(v * 100)}%`
            value: swipeCancel.value
            onCommitted: newValue => swipeCancel.set(newValue)
        }
    }

    SButton {
        Layout.alignment: Qt.AlignRight
        text: Translation.tr("Restore defaults")
        intent: "change"
        enabled: page.keys.some(key => HyprSettings.values[key] !== undefined)
        onTriggered: HyprSettings.reset(page.keys)
    }
}
