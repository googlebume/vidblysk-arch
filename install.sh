#!/usr/bin/env bash
# Відновлює систему на свіжому Arch Linux. Запускати звичайним користувачем, не root.
# ./install.sh              усе
# ./install.sh --files      лише налаштування домашньої папки
# ./install.sh --packages   лише програми
# ./install.sh --system     лише /etc, служби, групи (потрібен sudo)
# --dry-run                 показати, що зміниться в файлах, і нічого не робити
set -euo pipefail
cd "$(dirname "$(realpath "$0")")"
REPO=$PWD
. lib/files.sh
packages=0 files=0 system=0 dry=0
for a in "$@"; do case $a in
    --packages) packages=1 ;; --files) files=1 ;; --system) system=1 ;; --dry-run) dry=1 ;;
    *) sed -n '2,8s/^# \{0,1\}//p' "$0"; exit 1 ;;
esac; done
if [ $((packages + files + system)) = 0 ]; then packages=1 files=1 system=1; fi
if [ "$(id -u)" = 0 ]; then echo "Запустіть без sudo: скрипт сам запитає пароль, де потрібно." >&2; exit 1; fi
say() { printf '\n\033[1;34m==> %s\033[0m\n' "$*"; }
problems=()
STAMP=$(date +%Y%m%d-%H%M%S)

install_packages() {
    say "Репозиторії multilib і chaotic-aur"
    sudo sed -i '/^#\[multilib\]/,/^#Include/s/^#//' /etc/pacman.conf
    if ! grep -q '^\[chaotic-aur\]' /etc/pacman.conf; then
        sudo pacman-key --recv-key 3056513887B78AEB --keyserver keyserver.ubuntu.com
        sudo pacman-key --lsign-key 3056513887B78AEB
        sudo pacman -U --noconfirm https://cdn-mirror.chaotic.cx/chaotic-aur/chaotic-{keyring,mirrorlist}.pkg.tar.zst
        printf '\n[chaotic-aur]\nInclude = /etc/pacman.d/chaotic-mirrorlist\n' | sudo tee -a /etc/pacman.conf >/dev/null
    fi
    sudo pacman -Syu --needed --noconfirm base-devel git jq rsync zstd yay

    say "Компоненти Hyprland і Quickshell"
    local build d
    build=$(mktemp -d); cp -r packages/illogical-impulse/. "$build"
    for d in "$build"/*/; do
        d=${d%/}
        # Залежності з AUR makepkg сам не поставить, тому спершу yay
        # shellcheck disable=SC1091
        if ! (set +u; cd "$d" && . ./PKGBUILD && { [ ${#depends[@]} = 0 ] || yay -S --needed --noconfirm --asdeps "${depends[@]}"; } && makepkg -Afsi --noconfirm --needed); then
            problems+=("пакет ${d##*/}")
        fi
    done
    rm -rf "$build"

    say "Програми"
    # Разом швидше. Якщо якийсь пакет зник, ставимо по одному, щоб він не зупинив решту
    if ! yay -S --needed --noconfirm - < packages/packages.txt; then
        local p
        while read -r p <&3; do
            pacman -Qq "$p" &>/dev/null || yay -S --needed --noconfirm "$p" </dev/null || problems+=("пакет $p")
        done 3< packages/packages.txt
    fi
    if [ -s packages/flatpak.txt ] && command -v flatpak >/dev/null; then
        flatpak remote-add --user --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo
        xargs -r flatpak install --user --noninteractive flathub < packages/flatpak.txt || problems+=("програми Flatpak")
    fi
    if command -v code >/dev/null; then
        local e; while read -r e <&3; do code --install-extension "$e" </dev/null || problems+=("розширення VS Code $e"); done 3< packages/vscode.txt
    fi
}

# Своя збірка HyprFM ніде не викладена, тому її пакет кладуть поруч із текою репозиторію.
# Без нього типовим лишається Dolphin: його ставить illogical-impulse-kde
install_hyprfm() {
    say "HyprFM"
    local file=${HYPRFM_PKG:-$REPO/../hyprfm.pkg.tar.zst}
    if [ -f "$file" ]; then sudo pacman -U --needed --noconfirm "$file" || problems+=("HyprFM: $file")
    elif ! has_hyprfm; then problems+=("HyprFM: немає файлу $file, типовий файловий менеджер — Dolphin"); fi
}
has_hyprfm() { [ -f "/usr/share/applications/$HYPRFM_APP.desktop" ]; }

