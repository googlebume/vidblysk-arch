# Моя система: Arch Linux, Hyprland, Quickshell

Повна копія налаштувань: оболонка в стилі macOS (Quickshell `ii`), Hyprland, швидкі дії, розкладка `us,ua` (Alt+Shift), змінні оточення, теми, шрифти, термінал, список програм і системні файли.

## Встановлення на новий комп'ютер

Потрібен свіжий Arch Linux зі звичайним користувачем, sudo та інтернетом.

```bash
sudo pacman -S --needed git
git clone <адреса репозиторію> ~/Projects/arch-dotfiles
cd ~/Projects/arch-dotfiles
./install.sh
```

Потім перезавантажте комп'ютер. Якщо встановлювали з консолі, після входу запустіть `./install.sh --files` ще раз: теми й шрифти GTK записуються лише в графічному сеансі.

Встановлення можна запускати повторно: готове воно пропускає. Усе, що не вдалося, воно перелічить наприкінці.

| Команда | Що робить |
|---|---|
| `./install.sh` | усе |
| `./install.sh --packages` | лише програми (pacman, AUR, Flatpak, розширення VS Code) |
| `./install.sh --files` | лише налаштування домашньої папки |
| `./install.sh --system` | лише `/etc`, служби, групи, часовий пояс |
| `./install.sh --files --dry-run` | показує, які файли зміняться, і нічого не робить |

Замінені файли лишаються в `~/.dotfiles-backup/<дата>` і `/var/backups/dotfiles/<дата>`.

## Оновлення репозиторію

Після змін у системі:

```bash
./sync.sh
git diff
git add -A && git commit -m "Оновлення налаштувань" && git push
```

`sync.sh` збирає файли заново й зупиняється, якщо знайде щось схоже на пароль чи токен. Список файлів: `lib/files.sh`.

## Де що лежить

| Що | Файл |
|---|---|
| Розкладка клавіатури, миша, жести | `home/.config/hypr/custom/general.lua` |
| Швидкі дії | `home/.config/hypr/custom/keybinds.lua`, `home/.config/hypr/hyprland/keybinds.lua` |
| Змінні оточення | `home/.config/hypr/custom/env.lua`, `home/.config/hypr/hyprland/env.lua`, `home/.config/uwsm/`, `home/.config/environment.d/` |
| Кнопки й повзунки Qt-програм | `home/.config/quickshell/ii/qtstyle/` (після змін запустити `build.sh`) |
| Автозапуск | `home/.config/hypr/custom/execs.lua` |
| Скло, тіні, рух | `home/.config/hypr/custom/apple.lua` |
| Оболонка | `home/.config/quickshell/ii/` |
| Налаштування оболонки (Super+I) | `home/.config/illogical-impulse/config.json` |
| Вигляд Dolphin, програм KDE і GTK | `home/.config/quickshell/ii/scripts/colors/apple_apps.py` |
| Монітори | `home/.config/hypr/monitors.lua` |
| Системні файли | `system/common/`, для Lenovo 82XF ще `system/laptop/` і `system/touchpad-recover/` |
| Програми | `packages/` |

`@HOME@` і `@USER@` у файлах встановлювач замінює на ваші.

## Вигляд

Усе змінюється у вікні налаштувань (Super+I):

- «Дизайн»: світла чи темна тема, акцентний колір, шрифт, скло, термінал.
- «Смуга меню»: тло смуги та що в ній показувати.

Програми KDE і GTK оболонка стилізує сама під час першого запуску. Dolphin тоді ж один раз отримує розкладку як у Finder, далі його можна міняти вільно.

## Акаунти GitHub

Плитка GitHub у правій панелі перемикає акаунти: разом змінюються вхід у `gh`, ім'я та пошта Git і ключ SSH. Права кнопка відкриває список.

Акаунти додаються у вікні налаштувань, сторінка «GitHub». Токени зберігає лише `gh`, у цьому репозиторії їх немає.

## Тачпад Lenovo 82XF

Іноді після ввімкнення або сну тачпад зникає. Служба `touchpad-recover` перевіряє його й підключає знову. На цій моделі `install.sh` ставить її сам, на інших пропускає.

- Журнал: `journalctl -u touchpad-recover`
- Прибрати: `sudo system/touchpad-recover/install.sh --undo`
- Якщо служба не допомагає: `sudo system/touchpad-recover/install.sh --initramfs`. Це перезбирає образ завантаження, тому типово вимкнено.

## Чого тут немає

- Паролів, токенів, ключів SSH і GPG, сеансів браузерів, Telegram, Spotify, `gh`. Увійдіть у них заново.
- Імені та пошти Git: `git config --global user.name "…"`, `git config --global user.email "…"`.
- Мереж Wi‑Fi та VPN.
- Розмітки диска, завантажувача, файлу підкачки. На старій системі було 16 ГБ `/swapfile` і параметр ядра `zswap.enabled=0`, бо стискання робить zram.

SDDM входить у систему без пароля, а сеанс одразу блокує `hyprlock`. Якщо це не потрібно, приберіть розділ `[Autologin]` у `system/common/etc/sddm.conf.d/the_hyde_project.conf`.

## Походження

Оболонка побудована на [end-4/dots-hyprland](https://github.com/end-4/dots-hyprland), ліцензія GPL-3.0 (файл `LICENSE`).
