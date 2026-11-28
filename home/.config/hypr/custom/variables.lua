-- Свої змінні. Список типових — у ~/.config/hypr/hyprland/variables.lua
terminal = "kitty -1"

-- Вікна в дизайні оболонки замість сторонніх програм
volumeMixer = "~/.config/quickshell/ii/scripts/settings.sh sound"
taskManager = "~/.config/quickshell/ii/scripts/task_manager.sh"

-- Super+E відкриває менеджер, вибраний у налаштуваннях: Програми → Папки
fileManager = [[gtk-launch "$(xdg-mime query default inode/directory)" || hyprfm || dolphin || nautilus]]
