# Contributing to Vidblysk

This file tells you how to report a problem and how to send a change. It is for people and for AI agents.

## Report a problem

Open an issue on [GitHub](https://github.com/googlebume/vidblysk-arch/issues). First, look at [Problems and solutions](README.md#problems-and-solutions). Give these facts:

- The steps that show the problem, the result that you expected and the result that you got.
- The versions: `hyprctl version`, `qs --version` and `pacman -Q qt6-declarative`.
- The graphics card and the number of monitors, if the problem is visible on the screen.
- A picture or a short video.
- For the installer: its option and the list of errors at the end.

Remove passwords, tokens and private data from logs and pictures.

## Where to make a change

| What | Where |
|---|---|
| A control: button, slider, menu | `swiftui-preview/`. Read [its rules](swiftui-preview/docs/RULES.md) first |
| The shell: bar, Dock, panels, settings | `home/.config/quickshell/ii/` |
| Hyprland | `home/.config/hypr/` |
| Style of Qt, KDE and GTK apps | `qtstyle/` and `scripts/colors/apple_apps.py` in the shell folder |
| The installer and the list of files | `install.sh`, `sync.sh`, `lib/` |
| Packages and system files | `packages/`, `system/` |

The table in the [README](README.md#where-things-are) has more paths.

## Try a change on your computer

The shell runs from `~/.config/quickshell/ii`, not from the repository.

**Caution:** `./install.sh --files` replaces your settings with the settings of this repository. It keeps copies in `~/.dotfiles-backup/<date>`. Use a separate user or a virtual machine if you do not use Vidblysk.

1. Look at the files that will change: `./install.sh --files --dry-run`.
2. Install them: `./install.sh --files`.
3. Press Ctrl+Super+R to start the shell again.

**Caution:** do not run `./sync.sh` for a pull request. It deletes `home/` and `system/common/` in the repository and fills them from your computer. Changes that are only in the repository are lost, and your own settings get into the commit. The script is for the owner of the settings.

If you change a file in your home folder, copy only that file to the same path in `home/`. Replace the path of your home folder with `@HOME@`. In the files of `system/`, replace your user name with `@USER@`.

## Change the design system

Its source is `swiftui-preview/kit`. The shell has a copy in `home/.config/quickshell/ii/kit`. Do not edit only the copy.

1. Change the source and its test in `swiftui-preview/tests`.
2. If you change a shader, run `swiftui-preview/shaders/build.sh name.frag`.
3. Run the tests and look at pictures of the page:

   ```bash
   cd swiftui-preview
   ./test.sh tests/tst_buttons.qml
   ./test-all.sh
   ./shot.sh /tmp/buttons.png --page Buttons --light
   ```

   These commands use a hidden display and open no windows. They need `qt6-declarative` and `xorg-server-xvfb`. The cursor test also needs `pyside6`, and the shaders need `qt6-shadertools`.

4. Copy the changed files to `home/.config/quickshell/ii/kit`. Copy the changed `.qsb` files to `ii/shaders`. Do not copy `qmldir`, `SPage.qml` and `SExample.qml`: they are only for the gallery.
5. Try the shell with the new copy.

The clips of motion in the README come from `swiftui-preview/media/tst_media.qml`. To record them again, run `swiftui-preview/media.sh`. It also needs `ffmpeg`.

## Change the shell

- Use the controls of the kit and the values of its theme. Do not add a second version of a control.
- Make each new setting visible in the settings window, with a default value that keeps the present look.
- Check the light and the dark theme, “Increase contrast”, and the state with animations off.
- An object that is hidden or at rest must draw nothing.
- Follow the format in `home/.config/quickshell/ii/.qmlformat.ini`. Do not format files that you do not change.
- Write a comment only to tell why. Keep the language of the comments in the file.

### Texts

Put each visible text in `Translation.tr("…")`. Add the key to `en_US.json` and `uk_UA.json` in `home/.config/quickshell/ii/translations/`. Changes to the other languages are welcome, but not necessary.

To see the number of keys, run this command from the root of the repository:

```bash
home/.config/quickshell/ii/translations/tools/manage-translations.sh status
```

Be careful with `update` and `clean`. They can delete keys that the tool does not find in the code, for example keys made from variables.

## Change the scripts

- Check the syntax: `bash -n install.sh sync.sh lib/*.sh`.
- The installer must be safe to run again. It must keep a copy of each file that it replaces.
- A step that fails must add a line to `problems` and must not stop the other steps.
- Do not add files with tokens to `lib/files.sh`. Add exact paths, not all of `~/.config`.

## Before you send the change

1. Run `./lib/check-secrets.sh`. It looks for passwords, tokens, your email and the path of your home folder.
2. Read `git diff`. Only files of your change must be in it.
3. If the behavior or an option changes, correct `README.md` and `README.uk.md` together.

## Commits and pull requests

1. For a large change, open an issue first.
2. Make a branch from `main`, for example `feat/dock-styles`. Put one subject in one branch.
3. Write commit messages in English in this form: `type(area): what is different now`.

   Types: `feat`, `fix`, `docs`, `refactor`, `perf`, `test`, `chore`. An example from the history:

   ```
   feat(glass): separate settings for blur, refraction and edge light
   ```

4. Open a pull request. Tell what changed, why, and how you checked it. For a visible change, add pictures before and after.

## Versions

A version has three numbers, for example `1.9.1`. [CHANGELOG.md](CHANGELOG.md) tells what is in each one.

| Number | When it grows | Example |
|---|---|---|
| First, `2.0.0` | You must do something by hand after the update, or old settings do not work | Another format of the settings file |
| Second, `1.9.0` | Large change: a new page, a new part of the desktop | The lock screen with widgets |
| Third, `1.9.1` | Small change: a correction or a small improvement | A button that did not work |

Changes only in the texts for developers do not make a version.

To make a version:

1. In the pull request, add its section to the top of `CHANGELOG.md`, and its link at the end of the file.
2. After the merge, put a tag on `main`: `git tag -a v1.9.1 -m "Vidblysk 1.9.1" && git push origin v1.9.1`.

GitHub then makes the release with the text of that section.

## License

The project has the [GPL-3.0](LICENSE) license. When you send a change, you agree to publish it with this license.

Send only work that you have the right to publish. If you add code, icons, fonts or pictures by other authors, add a line to [NOTICE.md](NOTICE.md) with the author and the license. If the text of the license is not in the repository, add it to [licenses](licenses).
