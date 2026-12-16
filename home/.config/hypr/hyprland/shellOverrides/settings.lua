-- Застосовує те, що вибрано у вікні налаштувань (Super+I). Самі значення: ~/.config/hypr/custom/settings.lua
-- Ключі: "input:touchpad:natural_scroll", "device:<назва>:<поле>", "monitor:<вихід>:<поле>", "cursor_theme:name", "cursor_theme:size"
local ok, values = pcall(require, "custom.settings")
if not ok or type(values) ~= "table" then values = {} end

-- Тема курсора не є опцією Hyprland: її читають програми, а під час входу hyprland/execs.lua.
-- gsettings не підходить як сховище, бо Hyprland під час запуску записує туди "default"
hl.env("XCURSOR_THEME", tostring(values["cursor_theme:name"] or "Bibata-Modern-Classic"))
hl.env("XCURSOR_SIZE", tostring(values["cursor_theme:size"] or 24))

local devices, monitors = {}, {}
local function collect(into, name, field, value)
    into[name] = into[name] or {}
    into[name][field] = value
end

for key, value in pairs(values) do
    local device, device_field = key:match("^device:(.+):([^:]+)$")
    local monitor, monitor_field = key:match("^monitor:(.+):([^:]+)$")
    if key:match("^cursor_theme:") then
        -- Уже враховано вище
    elseif device then
        collect(devices, device, device_field, value)
    elseif monitor then
        collect(monitors, monitor, monitor_field, value)
    else
        local parts = {}
        for part in key:gmatch("[^:]+") do table.insert(parts, part) end
        local nested = value
        for i = #parts, 1, -1 do nested = { [parts[i]] = nested } end
        -- Опція, якої ця версія Hyprland не знає, не має ламати решту
        pcall(hl.config, nested)
    end
end
for name, spec in pairs(devices) do
    spec.name = name
    pcall(hl.device, spec)
end
for output, spec in pairs(monitors) do
    spec.output = output
    spec.mode = spec.mode or "preferred"
    spec.position = spec.position or "auto"
    spec.scale = spec.scale or 1
    pcall(hl.monitor, spec)
end
