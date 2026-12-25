# Vidblysk

**English** · [Українська](README.uk.md)

A desktop that answers the hand. Vidblysk is a shell with liquid glass for Arch Linux and Hyprland. The name means *glint* in Ukrainian.

![Desktop with the menu bar, a clock, widgets and the Dock](assets/readme/desktop.webp)

**12 kinds of widgets · 33 pages of settings · less than 150 MB of its own data in memory · one command to install · GPL-3.0**

[Install](#install) · [Motion](#motion-with-a-purpose) · [Desktop](#a-desktop-you-arrange) · [Settings](#settings-in-one-window) · [Performance](#light-on-the-computer) · [Accessibility](#made-for-each-person) · [Problems](#problems-and-solutions) · [For developers](#for-developers)

## Motion with a purpose

Motion shows where a thing comes from, what it belongs to, and that the press arrived.

| ![A glass button swells and follows the pointer](assets/readme/motion-press.webp) | ![A glass lens moves between segments and along a slider](assets/readme/motion-segment.webp) | ![A menu flows out of its button](assets/readme/motion-menu.webp) |
|:---:|:---:|:---:|
| **Response.** A button follows the press at once | **Direct control.** The lens stays with the hand | **Origin.** A menu flows out of its button |
| ![Two pieces of glass join and separate like drops](assets/readme/motion-drops.webp) | ![Five actions come out of one button](assets/readme/motion-quick.webp) | ![A window flows into its icon in the Dock and comes back](assets/readme/motion-genie.webp) |
| **Matter.** Glass joins and separates like drops | **Relation.** Actions leave their button as drops | **Place.** A window goes to its icon and returns |

These clips show the design system of the shell. The Dock on the desktop uses the same springs:

![The Dock icons grow and move apart below the pointer](assets/readme/dock.webp)

## A desktop you arrange

Drag a widget from the gallery to the desktop. Pull its corner to change the size. The lock screen accepts widgets too.

![The gallery of widgets opens, and a clock goes from the gallery to the desktop](assets/readme/widgets.webp)

Clock, quick actions, levels, calendar, weather, system load, battery, music, pomodoro, tasks, notes and photos share one grid.

| ![The control center flows out of the menu bar](assets/readme/control-center.webp) | ![The search finds an app after four letters](assets/readme/search.webp) |
|:---:|:---:|
| **Control center.** Super+N | **Search.** Super: apps, calculator, emoji, clipboard and the web |
| ![The grid of all apps on blurred glass](assets/readme/launchpad.webp) | ![Page of the settings with a live sample of buttons, a switch and a slider](assets/readme/settings-controls.webp) |
| **All apps.** One grid on glass | **Settings.** A sample shows each change at once |

## Settings in one window

Press Super+I. You do not have to edit files.

| To do this | Open the page |
|---|---|
| Connect to Wi‑Fi, Bluetooth or a VPN | Wi‑Fi, Bluetooth, VPN |
| Change the glass, its blur and its transparency | Transparency |
| Change the corners, the text size, the springs and the press | Controls |
| Select one of five looks of the Dock | Dock |
| Arrange the clock and the widgets of the lock screen, with a preview | Lock screen |
| See where an app came from, update it or delete it | Installed apps |
| See what takes the disk, and clean it | Storage |
| Update the system and see the progress | About |
| Change the GitHub account | GitHub |

![The knob of a slider becomes a glass lens while it moves](assets/readme/controls.webp)

The accent color, the light and dark themes and the glass also reach KDE and GTK apps. Apps that draw their own menus, such as Chrome, VS Code and Telegram, do not get the glass.

## Light on the computer

The shell keeps less than 150 MB of its own data in memory. While nothing moves, it puts almost no load on the processor and the graphics card.

| Shell at rest | Measured |
|---|---|
| Its own data in memory | 142–146 MB |
| Processor | 0.3–1% of one core |
| Graphics card | Less than 0.1% of the time |

<details>
<summary><b>How this was measured</b></summary>

On 25 December 2026, after 5.5 hours of work: Intel Core i5-13420H with its built-in graphics, one 1920×1200 screen. The numbers are for the `quickshell` process, during periods of 20 seconds. Hyprland and other programs are not included.

- Memory is `Private_Dirty` from `/proc/<pid>/smaps_rollup`. With its part of the shared libraries, the shell had 170 MB in memory. 116 MB more of rarely used data was in swap, which zram compresses.
- The processor time is from `/proc/<pid>/stat`, the graphics time is from `drm-engine-render` in `/proc/<pid>/fdinfo`.

</details>

Hyprland draws the blur and the liquid glass behind panels, and this needs the graphics card while the picture changes. To decrease the load:

- Set “Liquid glass” to off on the “Transparency” page. Only the blur stays.
- Select a lower “Blur quality” on the same page.
- On the “Design” page, set “Keep the right sidebar in memory” to off. The sidebar then opens more slowly.

## Made for each person

| When a person selects | The interface |
|---|---|
| Dark theme | Takes the dark colors, also in KDE and GTK apps |
| Reduce motion | Fades items in and out without movement |
| Increase contrast | Makes borders clearer and panels almost opaque, without liquid glass |
| No transparency | Makes panels opaque |
| Text size | Changes the text of the shell from 85% to 130% |

The interface is in English and in Ukrainian. Translations to 11 more languages come from the original project and are not complete.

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

   The installer sets up two file managers: HyprFM as the default and Dolphin as a spare. This repository does not include the HyprFM package. If you have it, put it next to the repository folder with the name `hyprfm.pkg.tar.zst`, here `~/Projects/hyprfm.pkg.tar.zst`. Without it, Dolphin is the default. You can change the choice in Settings: Super+I → Default apps → Folders.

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
| Super+Shift+X | Copy the text from a part of the screen |
| Super+Shift+T | Translate the text on the screen |
| Super+Shift+R | Record a part of the screen |
| Super+/ | Show all shortcuts |

## GitHub accounts

The GitHub tile in the control center changes the `gh` sign-in, the Git name and email, and the SSH key. To see the list of accounts, right-click the tile. To add an account, open the “GitHub” page of the settings.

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

## For developers

Hyprland arranges the windows. [Quickshell](https://quickshell.org) draws everything around them: the menu bar, the Dock, the panels, the search, the settings and the lock screen. All of them use one kit of more than 250 QML components.

```mermaid
flowchart LR
  S["Settings window"] --> J["config.json"]
  J --> T["Theme: color, corners, springs, glass"]
  T --> K["Kit: more than 250 components"]
  K --> Q["Menu bar, Dock, panels, widgets, lock screen"]
  J --> H["Hyprland: windows, blur, refraction"]
  J --> A["KDE and GTK apps"]
```

To see the kit, run `swiftui-preview/run.sh`. It needs `qt6-declarative`, opens a window with all components, and installs nothing.

### Where things are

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

<details>
<summary><b>Update the repository</b></summary>

1. Run `./sync.sh`. The script copies the changes from the system into the repository. It stops if it finds text that looks like a password or a token.
2. Examine the changes with `git diff`.
3. Save the changes and send them:

   ```bash
   git add -A && git commit -m "Update settings" && git push
   ```

</details>

<details>
<summary><b>What is not in the repository</b></summary>

- Passwords, tokens, SSH keys and GPG keys. Sign in to your apps again.
- The Git name and email. Set them with `git config --global`.
- Wi‑Fi and VPN networks.
- Disk partitions, the boot loader and the swap file. The original system has a 16 GB `/swapfile`. It also has the kernel parameter `zswap.enabled=0`, because zram compresses the memory.

</details>

## Contributing

To report a problem or to send a change, read [CONTRIBUTING.md](CONTRIBUTING.md).

The changes of each version are in [CHANGELOG.md](CHANGELOG.md).

## Origin and license

The shell is a modified version of [end-4/dots-hyprland](https://github.com/end-4/dots-hyprland) (illogical-impulse).

- © 2026 googlebume: changes and additions
- © end-4 and the dots-hyprland contributors: original code

The project has the [GPL-3.0](LICENSE) license, like the original. There is no warranty. Parts by other authors have their own licenses: see [NOTICE.md](NOTICE.md) and the [licenses](licenses) folder.
