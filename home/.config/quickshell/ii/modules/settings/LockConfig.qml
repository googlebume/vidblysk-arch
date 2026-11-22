import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions

ContentPage {
    id: page
    forceWidth: true

    readonly property var lock: Config.options.lock
    property bool hyprlockReady: true
    property bool autologin: false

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

    ContentSection {
        icon: "palette"
        title: Translation.tr("Appearance")

        SettingsOption {
            // search: clock center
            icon: "schedule"
            label: Translation.tr("Large clock in the center")
            note: Translation.tr("When this is off, the page “%1” sets the look and the place of the clock").arg(Translation.tr("Widgets"))
            value: page.lock.centerClock
            onEdited: newValue => page.lock.centerClock = newValue
        }
        SettingsOption {
            // search: locked text
            icon: "info"
            label: Translation.tr("“Locked” label below the clock")
            value: page.lock.showLockedText
            onEdited: newValue => page.lock.showLockedText = newValue
        }
        SettingsOption {
            // search: blur wallpaper
            icon: "blur_on"
            label: Translation.tr("Blur the wallpaper")
            value: page.lock.blur.enable
            onEdited: newValue => page.lock.blur.enable = newValue
        }
        SettingsSlider {
            // search: blur radius
            shown: page.lock.blur.enable
            icon: "blur_circular"
            label: Translation.tr("Blur strength")
            from: 10
            to: 100
            stepSize: 5
            value: page.lock.blur.radius
            onCommitted: newValue => page.lock.blur.radius = newValue
        }
        SettingsSlider {
            // search: zoom масштаб
            shown: page.lock.blur.enable
            icon: "loupe"
            label: Translation.tr("Magnification of the wallpaper")
            from: 100
            to: 150
            value: page.lock.blur.extraZoom * 100
            onCommitted: newValue => page.lock.blur.extraZoom = newValue / 100
        }
    }
}
