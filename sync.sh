#!/usr/bin/env bash
# Оновлює репозиторій із поточної системи: ./sync.sh, далі git diff, commit, push.
set -euo pipefail
cd "$(dirname "$(realpath "$0")")"
. lib/files.sh

echo "Файли домашньої папки"
rm -rf home system/common; mkdir -p home system/common packages assets
for f in "${HOME_FILES[@]}"; do
    if [ -e ~/"$f" ]; then (cd ~ && rsync -aR --safe-links "${EXCLUDE[@]}" "./$f" "$OLDPWD/home/"); else echo "  немає: $f"; fi
done
find home -type d -empty -delete
# Налаштування без ключів, яких оболонка вже не читає
cfg=home/.config/illogical-impulse/config.json
jq --indent 4 'del(.appearance.apple | .enable, .menuBarBackground, .apps, .menuBar)' "$cfg" > "$cfg.new" && mv "$cfg.new" "$cfg"
# На новій машині типовий файловий менеджер — HyprFM, Dolphin запасний, хоч би що було вибрано тут
jq --indent 4 --arg new "$HYPRFM_APP" 'if .dock.pinnedApps then .dock.pinnedApps |= (map(if . == "org.kde.dolphin" then $new else . end)
    | reduce .[] as $a ([]; if index($a) then . else . + [$a] end)) else . end' "$cfg" > "$cfg.new" && mv "$cfg.new" "$cfg"
sed -i "s/^inode\/directory=.*/inode\/directory=$HYPRFM_APP.desktop;org.kde.dolphin.desktop;/" home/.config/mimeapps.list
sed -i 's/^\(org\.freedesktop\.impl\.portal\.FileChooser\) *=.*/\1=hyprfm;kde/' home/.config/xdg-desktop-portal/hyprland-portals.conf
# Віджети прив'язані до екрана цього комп'ютера. Для нового екран невідомий: порожня назва означає перший, а right тримає відстань
# до правого краю, бо стовпців там може бути інша кількість. Далі їх приймає adoptShipped у services/DesktopWidgets.qml
jq --indent 4 'def wide: .span.columns // {small: 2, medium: 4, large: 4}[.size];
    if (.background.desktop.items // []) == [] then . else .background.desktop.items |= (
        .[0].screen as $first | map(select(.screen == $first)) | (map(.column + wide) | max) as $all
        | map(.screen = "" | if .column + wide / 2 > $all / 2 then .right = $all - .column else . end)) end' "$cfg" > "$cfg.new" && mv "$cfg.new" "$cfg"
wallpaper=$(jq -r '.background.wallpaperPath' "$cfg")
if [[ $wallpaper == "$HOME"/* && -f $wallpaper ]]; then (cd ~ && rsync -aR "./${wallpaper#"$HOME"/}" "$OLDPWD/home/"); fi
# Поки кольори беруться не зі шпалер, замість їхньої адреси тут Null, а екран блокування нової машини її потребує
for f in home/.config/hypr/hyprlock/colors.conf home/.local/state/quickshell/user/generated/wallpaper/path.txt; do
    sed -i -E "s#^(\\\$background_image = )?Null\$#\1$wallpaper#" "$f"
done
# Тимчасові ярлики Telegram замінює постійний, тека останнього розпакування нікому не потрібна
sed -i -e 's/userapp-Telegram Desktop-[A-Z0-9]*\.desktop/org.telegram.desktop.desktop/g' -e '/url-handler\.desktop/d' \
    home/.config/mimeapps.list home/.local/share/applications/mimeapps.list
sed -i '/^DirHistory/d' home/.config/dolphinrc
# Домашня папка може називатися інакше: install.sh підставить свою
grep -rlIZ -- "$HOME" home | xargs -0r sed -i "s#$HOME#@HOME@#g"

echo "Системні файли"
copy_system() { # куди, файли...
    local to=$1 f; shift
    for f in "$@"; do if [ -e "$f" ]; then rsync -aR "$f" "$to/"; else echo "  немає: $f"; fi; done
}
copy_system system/common "${SYSTEM_FILES[@]}"
# На іншому комп'ютері файли ноутбука лишаються такими, як були
if [ "$(cat /sys/class/dmi/id/product_name 2>/dev/null)" = "$LAPTOP_MODEL" ]; then
    rm -rf system/laptop; mkdir -p system/laptop
    copy_system system/laptop "${LAPTOP_FILES[@]}"
    if [ -d ~/"$TOUCHPAD_DIR" ]; then rsync -a --delete ~/"$TOUCHPAD_DIR/" system/touchpad-recover/; fi
fi
sed -i "s/^User=.*/User=@USER@/" system/common/etc/sddm.conf.d/*.conf
timedatectl show -p Timezone --value > system/timezone
grep -v '^#' /etc/locale.gen | sed 's/ *$//' | grep . > system/locales
for p in "${DCONF_PATHS[@]}"; do echo "# $p"; dconf dump "$p"; done > system/dconf.ini

echo "Програми"
# Свого HyprFM немає в жодному репозиторії: install.sh бере його з файлу
pacman -Qqe | grep -vE '^(illogical-impulse-|vidblysk-hyprfm)' > packages/packages.txt
printf '%s\n' tela-circle-icon-theme-all bibata-cursor-theme noto-fonts-cjk jq rsync uv github-cli >> packages/packages.txt
sort -u -o packages/packages.txt packages/packages.txt
if command -v flatpak >/dev/null; then flatpak list --app --columns=application | sort -u > packages/flatpak.txt; fi
if command -v code >/dev/null; then code --list-extensions 2>/dev/null | sort -u > packages/vscode.txt; fi
# Метапакети illogical-impulse не публікуються в AUR, тому їхні PKGBUILD лежать тут
if [ -d ~/dots-hyprland/.git ]; then
    rm -rf packages/illogical-impulse; mkdir -p packages/illogical-impulse
    git -C ~/dots-hyprland archive HEAD:sdata/dist-arch | tar -x -C packages/illogical-impulse --wildcards 'illogical-impulse-*'
    git -C ~/dots-hyprland show HEAD:sdata/uv/requirements.txt > packages/python-requirements.txt
    git -C ~/dots-hyprland show HEAD:LICENSE > LICENSE
fi
if [ ! -f assets/fonts.tar.zst ] || [ -n "$(find ~/.local/share/fonts -newer assets/fonts.tar.zst -print -quit)" ]; then
    tar -C ~/.local/share --exclude=NotoSansCJK --exclude=.git --owner=0 --group=0 --numeric-owner -cf - fonts | zstd -q -12 -f -o assets/fonts.tar.zst
fi

./lib/check-secrets.sh
