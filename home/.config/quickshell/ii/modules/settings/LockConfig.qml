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
    readonly property string shellOnlyNote: lock.useHyprlock ? Translation.tr("Only works with the shell's lock screen") : ""
    property bool hyprlockReady: true

    Process {
        running: true
        command: ["bash", "-c", 'command -v hyprlock && [ -e /etc/pam.d/hyprlock ] && [ -e "$1" ]', "_", FileUtils.trimFileProtocol(`${Directories.config}/hypr/hyprlock.conf`)]
        onExited: exitCode => page.hyprlockReady = exitCode === 0
    }

    ContentSection {
        icon: "lock"
        title: Translation.tr("Locking")

        SettingsChoice {
            // search: hyprlock quickshell відбиток fingerprint
            enabled: page.hyprlockReady || page.lock.useHyprlock
            title: Translation.tr("Lock the screen with")
            note: !page.hyprlockReady ? Translation.tr("hyprlock isn't installed or set up")
                : page.lock.useHyprlock ? Translation.tr("A separate app, hyprlock. Its look is set in the file hyprlock.conf") : ""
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
            label: Translation.tr("When to lock automatically")
            note: Translation.tr("The idle time is set on the page “%1”").arg(Translation.tr("Power"))
            page: "power"
            target: Translation.tr("Lock the screen after")
        }
        SettingsOption {
            // search: старт автоматичний вхід startup login
            icon: "login"
            label: Translation.tr("Lock right after logging in")
            note: Translation.tr("Useful if the system logs in to your account by itself. You will need to enter your password to start working")
            value: page.lock.launchOnStartup
            onEdited: newValue => page.lock.launchOnStartup = newValue
        }
    }

    ContentSection {
        icon: "security"
        title: Translation.tr("Security")

        SettingsOption {
            // search: вимкнення перезавантаження power off restart shutdown
            enabled: !page.lock.useHyprlock
            icon: "settings_power"
            label: Translation.tr("Password to shut down and restart")
            note: page.shellOnlyNote || Translation.tr("Protects against accidental clicks. The power button can still turn the computer off")
            value: page.lock.security.requirePasswordToPower
            onEdited: newValue => page.lock.security.requirePasswordToPower = newValue
        }
        SettingsOption {
            // search: keyring gnome паролі ключі
            enabled: !page.lock.useHyprlock
            icon: "key_vertical"
            label: Translation.tr("Also unlock the keyring")
            note: page.shellOnlyNote || Translation.tr("Browsers and other apps keep passwords there. When off, they will ask for your password separately")
            value: page.lock.security.unlockKeyring
            onEdited: newValue => page.lock.security.unlockKeyring = newValue
        }
        SettingsLink {
            // search: змінити password change passwd
            icon: "password"
            label: Translation.tr("Change password…")
            note: Translation.tr("A terminal opens: enter your current password, then the new one twice. Nothing shows as you type. The keyring keeps the old password, which is changed separately")
            onClicked: Session.changePassword()
        }
    }

    ContentSection {
        icon: "palette"
        title: Translation.tr("Look")

        SettingsOption {
            // search: clock center
            enabled: !page.lock.useHyprlock
            icon: "schedule"
            label: Translation.tr("Large clock in the center")
            note: page.shellOnlyNote || Translation.tr("When off, the clock stays where it is on the desktop")
            value: page.lock.centerClock
            onEdited: newValue => page.lock.centerClock = newValue
        }
        SettingsOption {
            // search: locked text
            enabled: !page.lock.useHyprlock
            icon: "info"
            label: Translation.tr("“Locked” label below the clock")
            note: page.shellOnlyNote
            value: page.lock.showLockedText
            onEdited: newValue => page.lock.showLockedText = newValue
        }
        SettingsOption {
            // search: blur wallpaper
            enabled: !page.lock.useHyprlock
            icon: "blur_on"
            label: Translation.tr("Blur the wallpaper")
            note: page.shellOnlyNote
            value: page.lock.blur.enable
            onEdited: newValue => page.lock.blur.enable = newValue
        }
        SettingsSlider {
            // search: blur radius
            enabled: !page.lock.useHyprlock && page.lock.blur.enable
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
            enabled: !page.lock.useHyprlock && page.lock.blur.enable
            icon: "loupe"
            label: Translation.tr("Wallpaper zoom")
            from: 100
            to: 150
            value: page.lock.blur.extraZoom * 100
            onCommitted: newValue => page.lock.blur.extraZoom = newValue / 100
        }
    }
}
