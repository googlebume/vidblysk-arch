-- Автозапуск (перенесено з custom/execs.conf і локальних правок hyprland/execs.conf)
hl.on("hyprland.start", function ()
    -- Екран блокування при вході (SDDM autologin). Також розблоковує gnome-keyring через PAM
    hl.exec_cmd("~/.config/hypr/hyprlock/lock.sh login")
    -- Налаштування вебкамери зі сторінки «Камера» в Settings (~/.config/camera-tune.conf)
    hl.exec_cmd("~/.local/bin/camera-tune")
end)
