-- Apple-дизайн: те, що малює Hyprland (розмиття, тіні, заокруглення, рух).
-- Значення беруться з config.json оболонки. Міняти їх у Super+I → «Дизайн».
local file = io.open(HOME .. "/.config/illogical-impulse/config.json", "r")
local config = file and file:read("*a") or ""
if file then file:close() end
local apple = config:match('"apple"%s*:%s*(%b{})') or ""
local function option(name)
    return apple:match('"' .. name .. '"%s*:%s*"?([%w%-]+)')
end

do
    -- passes найбільше впливає на навантаження GPU
    local presets = { light = { 8, 1 }, balanced = { 7, 2 }, rich = { 8, 3 } }
    local blur = presets[option("blur")] or presets.balanced
    local reduce_motion = option("reduceMotion") == "true"

    hl.config({
        general = {
            col = { active_border = "rgba(ffffff2e)", inactive_border = "rgba(ffffff14)" },
        },
        decoration = {
            rounding = 16,
            rounding_power = 2.4,
            dim_inactive = false,
            blur = {
                enabled = option("glass") ~= "solid",
                size = blur[1],
                passes = blur[2],
                noise = 0.025,
                contrast = 1,
                brightness = 0.95,
                vibrancy = 0.2,
                vibrancy_darkness = 0,
            },
            shadow = {
                enabled = option("shadows") ~= "false",
                range = 28,
                offset = { 0, 8 },
                render_power = 3,
                color = "rgba(00000048)",
            },
        },
    })

    -- Скло прозоріше за типовий поріг 0.79, тож без цього фон під ним не розмивався б.
    -- Поріг вищий за прозорість тіней (до 0.3), щоб не розмивати навколо панелей.
    for _, namespace in ipairs({ "quickshell:.*", "quickshell:popup", "quickshell:mediaControls" }) do
        hl.layer_rule({ match = { namespace = namespace }, ignore_alpha = 0.35 })
    end
    hl.layer_rule({ match = { namespace = "quickshell:overlay" }, ignore_alpha = 0.45, xray = false })
    hl.layer_rule({ match = { namespace = "quickshell:session" }, ignore_alpha = 0 })
    -- Вибір області для скріншота показує екран як є
    for _, name in ipairs({ "regionSelector", "screenshot" }) do
        hl.layer_rule({ match = { namespace = "quickshell:" .. name }, blur = false })
    end
    -- Бар і док завжди видимі: лишаються на xray, тобто на готовому розмитті шпалер.
    -- Тимчасові панелі розмивають те, що під ними, лише поки відкриті.
    for _, name in ipairs({ "sidebarLeft", "sidebarRight", "notificationPopup", "mediaControls",
                            "onScreenDisplay", "overview", "cheatsheet", "wallpaperSelector", "popup", "osk" }) do
        hl.layer_rule({ match = { namespace = "quickshell:" .. name }, xray = false })
    end

    -- Скляні вікна Qt-програм (прозорість задає apple_kvantum.py), розмиття шпалер готове
    if option("glass") ~= "solid" then
        hl.window_rule({ match = { class = "^(org\\.freedesktop\\.impl\\.portal\\.desktop\\.kde|org\\.kde\\..*|kcm_.*|systemsettings|kvantummanager|pavucontrol-qt)$" }, no_blur = false, xray = true })
    end

    -- Вікно налаштувань: скляна лише бічна панель, сторінка непрозора
    if option("glass") ~= "solid" then
        hl.window_rule({ match = { title = "^illogical-impulse Settings$" }, no_blur = false, xray = true })
    end

    -- Рух без відскоку
    hl.curve("apple", { type = "bezier", points = { { 0.25, 1 }, { 0.35, 1 } } })
    local function animation(leaf, speed, style)
        if reduce_motion then
            speed, style = 0.8, (leaf:find("workspace") or leaf:find("Workspace")) and "fade" or nil
        end
        hl.animation({ leaf = leaf, enabled = true, speed = speed, bezier = "apple", style = style })
    end
    animation("windowsIn", 3, "popin 92%")
    animation("windowsOut", 2, "popin 95%")
    animation("windowsMove", 3.5, reduce_motion and nil or "slide")
    animation("layersIn", 2.6, "popin 96%")
    animation("layersOut", 1.8, "popin 97%")
    animation("fadeLayersIn", 1.4)
    animation("fadeLayersOut", 1.6)
    animation("workspaces", 4.5, "slide")
end

hl.window_rule({ match = { title = "^Моніторинг системи$" }, float = true, center = true })

-- Термінал: hyprland/rules.lua вимикає розмиття всіх вікон, тут воно повертається лише для терміналів.
-- xray бере готове розмиття шпалер, тому прокручування тексту не змушує розмивати фон щокадру.
local terminal = config:match('"terminal"%s*:%s*(%b{})') or ""
if not terminal:match('"blur"%s*:%s*false') then
    hl.window_rule({ match = { class = "^(kitty|foot|footclient|Alacritty|com.mitchellh.ghostty|org.wezfurlong.wezterm|org.kde.konsole)$" }, no_blur = false, xray = true })
end
