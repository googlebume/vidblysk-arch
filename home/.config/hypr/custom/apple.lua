-- Apple-дизайн: те, що малює Hyprland (розмиття, тіні, заокруглення, рух).
-- Значення беруться з config.json оболонки. Міняти їх у Super+I → «Елементи керування», «Прозорість» та «Анімації».
local config, apple = "", ""
local function read_options()
    local file = io.open(HOME .. "/.config/illogical-impulse/config.json", "r")
    config = file and file:read("*a") or config
    if file then file:close() end
    apple = config:match('"apple"%s*:%s*(%b{})') or apple
end
read_options()
local function option(name)
    return apple:match('"' .. name .. '"%s*:%s*"?([%w%-%.]+)')
end
local function number(name, default) return tonumber(option(name) or "") or default end
local terminal_class = "^(kitty|foot|footclient|Alacritty|com.mitchellh.ghostty|org.wezfurlong.wezterm|org.kde.konsole)$"

-- Заломлення: з use_shader_blur_blend фон під склом малює шейдер із теки glass, без нього лишається саме розмиття
local function refraction_config()
    return { use_shader_blur_blend = option("refraction") ~= "false" and option("glass") ~= "solid" and option("increaseContrast") ~= "true" }
end

local function glass_config()
    -- passes найбільше впливає на навантаження GPU
    local presets = { light = { 8, 1 }, balanced = { 7, 2 }, rich = { 8, 3 } }
    local blur = presets[option("blur")] or presets.balanced
    local shadow = math.max(0, math.min(1, number("shadowStrength", 100) / 100))

    return {
        rounding = math.max(0, math.min(40, math.floor(number("windowCorners", 16) + 0.5))),
        blur = {
            enabled = option("glass") ~= "solid",
            size = math.max(1, math.floor(blur[1] * number("blurStrength", 100) / 100 + 0.5)),
            passes = blur[2],
            noise = number("blurNoise", 2.5) / 100,
            contrast = 1,
            brightness = 0.95,
            vibrancy = number("blurVibrancy", 20) / 100,
            vibrancy_darkness = 0,
            -- Меню програм. Без заломлення вони непрозорі, але відкриті програми GTK 4 лишають прозорі до перезапуску, тож розмиття потрібне й тоді.
            -- Поріг той самий, що й для панелей нижче: тіні меню не розмиваються
            popups = option("glass") ~= "solid",
            popups_ignorealpha = 0.35,
        },
        shadow = {
            enabled = option("shadows") ~= "false",
            range = 28,
            offset = { 0, 8 },
            render_power = 3,
            color = string.format("rgba(000000%02x)", math.floor(0x48 * shadow + 0.5)),
        },
    }
end

hl.on("hyprland.start", function () hl.exec_cmd("~/.config/hypr/custom/glass/apply.sh") end)
-- Скло на екрані блокування. Без шейдера із заломленням розмився б і годинник
local function lock_config()
    return { session_lock_blur = refraction_config().use_shader_blur_blend }
end

-- Dock має власні прозорість і розмиття. Hyprland розмиває всі поверхні однаково, а від правила до шейдера доходить лише ignore_alpha.
-- Прозорість текселя кратна 1/255, тож дробова частина порогу вільна: 0.30–0.70 несе розмиття Dock (0–100 %), його читає glass/refraction.glsl.
-- Без цього запису шейдер малює Dock, як усі панелі. Без заломлення свого шейдера немає, тоді поріг і розмиття загальні
local function dock_rule()
    local dock = config:match('"dock"%s*:%s*(%b{})') or ""
    local style = dock:match('"style"%s*:%s*"(%w+)"') or "material"
    -- Типові значення «прозорого» вигляду ті самі, що в Appearance.glass.dock
    local usual = style == "clear" and { 85, 30 } or { 0, 100 }
    local through, blur = number("dock", -1), tonumber(dock:match('"blur"%s*:%s*(%-?%d+)') or "") or -1
    if through < 0 then through = usual[1] end
    if blur < 0 then blur = usual[2] end
    local threshold = 0.35
    if refraction_config().use_shader_blur_blend and style ~= "none" and (through > 60 or blur ~= 100) then
        -- Прозоріше за 60 % скло слабше за тінь. Тоді тінь упізнає шейдер, а поріг лише відкидає порожнє
        threshold = ((through > 60 and 2 or 89) + 0.3 + 0.4 * math.min(100, blur) / 100) / 255
    end
    hl.layer_rule({ name = "glass dock", match = { namespace = "quickshell:dock" }, ignore_alpha = threshold })
end

-- Оболонка викликає це через hyprctl eval, поки рухається повзунок розмиття, тіні чи кутів вікон: без перезавантаження Hyprland
function apple_glass()
    read_options()
    -- Ігровий режим лишається, поки його не вимкнуть. Тоді Hyprland перечитає все, зокрема нові значення
    if hl.get_config("animations:enabled") == false then return end
    hl.config({ decoration = glass_config(), render = refraction_config(), misc = lock_config() })
    dock_rule()
