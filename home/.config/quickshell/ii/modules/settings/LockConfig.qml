import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import qs.kit

ContentPage {
    id: page
    forceWidth: true

    readonly property var lock: Config.options.lock
    readonly property var clock: lock.clock
    readonly property var background: lock.background
    readonly property string fileName: background.picture.replace(/.*\//, "")
    readonly property string placeNow: LockLook.kind === "color" && clock.place !== "free" ? "center" : clock.place
    property bool hyprlockReady: true
    property bool autologin: false
    function edit(): void { Quickshell.execDetached(["qs", "-p", Quickshell.shellPath("shell.qml"), "ipc", "call", "desktopEdit", "lock"]); }

    Process {
        running: true
        command: ["bash", "-c", 'command -v hyprlock && [ -e /etc/pam.d/hyprlock ] && [ -e "$1" ]', "_", FileUtils.trimFileProtocol(`${Directories.config}/hypr/hyprlock.conf`)]
        onExited: exitCode => page.hyprlockReady = exitCode === 0
    }

    Process {
        running: true
        command: ["bash", "-c", '[[ $(loginctl show-session "${XDG_SESSION_ID:-auto}" -p Service --value) == *autologin* ]]']
        onExited: exitCode => page.autologin = exitCode === 0
    }

    Process {
        id: chooser
        function ask(): void {
            if (running) return;
            command = ["env", "QT_QPA_PLATFORMTHEME=kde", "kdialog", "--getopenfilename", page.background.picture || FileUtils.trimFileProtocol(Directories.pictures), "image/png image/jpeg image/webp image/avif image/bmp"];
            running = true;
        }
        stdout: StdioCollector { id: answer }
        onExited: code => {
            const path = answer.text.trim();
            if (code === 0 && path !== "") page.background.picture = path;
        }
    }

    ContentSection {
        icon: "lock_clock"
        title: Translation.tr("Preview")

        Item {
            Layout.fillWidth: true
            implicitHeight: preview.implicitHeight
            LockPreview {
                id: preview
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.min(420, parent.width - 16)
                height: implicitHeight
            }
        }
        SButton {
            // search: редагувати змінити розставити віджети edit arrange widgets
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 4
            Layout.bottomMargin: 4
            text: Translation.tr("Edit the lock screen")
            icon: "edit"
            buttonStyle: "borderedProminent"
            onTriggered: page.edit()
        }
    }

    ContentSection {
        icon: "schedule"
        title: Translation.tr("Clock")

        SettingsChoice {
            // search: годинник великий вигляд стиль показати сховати clock look style large
            title: Translation.tr("Look of the clock")
            currentValue: page.clock.look
            onSelected: newValue => page.clock.look = newValue
            options: [
                { displayName: Translation.tr("Large"), icon: "schedule", value: "large" },
                { displayName: Translation.tr("Digits"), icon: "timer_10", value: "digital" },
                { displayName: Translation.tr("Hands"), icon: "cookie", value: "hands" },
                { displayName: Translation.tr("No clock"), icon: "hide_source", value: "none" }
            ]
        }
        SettingsChoice {
            // search: місце позиція перетягнути position placement drag
            shown: page.clock.look === "digital" || page.clock.look === "hands"
            title: Translation.tr("Clock position")
            note: page.placeNow === "free" ? Translation.tr("Drag the clock in the preview") : page.placeNow === "center" ? "" : Translation.tr("The place is picked automatically from the image")
            currentValue: page.placeNow
            onSelected: newValue => page.clock.place = newValue
            options: [
                { displayName: Translation.tr("Center"), value: "center" },
                { displayName: Translation.tr("Custom"), value: "free" }
            ].concat(LockLook.kind === "color" ? [] : [ // A color has no such areas
                { displayName: Translation.tr("Calm area"), value: "leastBusy" },
                { displayName: Translation.tr("Busy area"), value: "mostBusy" }
            ])
        }
        SettingsOption {
            // search: date
            shown: page.clock.look === "large"
            icon: "date_range"
            label: Translation.tr("Show the date")
            value: page.clock.large.showDate
            onEdited: newValue => page.clock.large.showDate = newValue
        }
        SettingsOption {
            // search: заблоковано locked text
            shown: page.clock.look !== "none"
            icon: "info"
            label: Translation.tr("“Locked” label below the clock")
            value: page.lock.showLockedText
            onEdited: newValue => page.lock.showLockedText = newValue
        }
    }
    ClockDigits {
        visible: page.clock.look === "digital"
        options: page.clock.digital
    }
    ClockHands {
        visible: page.clock.look === "hands"
        options: page.clock.hands
    }
    ClockQuote {
        shown: page.clock.look === "digital" || page.clock.look === "hands"
        options: page.clock.quote
    }

    ContentSection {
        icon: "widgets"
        title: Translation.tr("Widgets of the lock screen")

        SettingsLink {
            // search: додати віджет галерея розставити add widget gallery edit
            icon: "dashboard_customize"
            label: Translation.tr("Add and arrange widgets")
            note: placed.placed.length ? Translation.tr("Opens the lock screen for editing. The computer stays unlocked.") : Translation.tr("There are no widgets on the lock screen yet.")
            onClicked: page.edit()
        }
    }
    WidgetsLook {
        shown: placed.placed.length > 0
        board: LockWidgets
    }
    WidgetsPlaced { id: placed; board: LockWidgets }
    Loader {
        Layout.fillWidth: true
        active: placed.chosen !== ""
        visible: active
        sourceComponent: WidgetSection { board: LockWidgets; itemId: placed.chosen }
    }

    ContentSection {
        icon: "wallpaper"
        title: Translation.tr("Background")

        SettingsChoice {
            // search: тло шпалери картинка колір wallpaper image color
            title: Translation.tr("Behind the lock screen")
            currentValue: page.background.source
            onSelected: newValue => page.background.source = newValue
            options: [
                { displayName: Translation.tr("Wallpaper"), icon: "wallpaper", value: "wallpaper" },
                { displayName: Translation.tr("Another image"), icon: "image", value: "picture" },
                { displayName: Translation.tr("Color"), icon: "palette", value: "color" }
            ]
        }
        SettingsLink {
            // search: файл зображення file choose picture
            visible: page.background.source === "picture"
            icon: LockLook.missing ? "broken_image" : "image"
            label: Translation.tr("Select an image…")
            note: LockLook.missing ? Translation.tr("Cannot open the image “%1”. The lock screen shows the wallpaper.").arg(page.fileName) : page.fileName || Translation.tr("No image is selected. The lock screen shows the wallpaper.")
            onClicked: chooser.ask()
        }
        ContentSubsection {
            // search: власний колір палітра піпетка color picker
            shown: page.background.source === "color"
            title: Translation.tr("Background color")
            SColorPicker {
                id: color
                Layout.leftMargin: 8
                supportsOpacity: false
                well.label: Translation.tr("Background color")
                onEdited: value => page.background.color = value.toString()
            }
            Binding { // The picker writes its own value too
                target: color
                property: "selection"
                value: page.background.color
            }
        }
        SettingsOption {
            // search: blur wallpaper
            shown: page.background.source !== "color"
            icon: "blur_on"
            label: Translation.tr("Blur the background")
            value: page.lock.blur.enable
            onEdited: newValue => page.lock.blur.enable = newValue
        }
        SettingsSlider {
            // search: blur radius
            shown: page.background.source !== "color" && page.lock.blur.enable
            icon: "blur_circular"
            label: Translation.tr("Blur strength")
            from: 10
            to: 100
            stepSize: 5
            value: page.lock.blur.radius
            onEdited: newValue => page.lock.blur.radius = newValue
        }
        SettingsSlider {
            // search: zoom масштаб
            shown: page.background.source !== "color" && page.lock.blur.enable
            icon: "loupe"
            label: Translation.tr("Magnification of the background")
            from: 100
            to: 150
            value: page.lock.blur.extraZoom * 100
            onEdited: newValue => page.lock.blur.extraZoom = newValue / 100
        }
        SettingsSlider {
            // search: затемнити темніше яскравість dim darken brightness
            shown: page.background.source !== "color"
            icon: "contrast"
            label: Theme.dark ? Translation.tr("Dimming") : Translation.tr("Lightening")
            from: 0
            to: 80
            usual: 50
            value: page.background.dim
            onEdited: newValue => page.background.dim = Math.round(newValue)
        }
    }

    ContentSection {
        icon: "password"
        title: Translation.tr("Password bar")

        SettingsOption {
            // search: ім'я користувач user account
            icon: "account_circle"
            label: Translation.tr("User name")
            value: page.lock.bar.user
            onEdited: newValue => page.lock.bar.user = newValue
        }
        SettingsOption {
            // search: розкладка мова language
            icon: "keyboard_alt"
            label: Translation.tr("Keyboard layout")
            value: page.lock.bar.layout
            onEdited: newValue => page.lock.bar.layout = newValue
        }
        SettingsOption {
            // search: заряд акумулятор charge
            shown: Battery.available
            icon: "battery_android_full"
            label: Translation.tr("Battery")
            value: page.lock.bar.battery
            onEdited: newValue => page.lock.bar.battery = newValue
        }
        SettingsOption {
            // search: приспати вимкнути перезапустити живлення power
            icon: "power_settings_new"
            label: Translation.tr("Buttons for sleep, shutdown and restart")
            value: page.lock.bar.power
            onEdited: newValue => page.lock.bar.power = newValue
        }
        SettingsOption {
            // search: редагувати змінити кнопка edit button
            icon: "edit"
            label: Translation.tr("Edit button")
            note: Translation.tr("Opens the lock screen for editing after you enter the password")
            value: page.lock.bar.edit
            onEdited: newValue => page.lock.bar.edit = newValue
        }
    }

    ContentSection {
        icon: "lock"
        title: Translation.tr("Locking")

        SettingsChoice {
            // search: hyprlock quickshell відбиток fingerprint
            enabled: page.hyprlockReady || page.lock.useHyprlock
            title: Translation.tr("App that locks the screen")
            note: !page.hyprlockReady ? Translation.tr("hyprlock is not installed or not set up")
                : page.lock.useHyprlock ? Translation.tr("hyprlock is a separate app. It looks the same as the shell. It works even when the shell does not.") : ""
            currentValue: page.lock.useHyprlock
            onSelected: newValue => page.lock.useHyprlock = newValue
            options: [
                { displayName: Translation.tr("Shell"), value: false },
                { displayName: "hyprlock", value: true }
            ]
        }
        SettingsLink {
            // search: автоматично бездіяльність idle timeout
            icon: "timer"
            label: Translation.tr("When to lock the screen automatically")
            note: Translation.tr("Set the idle time on the page “%1”").arg(Translation.tr("Power"))
            page: "power"
            target: Translation.tr("Lock the screen after")
        }
        SettingsOption {
            // search: старт автоматичний вхід startup login одразу
            enabled: !page.autologin
            icon: "login"
            service: true
            label: Translation.tr("Lock the screen after login")
            note: page.autologin ? Translation.tr("This is always on. The system logs in to your account automatically, so hyprlock asks for the password.")
                : Translation.tr("hyprlock asks for your password again. It always does this when the system logs in to your account automatically.")
            value: page.lock.launchOnStartup || page.autologin
            onEdited: newValue => page.lock.launchOnStartup = newValue
        }
    }

    ContentSection {
        icon: "security"
        title: Translation.tr("Security")

        SettingsOption {
            // search: вимкнення перезавантаження power off restart shutdown
            icon: "settings_power"
            service: true
            label: Translation.tr("Ask for the password before shutdown and restart")
            note: Translation.tr("Prevents accidental clicks. The power button can still turn off the computer.")
            value: page.lock.security.requirePasswordToPower
            onEdited: newValue => page.lock.security.requirePasswordToPower = newValue
        }
        SettingsOption {
            // search: keyring gnome паролі ключі
            icon: "key_vertical"
            service: true
            label: Translation.tr("Unlock the keyring also")
            note: Translation.tr("Browsers and other apps keep passwords in the keyring. When this is off, they ask for your password separately.")
            value: page.lock.security.unlockKeyring
            onEdited: newValue => page.lock.security.unlockKeyring = newValue
        }
        SettingsLink {
            // search: змінити password change passwd
            icon: "password"
            label: Translation.tr("Change password…")
            note: Translation.tr("A terminal opens. Enter your password, then enter the new password two times. The terminal does not show the letters. The keyring keeps the old password. Change that password separately.")
            onClicked: Session.changePassword()
        }
    }
}
