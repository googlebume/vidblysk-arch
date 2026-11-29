# Що входить до репозиторію. Шляхи відносно $HOME. Лише явний список: у ~/.config є токени (spotify, gh, браузери).
HOME_FILES=(
  # Оболонка, Hyprland, швидкі дії, розкладка клавіатури, змінні оточення
  .config/hypr .config/quickshell/ii .config/illogical-impulse .config/uwsm .config/environment.d .config/matugen
  .config/xdg-desktop-portal .config/xdg-terminals.list .config/systemd/user
  # Файлові менеджери: «показати в теці» та HyprFM. Налаштування Dolphin нижче
  .local/share/dbus-1/services/org.freedesktop.FileManager1.service .config/hyprfm/config.toml
  # Вигляд програм
  .config/Kvantum .config/qt5ct .config/qt6ct .config/gtk-3.0 .config/gtk-4.0 .config/fontconfig .config/kdeglobals
  .config/darklyrc .config/kde-material-you-colors .config/xsettingsd .config/nwg-look .config/menus
  .icons .local/share/color-schemes
  .local/share/kxmlgui5/dolphin/dolphinui.rc .local/share/konsole
  # Термінал і командна оболонка
  .config/kitty .config/foot .config/fish .config/starship.toml .config/zsh .config/zshrc.d .config/fastfetch .config/vim
  .zshenv .zshrc .bashrc .bash_profile
  # Програми
  .config/dolphinrc .config/konsolerc .config/kiorc .config/mimeapps.list .config/user-dirs.dirs .config/user-dirs.locale
  .config/fuzzel .config/wlogout .config/cava .config/mpv .config/flameshot .config/dunst .config/rofi .config/waybar
  .config/chrome-flags.conf .config/code-flags.conf .config/camera-glare.conf
  .config/Code/User/settings.json .config/Code/User/keybindings.json .config/Code/User/snippets
  .config/Cursor/User/settings.json .config/Cursor/User/snippets
  # Власні скрипти та ярлики
  .local/bin/camera-glare-auto .local/bin/camera-tune .local/bin/camera-tune-watch .local/bin/focus-launch .local/bin/xmas
  .local/share/applications
  # Згенеровані кольори, щоб перший вхід одразу мав правильний вигляд
  .local/state/quickshell/user/first_run.txt .local/state/quickshell/user/generated
)
EXCLUDE=(--exclude='*.bak' --exclude='*.bak-*' --exclude='*.old' --exclude='.git' --exclude='__pycache__' --exclude='.zsh_history'
  --exclude='.zcompdump*' --exclude='installed_listfile' --exclude='mimeinfo.cache' --exclude='applications/wine'
  --exclude='default.target.wants' --exclude='cfg_backups'
  # Вигляд hyprlock із шляхами цього комп'ютера: оболонка створює його сама
  --exclude='generated/hyprlock'
  --exclude='apple-design.md'
  # Ярлики, які програми створюють самі
  --exclude='userapp-*.desktop' --exclude='*-url-handler.desktop'
  # Позначки «вигляд програм уже застосовано»: на новій машині apple_apps.py має застосувати його заново
  --exclude='apple_apps.json' --exclude='apple_dolphin')

HYPRFM_APP=io.github.soyeb_jim285.HyprFM
# Загальносистемні файли. laptop — лише для Lenovo 82XF (адреси PCI та тачпад саме цієї моделі)
SYSTEM_FILES=(
  /etc/X11/xorg.conf.d/00-keyboard.conf /etc/X11/xorg.conf.d/30-touchpad.conf /etc/vconsole.conf /etc/locale.conf
  /etc/sddm.conf.d/the_hyde_project.conf /etc/pam.d/hyprlock /etc/modules-load.d/i2c-dev.conf /etc/systemd/zram-generator.conf
  /etc/sysctl.d/99-gaming.conf /etc/sysctl.d/99-zz-powersave.conf /etc/sysctl.d/99-zz-zram.conf /etc/udev/rules.d/60-power-profile.rules
)
LAPTOP_MODEL=82XF
LAPTOP_FILES=(
  /etc/udev/rules.d/61-pci-runtime-pm.rules
)
# Служба, що повертає тачпад 82XF. Береться звідси, а не з /etc: там її може ще не бути
TOUCHPAD_DIR=.local/share/touchpad-recover
DCONF_PATHS=(/org/gnome/desktop/interface/ /org/gnome/desktop/wm/preferences/ /org/gnome/desktop/default-applications/terminal/)