install_files() {
    say "Налаштування"
    local tree opts=(-rl --checksum); tree=$(mktemp -d)
    cp -a home/. "$tree"
    grep -rlIZ '@HOME@' "$tree" | xargs -0r sed -i "s#@HOME@#$HOME#g"
    if ! has_hyprfm; then # Щоб у доку не було порожнього значка
        sed -i "s/\"$HYPRFM_APP\"/\"org.kde.dolphin\"/" "$tree/.config/illogical-impulse/config.json"
    fi
    if [ $dry = 1 ]; then rsync "${opts[@]}" -ni "$tree/" "$HOME/"; rm -rf "$tree"; return; fi
    # Усе, що буде замінено, лишається в ~/.dotfiles-backup
    rsync "${opts[@]}" --backup --backup-dir="$HOME/.dotfiles-backup/$STAMP" "$tree/" "$HOME/"
    rm -rf "$tree"
    mkdir -p ~/.local/share && tar --zstd -xf assets/fonts.tar.zst -C ~/.local/share
    fc-cache -f || true
    # Оболонка шукає значки Tela лише в домашній папці, а пакет ставить їх у /usr/share
    local t; for t in /usr/share/icons/Tela-circle-*; do
        if [ -d "$t" ] && [ ! -e ~/.local/share/icons/"${t##*/}" ]; then mkdir -p ~/.local/share/icons; ln -sfn "$t" ~/.local/share/icons/; fi
    done
    if command -v dconf >/dev/null && [ -n "${DBUS_SESSION_BUS_ADDRESS:-}" ]; then
        local p; for p in $(sed -n 's/^# \//\//p' system/dconf.ini); do
            awk -v want="$p" '/^# \//{on=($2==want); next} on' system/dconf.ini | dconf load "$p"
        done
    else problems+=("шрифти й теми GTK: увійдіть у сеанс і запустіть ./install.sh --files ще раз"); fi

    # Кнопки й повзунки Qt-програм. Без цього модуля їх малює Kvantum
    if command -v cmake >/dev/null; then bash ~/.config/quickshell/ii/qtstyle/build.sh || problems+=("стиль Qt-програм"); fi

    local venv=$HOME/.local/state/quickshell/.venv
    if command -v uv >/dev/null && [ ! -d "$venv" ]; then
        { uv venv --prompt .venv "$venv" -p 3.12 && VIRTUAL_ENV=$venv uv pip install -r packages/python-requirements.txt; } || problems+=("Python-середовище оболонки")
    fi
    if [ ! -d ~/.oh-my-zsh ] && command -v git >/dev/null; then
        git clone -q --depth 1 https://github.com/ohmyzsh/ohmyzsh ~/.oh-my-zsh || problems+=("oh-my-zsh")
        for p in zsh-users/zsh-autosuggestions zsh-users/zsh-syntax-highlighting chrissicool/zsh-256color; do
            git clone -q --depth 1 "https://github.com/$p" ~/.oh-my-zsh/custom/plugins/"${p#*/}" || problems+=("плагін zsh $p")
        done
    fi
}

install_system() {
    say "Системні налаштування"
    local tree; tree=$(mktemp -d); cp -r system/common/. "$tree"
    if [ "$(cat /sys/class/dmi/id/product_name 2>/dev/null)" = "$LAPTOP_MODEL" ]; then cp -r system/laptop/. "$tree"; fi
    grep -rlZ '@USER@' "$tree" | xargs -0r sed -i "s/@USER@/$USER/g"
    if [ $dry = 1 ]; then rsync -rlci --dry-run "$tree/" /; rm -rf "$tree"; return; fi
    sudo rsync -rlc --backup --backup-dir="/var/backups/dotfiles/$STAMP" "$tree/" /
    rm -rf "$tree"
    local l; while read -r l; do sudo sed -i "s/^#\($l\)/\1/" /etc/locale.gen; done < system/locales
    sudo locale-gen
    sudo timedatectl set-timezone "$(cat system/timezone)"
    getent group i2c >/dev/null || sudo groupadd i2c
    local g; for g in video i2c input wheel; do sudo usermod -aG "$g" "$USER"; done
    if [ "$(getent passwd "$USER" | cut -d: -f7)" != /usr/bin/zsh ] && [ -x /usr/bin/zsh ]; then sudo chsh -s /usr/bin/zsh "$USER"; fi
    sudo systemctl daemon-reload
    local s; for s in NetworkManager bluetooth sddm systemd-timesyncd fstrim.timer; do sudo systemctl enable "$s" || problems+=("служба $s"); done
    if [ "$(cat /sys/class/dmi/id/product_name 2>/dev/null)" = "$LAPTOP_MODEL" ]; then
        # Старі служби заважають новій
        for s in touchpad-fix touchpad-resume; do
            if systemctl is-enabled --quiet "$s" 2>/dev/null; then sudo systemctl disable "$s" || true; fi
        done
        sudo bash system/touchpad-recover/install.sh || problems+=("служба тачпада")
    fi
    systemctl --user daemon-reload || true
    # Docker є серед програм; ця група дає права, рівні root
    if getent group docker >/dev/null; then sudo usermod -aG docker "$USER"; fi
    for s in ydotool camera-glare-auto; do systemctl --user enable "$s" || problems+=("служба користувача $s"); done
}

if [ $packages = 1 ] && [ $dry = 0 ]; then install_packages; install_hyprfm; fi
if [ $files = 1 ]; then install_files; fi
if [ $system = 1 ]; then install_system; fi
if [ $dry = 1 ]; then exit; fi
if [ ${#problems[@]} -gt 0 ]; then say "Не вдалося, перевірте вручну:"; printf '  %s\n' "${problems[@]}"; fi
say "Готово. Перезавантажте комп'ютер."
