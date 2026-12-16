local home_dir = os.getenv("HOME")

-- Wayland
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")

-- Applications
-- This file runs again on every reload and sees its own result: each folder is added once,
-- otherwise the list grows and the shell takes longer and longer to look for apps
local xdg_data_dirs, seen = {}, {}
for dir in (home_dir .. "/.local/share/flatpak/exports/share:/var/lib/flatpak/exports/share:/usr/local/share:/usr/share:"
            .. (os.getenv("XDG_DATA_DIRS") or "")):gmatch("[^:]+") do
    if not seen[dir] then
        seen[dir] = true
        table.insert(xdg_data_dirs, dir)
    end
end
hl.env("XDG_DATA_DIRS", table.concat(xdg_data_dirs, ":"))

-- Themes
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("QT_QPA_PLATFORMTHEME", "kde")
hl.env("XDG_MENU_PREFIX", "plasma-")

-- Virtual environment
hl.env("ILLOGICAL_IMPULSE_VIRTUAL_ENV", home_dir .. "/.local/state/quickshell/.venv")
