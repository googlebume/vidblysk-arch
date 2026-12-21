<div align="center">

# Vidblysk

Vidblysk (відблиск) is Ukrainian for *glint*.<br>
It is a desktop shell with liquid glass for Arch Linux and Hyprland.<br>
One command installs the full system on a new computer.

[Українська](README.md) · **English**

<img src="assets/readme/home-en.webp" alt="Desktop with the menu bar, a clock and the Dock" width="100%">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/readme/numbers-en-dark.svg">
  <img src="assets/readme/numbers-en-light.svg" alt="The shell in numbers" width="100%">
</picture>

[Install](#install) · [Liquid glass](#liquid-glass) · [Settings](#settings-window) · [Problems](#problems-and-solutions) · [License](#origin-and-license)

</div>

## What you get

- A menu bar, a Dock, a control center, app search and a lock screen in the macOS style. [Quickshell](https://quickshell.org) draws them.
- Liquid glass that bends the light at the edges of panels, buttons and menus.
- One settings window for the shell and for the devices.
- The same style in KDE and GTK apps.
- An interface in English and in Ukrainian.

| App search (Super) | Control center (Super+N) |
|---|---|
| <img src="assets/readme/search.webp" alt="App search"> | <img src="assets/readme/control-center.webp" alt="Control center with toggles and a calendar"> |
| **All apps** | **Left sidebar (Super+A)** |
| <img src="assets/readme/launchpad-en.webp" alt="Grid of all apps on a blurred background"> | <img src="assets/readme/left-panel-en.webp" alt="Left sidebar with the language model chat"> |
| **Shortcuts (Super+/)** | **Session menu (Ctrl+Alt+Delete)** |
| <img src="assets/readme/shortcuts-en.webp" alt="Window with all shortcuts"> | <img src="assets/readme/session-en.webp" alt="Buttons for lock, sleep, log out, restart and shut down"> |

The system monitor shows the load of the processor, memory, network and disk:

<img src="assets/readme/system-monitor-en.webp" alt="System monitor with graphs and the load of each core" width="100%">

## Liquid glass

| On-screen keyboard (Super+K) | App menu |
|---|---|
| <img src="assets/readme/keyboard.webp" alt="Glass keys of the on-screen keyboard"> | <img src="assets/readme/menu.webp" alt="Glass context menu in Dolphin"> |

The glass blurs the content behind it. Its edges bend that content and split its colors. If a window is behind the glass, you see that window, not the wallpaper.

To change the glass, press Super+I and open the “Transparency” page.

| Setting | Result |
|---|---|
| Liquid glass (on by default) | On: the edges bend the background. Off: all glass has only blur. |
| Blur strength | Sets the blur and how much the edges bend the background. |
| Liquid glass in the terminal (off by default) | Adds the glass edges to the terminal. |

Limits:

- Apps that draw their own menus do not get the glass. Examples are Chrome, VS Code, Discord, Slack, Telegram and Spotify.
- Liquid glass uses more of the graphics processor than blur. If the computer is slow, set “Liquid glass” to off.
- The “Increase contrast” setting stops the liquid glass.
- After you change “Liquid glass”, start the open KDE and GTK apps again. Then their menus change too.

## Install

You need:

- a new Arch Linux system
- a standard user with `sudo` permission
- an internet connection.

**Caution:** the installer replaces settings files in your home folder and in `/etc`. It keeps a copy of each file that it replaces.

1. Install Git:

   ```bash
   sudo pacman -S --needed git
   ```

2. Download the repository:

   ```bash
   git clone https://github.com/googlebume/vidblysk-arch.git ~/Projects/vidblysk-arch
   cd ~/Projects/vidblysk-arch
   ```

3. Look at the files that will change. This command does not change them:

   ```bash
   ./install.sh --files --dry-run
   ```

4. Start the installer:

   ```bash
   ./install.sh
   ```

5. Read the list of errors at the end. If there are errors, correct them and do step 4 again. The installer skips the completed work.
6. Restart the computer.
7. If you did step 4 in a text console, sign in and run `./install.sh --files`. GTK saves themes and fonts only in a graphical session.

| Command | What it installs |
|---|---|
| `./install.sh` | all parts |
| `./install.sh --packages` | only the packages: pacman, AUR, Flatpak, VS Code extensions |
| `./install.sh --files` | only the settings in the home folder |
| `./install.sh --system` | only `/etc`, services, groups and the time zone |

The copies of the replaced files are in `~/.dotfiles-backup/<date>` and `/var/backups/dotfiles/<date>`.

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

## Settings window

Press Super+I to open the settings. The pages are in groups: network, devices, appearance, desktop, apps and system.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/readme/settings-en-dark.svg">
  <img src="assets/readme/settings-en-light.svg" alt="The settings window writes to config.json, custom/settings.lua and the system services" width="100%">
</picture>

| Design, light theme | Transparency, dark theme |
|---|---|
| <img src="assets/readme/page-design-en.webp" alt="Design page in the light theme"> | <img src="assets/readme/page-transparency-en.webp" alt="Transparency page with a level for each panel"> |
| **Sound** | **Animations** |
| <img src="assets/readme/page-sound-en.webp" alt="Sound page with volume and hearing protection"> | <img src="assets/readme/page-animations-en.webp" alt="Animations page with the speed of panels and windows"> |

- To find a setting, start to type. The search accepts English and Ukrainian text, also with the wrong keyboard layout.
- “Design” sets the theme, the accent color and the fonts.
- “Transparency” and “Animations” have a control for each part of the interface.
- “Mouse”, “Touchpad”, “Keyboard”, “Sound”, “Microphone”, “Display” and “Power” set the devices.

The window uses the language of the system. To change the language, open the “Language & time” page. The translations are in `home/.config/quickshell/ii/translations/`.

The shell applies its style to KDE and GTK apps at the first start. At that time, Dolphin also gets a layout like Finder. You can change this layout later.

## Update the repository

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/readme/repository-en-dark.svg">
  <img src="assets/readme/repository-en-light.svg" alt="sync.sh copies the system into the repository, install.sh installs it on a new computer" width="100%">
</picture>

1. Copy the changes from the system into the repository:

   ```bash
   ./sync.sh
   ```

   The script stops if it finds text that looks like a password or a token.

2. Examine the changes:

   ```bash
   git diff
   ```

3. Save the changes and send them:

   ```bash
   git add -A && git commit -m "Update settings" && git push
   ```

The list of copied files is in `lib/files.sh`.

## Where things are

| What | File |
|---|---|
| Keyboard layout, mouse, gestures: initial values | `home/.config/hypr/custom/general.lua` |
| The same, changed in the settings window | `home/.config/hypr/custom/settings.lua` (written by the shell, overrides `general.lua`) |
| Keyboard shortcuts | `home/.config/hypr/custom/keybinds.lua`, `home/.config/hypr/hyprland/keybinds.lua` |
| Environment variables | `home/.config/hypr/custom/env.lua`, `home/.config/hypr/hyprland/env.lua`, `home/.config/uwsm/`, `home/.config/environment.d/` |
| Buttons, sliders and window buttons of Qt apps | `home/.config/quickshell/ii/qtstyle/` (run `build.sh` after changes) |
| Autostart | `home/.config/hypr/custom/execs.lua` |
| Glass, shadows, motion | `home/.config/hypr/custom/apple.lua` |
| Shader of the liquid glass | `home/.config/hypr/custom/glass/` |
| Shell | `home/.config/quickshell/ii/` |
| Shell settings (Super+I) | `home/.config/illogical-impulse/config.json` |
| Look of Dolphin, KDE and GTK apps | `home/.config/quickshell/ii/scripts/colors/apple_apps.py` |
| Monitors | `home/.config/hypr/monitors.lua` |
| System files | `system/common/`, for the Lenovo 82XF also `system/laptop/` and `system/touchpad-recover/` |
| Packages | `packages/` |
| Screenshots and diagrams of the README | `assets/readme/` (`diagrams.py` draws the diagrams) |

The installer replaces `@HOME@` and `@USER@` in the files with your own values.

## GitHub accounts

The GitHub tile in the control center changes the account. It changes the `gh` sign-in, the Git name and email, and the SSH key together. To see the list of accounts, right-click the tile.

To add an account, open the “GitHub” page of the settings. Only `gh` keeps the tokens. This repository does not contain them.

## Problems and solutions

| Problem | Solution |
|---|---|
| The glass has blur, but its edges do not bend the background | Run `~/.config/hypr/custom/glass/apply.sh` and read the message. After an update of Hyprland, sign out and sign in again. |
| The shell does not respond | Press Ctrl+Super+R. The shell starts again. |
| The computer is slow or becomes hot | Set “Liquid glass” to off, or decrease “Blur strength”. |
| The menus of KDE and GTK apps have the old style | Close these apps and start them again. |

### The touchpad of the Lenovo 82XF does not operate

On this model, the touchpad sometimes stops after power-on or sleep. The `touchpad-recover` service finds this problem and connects the touchpad again. `install.sh` installs the service only on this model.

- To read the log, run `journalctl -u touchpad-recover`.
- To remove the service, run `sudo system/touchpad-recover/install.sh --undo`.
- If the service does not help, run `sudo system/touchpad-recover/install.sh --initramfs`. This command builds the boot image again.

## What is not in the repository

- Passwords, tokens, SSH keys and GPG keys. Sign in to your browser, Telegram, Spotify and `gh` again.
- The Git name and email. Set them with `git config --global user.name "…"` and `git config --global user.email "…"`.
- Wi‑Fi and VPN networks.
- Disk partitions, the boot loader and the swap file. The original system has a 16 GB `/swapfile`. It also has the kernel parameter `zswap.enabled=0`, because zram compresses the memory.

**Caution:** SDDM signs in without a password, and then `hyprlock` immediately locks the session. To stop the automatic sign-in, remove the `[Autologin]` section from `system/common/etc/sddm.conf.d/the_hyde_project.conf`.

## Origin and license

The shell is based on [end-4/dots-hyprland](https://github.com/end-4/dots-hyprland) (illogical-impulse) and is a modified version of it.

- © 2026 googlebume: changes and additions
- © end-4 and the dots-hyprland contributors: original code

The whole project is licensed under [GPL-3.0](LICENSE), like the original. You may use, change and share it. If you share your own version, keep these credits, state what you changed and when, keep the same license and give access to the source code. There is no warranty.

Some parts by other authors have their own licenses. They are listed in [NOTICE.md](NOTICE.md), and the texts are in [licenses](licenses).