end

do
    local reduce_motion = option("reduceMotion") == "true"
    hl.config({
        general = {
            col = { active_border = "rgba(ffffff2e)", inactive_border = "rgba(ffffff14)" },
        },
        decoration = {
            rounding_power = 2.4,
            dim_inactive = false,
        },
    })
    hl.config({ decoration = glass_config(), render = refraction_config(), misc = lock_config() })

    -- Скло прозоріше за типовий поріг 0.79, тож без цього фон під ним не розмивався б.
    -- Поріг вищий за прозорість тіней (до 0.3), щоб не розмивати навколо панелей.
    for _, namespace in ipairs({ "quickshell:.*", "quickshell:popup", "quickshell:mediaControls" }) do
        -- З назвою правило лишається на своєму місці, коли файл читають ще раз, і не перекриває dock_rule
        hl.layer_rule({ name = "glass " .. namespace, match = { namespace = namespace }, ignore_alpha = 0.35 })
    end
    dock_rule() -- Після загального правила, бо діє останнє
    -- Скло всюди показує те, що справді під ним, а не готове розмиття шпалер (xray).
    -- Для вікон це треба казати явно: new_optimizations бере шпалери для всіх вікон у плитці
    hl.layer_rule({ match = { namespace = ".*" }, xray = false })
    hl.window_rule({ match = { class = ".*" }, xray = false })
    hl.layer_rule({ match = { namespace = "quickshell:overlay" }, ignore_alpha = 0.45 })
    hl.layer_rule({ match = { namespace = "quickshell:session" }, ignore_alpha = 0 })
    -- Усі програми на весь екран: розмиті шпалери, вікон не видно
    hl.layer_rule({ match = { namespace = "quickshell:launchpad" }, ignore_alpha = 0, xray = true, animation = "fade" })
    -- Перехід між світлою і темною темою (ThemeFade.qml): знімок екрана з'являється одразу
    hl.layer_rule({ match = { namespace = "quickshell:themeFade" }, no_anim = true })
    -- Знімок вікна, що згортається в Dock (Minimize.qml)
    hl.layer_rule({ match = { namespace = "quickshell:minimize" }, no_anim = true })
    -- Меню має власний рух: витікає з кнопки
    hl.layer_rule({ match = { namespace = "quickshell:menu" }, no_anim = true })
    -- Вибір області для скріншота й перехід між темами показують екран як є
    for _, name in ipairs({ "regionSelector", "screenshot", "themeFade" }) do
        hl.layer_rule({ match = { namespace = "quickshell:" .. name }, blur = false })
    end
    -- Звичайні вікна: правило стоїть першим, щоб наступні могли його уточнити
    if option("windowBlur") == "true" then
        hl.window_rule({ match = { class = ".+" }, no_blur = false })
        hl.window_rule({ match = { class = terminal_class }, no_blur = true })
    end

    -- Скляні вікна Qt-програм (прозорість задає apple_kvantum.py).
    if option("glass") ~= "solid" then
        hl.window_rule({ match = { class = "^(org\\.freedesktop\\.impl\\.portal\\.desktop\\.kde|org\\.kde\\..*|kcm_.*|systemsettings|kvantummanager|pavucontrol-qt)$" }, no_blur = false })
    end

    -- Вікно налаштувань: скляна лише бічна панель, сторінка непрозора
    if option("glass") ~= "solid" then
        hl.window_rule({ match = { title = "^Vidblysk Settings$" }, no_blur = false })
        -- HyprFM: прозорі бічна панель і меню, рівень бере з ui.json оболонки
        hl.window_rule({ match = { class = "^hyprfm$" }, no_blur = false })
    end

    -- Рух без відскоку. Найголовніше «Анімації» вимкнено, потім «Зменшити рух», потім решта параметрів
    local enabled = option("animations") ~= "false" and option("windowAnimations") ~= "false"
    local pace = math.max(0.1, number("windowSpeed", 100) / 100)
    hl.curve("apple", { type = "bezier", points = { { 0.25, 1 }, { 0.35, 1 } } })
    local function animation(leaf, speed, style)
        if reduce_motion then
            speed, style = 0.8, (leaf:find("workspace") or leaf:find("Workspace")) and "fade" or nil
        else
            speed = speed / pace
        end
        hl.animation({ leaf = leaf, enabled = true, speed = speed, bezier = "apple", style = style })
    end
    local window_style, panel_style = option("windowStyle") or "popin", option("panelStyle") or "auto"
    if window_style == "flow" and not reduce_motion then
        -- Як крапля: з малого, пружиною. Числа ті самі, що в SGlassMorph.qml. Шийки зі скла Hyprland вікнам програм не малює
        local bounce = number("springBounce", 100) / 100
        local function spring(name, leaf, style, response, damping)
            local w = 2 * math.pi * pace / response
            hl.curve(name, { type = "spring", mass = 1, stiffness = w * w, damping = 2 * w * math.max(0.15, 1 - (1 - damping) * bounce) })
            hl.animation({ leaf = leaf, enabled = true, speed = 4 / pace, spring = name, style = style })
        end
        spring("flowIn", "windowsIn", "popin 20%", 0.36, 0.76)
        spring("flowOut", "windowsOut", "popin 20%", 0.3, 0.98)
    elseif window_style == "fade" then
        -- Такого стилю у вікон немає: без руху лишається сама зміна прозорості
        for _, leaf in ipairs({ "windowsIn", "windowsOut" }) do
            hl.animation({ leaf = leaf, enabled = false, speed = 1, bezier = "apple" })
        end
    else
        animation("windowsIn", 3, window_style == "slide" and "slide" or "popin 92%")
        animation("windowsOut", 2, window_style == "slide" and "slide" or "popin 95%")
    end
    animation("windowsMove", 3.5, reduce_motion and nil or "slide")
    animation("layersIn", 2.6, "popin 96%")
    animation("layersOut", 1.8, "popin 97%")
    animation("fadeLayersIn", 1.4)
    animation("fadeLayersOut", 1.6)
    animation("workspaces", 4.5, option("workspaceStyle") or "slide")
    -- Решту описано в hyprland/general.lua, тут лише швидкість
    if reduce_motion or pace ~= 1 then
        animation("fadeIn", 3)
        animation("fadeOut", 2)
        animation("border", 10)
        animation("specialWorkspaceIn", 2.8, "slidevert")
        animation("specialWorkspaceOut", 1.2, "slidevert")
    end

    -- Поява панелей. Типово кожна має свою, задану в hyprland/rules.lua. Окремий вид панелей може мати власний стиль.
    -- flow малює сама оболонка (PanelFlow.qml), тож Hyprland їй не заважає
    if reduce_motion then panel_style = "fade" end
    local styles = { popin = "popin 90%", slide = "slide", fade = "fade" }
    local kinds = {
        sidebarStyle = { "sidebarLeft", "sidebarRight" }, playerStyle = { "mediaControls" }, popupStyle = { "popup" },
        notificationStyle = { "notificationPopup" }, osdStyle = { "onScreenDisplay" }, searchStyle = { "overview" },
        sheetStyle = { "wallpaperSelector", "cheatsheet" }, keyboardStyle = { "osk" }, screenStyle = { "launchpad", "session" },
    }
    -- Ці мають власний рух, загальний стиль Hyprland їх не змінює
    local own_way = { overview = true, launchpad = true, session = true }
    for key, names in pairs(kinds) do
        local own = option(key) or "general"
        if reduce_motion then own = "general" end
        local style = own == "general" and panel_style or own
        for _, name in ipairs(names) do
            local match = { namespace = "quickshell:" .. name }
            if style == "flow" then
                hl.layer_rule({ match = match, no_anim = true })
                -- Повноекранні розмивають фон за будь-якої прозорості: крапля, що тане, лишала б розмиту пляму
                if key == "screenStyle" then hl.layer_rule({ match = match, ignore_alpha = 0.2 }) end
            elseif styles[style] and not (own == "general" and own_way[name]) then
                hl.layer_rule({ match = match, no_anim = false, animation = styles[style] })
            end
        end
    end
    if styles[panel_style] then
        for _, name in ipairs({ "bar", "verticalBar", "dock", "reloadPopup" }) do
            hl.layer_rule({ match = { namespace = "quickshell:" .. name }, animation = styles[panel_style] })
        end
    end

    -- Не через animations.enabled: за ним оболонка впізнає ігровий режим
    if not enabled then
        for _, leaf in ipairs({ "global", "windowsIn", "windowsOut", "windowsMove", "fadeIn", "fadeOut", "border", "layersIn", "layersOut",
                                "fadeLayersIn", "fadeLayersOut", "workspaces", "specialWorkspaceIn", "specialWorkspaceOut", "zoomFactor" }) do
            hl.animation({ leaf = leaf, enabled = false, speed = 1, bezier = "apple" })
        end
    end
end

hl.window_rule({ match = { title = "^(System monitor|Моніторинг системи)$" }, float = true, center = true })

-- Термінал: hyprland/rules.lua вимикає розмиття всіх вікон, тут воно повертається лише для терміналів.
local terminal = config:match('"terminal"%s*:%s*(%b{})') or ""
local lens = refraction_config().use_shader_blur_blend and terminal:match('"refraction"%s*:%s*true') ~= nil
if lens or not terminal:match('"blur"%s*:%s*false') then
    -- rounding_power 2.41 — знак для glass/refraction.glsl: лише розмиття, без заломлення
    hl.window_rule({ match = { class = terminal_class }, no_blur = false, rounding_power = lens and 2.4 or 2.41 })
end
