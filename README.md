<div align="center">

# Vidblysk

Vidblysk (відблиск) is Ukrainian for *glint*.<br>
It is a desktop shell with liquid glass for Arch Linux and Hyprland.<br>
One command installs the full system on a new computer.

**English** · [Українська](README.uk.md)

<img src="assets/readme/desktop.webp" alt="Desktop with the menu bar, a clock, widgets and the Dock" width="100%">

[Install](#install) · [Liquid glass](#liquid-glass) · [Problems](#problems-and-solutions) · [License](#origin-and-license)

</div>

## Features

- **Desktop widgets.** Clock, music, calendar, levels, quick actions, weather, tasks, notes and more, on one grid.
- **Liquid glass.** Panels, buttons and menus bend the light at their edges.
- **Panels that flow.** A panel comes out of its button like a drop and goes back into it.
- **One design system.** More than 250 QML components with the same springs, corners and glass. One page of the settings changes all of them.
- **Quick look.** A preview of a file, and a thumbnail after each screenshot.
- **The same style in KDE and GTK apps,** in the light and in the dark theme.
- An interface in English and in Ukrainian.

[Quickshell](https://quickshell.org) draws the menu bar, the Dock, the control center, the search and the lock screen.

### Put widgets where you want them

Drag a widget from the gallery to the desktop. Pull its corner to change the size:

<img src="assets/readme/widgets.webp" alt="Animation: the gallery of widgets opens, a clock goes from the gallery to the desktop" width="100%">

### Touch the glass

When you hold a slider, its knob becomes a lens. The lens bends the track below it:

<img src="assets/readme/controls.webp" alt="Animation: the knob of a slider becomes a glass lens while it moves" width="100%">

The icons of the Dock grow below the pointer:

<img src="assets/readme/dock.webp" alt="Animation: the Dock icons grow and move apart below the pointer" width="100%">

### See the rest

<table>
  <tr>
    <th width="50%">Control center (Super+N)</th>
    <th width="50%">Search (Super)</th>
  </tr>
  <tr>
    <td width="50%"><img width="100%" src="assets/readme/control-center.webp" alt="Animation: the control center flows out of the menu bar"></td>
    <td width="50%"><img width="100%" src="assets/readme/search.webp" alt="Animation: the search finds an app after four letters"></td>
  </tr>
  <tr>
    <th width="50%">All apps</th>
    <th width="50%">Settings: controls</th>
  </tr>
  <tr>
    <td width="50%"><img width="100%" src="assets/readme/launchpad.webp" alt="The grid of all apps on blurred glass"></td>
    <td width="50%"><img width="100%" src="assets/readme/settings-controls.webp" alt="Controls page with a live sample of buttons, a switch and a slider"></td>
  </tr>
</table>

## Install

You need a new Arch Linux system, a standard user with `sudo` permission and an internet connection.

**Caution:** the installer replaces files in your home folder and in `/etc`. It keeps copies in `~/.dotfiles-backup/<date>` and `/var/backups/dotfiles/<date>`.

**Caution:** after the installation, SDDM signs in without a password, and `hyprlock` immediately locks the session. To prevent the automatic sign-in, remove the `[Autologin]` section from `system/common/etc/sddm.conf.d/the_hyde_project.conf` before you install.

1. Download the repository:

   ```bash
   sudo pacman -S --needed git
   git clone https://github.com/googlebume/vidblysk-arch.git ~/Projects/vidblysk-arch
   cd ~/Projects/vidblysk-arch
   ```

   The installer sets up two file managers: HyprFM as the default and Dolphin as a spare. This repository does not include the HyprFM package. If you have it, put it next to the repository folder with the name `hyprfm.pkg.tar.zst`, here `~/Projects/hyprfm.pkg.tar.zst`. Without it, Dolphin is the default. You can change the choice in Settings: Super+I → Apps → Folders.

2. Look at the files in the home folder that will change. This command changes nothing:

   ```bash
   ./install.sh --files --dry-run
   ```

3. Start the installer:

   ```bash
   ./install.sh
   ```

4. Read the list of errors. If there are errors, correct them and do step 3 again.
5. Restart the computer.
6. If you did step 3 in a text console, sign in to the graphical session and run `./install.sh --files`. GTK saves themes and fonts only in a graphical session.

To install only one part, add an option:

| Option | What it installs |
|---|---|
| `--packages` | packages: pacman, AUR, Flatpak, VS Code extensions |
| `--files` | settings in the home folder |
| `--system` | `/etc`, services, groups and the time zone |

## Shortcuts

| Keys | Action |
|---|---|
| Super | Open the app search |
| Super+I | Open the settings |
| Super+N | Open the control center |
| Super+A | Open the left sidebar |
| Super+Tab | Show the workspaces |
| Super+V | Show the clipboard history |
| Super+Shift+S | Take a picture of a part of the screen |
| Super+/ | Show all shortcuts |

## Liquid glass

The glass blurs the content behind it. Its edges bend that content. To change the glass, press Super+I and open the “Transparency” page.

- When the knob stops, its play of light fades.
- Liquid glass uses more of the graphics processor than blur. If you set “Liquid glass” to off, only the blur stays.
- The “Increase contrast” setting stops the liquid glass.
- Open KDE and GTK apps change at once when you change the theme or a setting of the glass. Only the transparency of menus in GTK 4 apps changes after you start the app again.
- Apps that draw their own menus do not get the glass. Examples are Chrome, VS Code and Telegram.

## GitHub accounts

The GitHub tile in the control center changes the `gh` sign-in, the Git name and email, and the SSH key. To see the list of accounts, right-click the tile. To add an account, open the “GitHub” page of the settings.

## Update the repository

1. Run `./sync.sh`. The script copies the changes from the system into the repository. It stops if it finds text that looks like a password or a token.
2. Examine the changes with `git diff`.
3. Save the changes and send them:

   ```bash
   git add -A && git commit -m "Update settings" && git push
   ```

## Where things are

| What | File |
|---|---|
| Shell and its translations | `home/.config/quickshell/ii/`, `translations/` in it |
| Design system: the source, a gallery and tests | `swiftui-preview/` (run `run.sh` to see it) |
| Shell settings | `home/.config/illogical-impulse/config.json` |
| Your Hyprland settings: shortcuts, glass, autostart | `home/.config/hypr/custom/` |
| Values from the settings window | `home/.config/hypr/custom/settings.lua` (overrides `general.lua`) |
| Monitors | `home/.config/hypr/monitors.lua` |
| Style of Qt apps | `home/.config/quickshell/ii/qtstyle/` (run `build.sh` after changes) |
| Look of KDE and GTK apps | `home/.config/quickshell/ii/scripts/colors/apple_apps.py` |
| System files | `system/` |
| Packages | `packages/` |
| List of files for `sync.sh` | `lib/files.sh` |

The installer replaces `@HOME@` and `@USER@` in the files with your own values.

## What is not in the repository

- Passwords, tokens, SSH keys and GPG keys. Sign in to your apps again.
- The Git name and email. Set them with `git config --global`.
- Wi‑Fi and VPN networks.
- Disk partitions, the boot loader and the swap file. The original system has a 16 GB `/swapfile`. It also has the kernel parameter `zswap.enabled=0`, because zram compresses the memory.

## Problems and solutions

| Problem | Solution |
|---|---|
| The edges of the glass do not bend the background | Run `~/.config/hypr/custom/glass/apply.sh` and read the message. After an update of Hyprland, sign out and sign in again. |
| The shell does not respond | Press Ctrl+Super+R. |
| The computer is slow or becomes hot | Set “Liquid glass” to off, or decrease “Blur strength”. |
| The menus of GTK 4 apps have the old transparency | Start these apps again. |

### Lenovo 82XF touchpad

On this model, the touchpad sometimes stops after power-on or sleep. The `touchpad-recover` service connects it again. `install.sh` installs the service only on this model.

- To read the log, run `journalctl -u touchpad-recover`.
- If the service does not help, run `sudo system/touchpad-recover/install.sh --initramfs`. This command builds the boot image again.
- To remove the service, run `sudo system/touchpad-recover/install.sh --undo`.

## Contributing

To report a problem or to send a change, read [CONTRIBUTING.md](CONTRIBUTING.md).

The changes of each version are in [CHANGELOG.md](CHANGELOG.md).

## Origin and license

The shell is a modified version of [end-4/dots-hyprland](https://github.com/end-4/dots-hyprland) (illogical-impulse).

- © 2026 googlebume: changes and additions
- © end-4 and the dots-hyprland contributors: original code

The project has the [GPL-3.0](LICENSE) license, like the original. There is no warranty. Parts by other authors have their own licenses: see [NOTICE.md](NOTICE.md) and the [licenses](licenses) folder.
