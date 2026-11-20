hl.bind("CTRL+SUPER+Slash", hl.dsp.exec_cmd("xdg-open ~/.config/illogical-impulse/config.json"), {description = "Edit shell config"})
hl.bind("CTRL+SUPER+ALT+Slash", hl.dsp.exec_cmd("xdg-open ~/.config/hypr/custom/keybinds.lua"), {description = "Edit user keybinds"})

-- Не відкривати пошук на відпусканні Super, якщо поки він був затиснутий натиснули ще щось
-- (Super+Enter тощо). Це незлитий PR end-4 #3737; прибрати, коли потрапить у dots.
local superKeycodes = { [125] = true, [126] = true, [133] = true, [134] = true } -- Super_L/R (evdev і xkb)
local superHeld = 0

-- Super і одразу «s…»: хто пише швидко, той натискає літеру раніше, ніж відпускає Super. Це початок пошуку, а не Super+S.
-- Тому прихований стіл відкривається, коли відпущено S, а Super ще затиснуто. Якщо першим відпущено Super, літера йде в пошук
local sKeycodes = { [31] = true, [39] = true } -- S (evdev і xkb)
local superFresh = 0 -- Не 0: Super щойно натиснуто
local pressedS -- "typed" або "shortcut", поки S після Super натиснуто
local function toggle_scratchpad() hl.dispatch(hl.dsp.workspace.toggle_special("special")) end
hl.unbind("SUPER + S")
hl.bind("SUPER + S", function() pressedS = superFresh > 0 and "typed" or "shortcut" end, { description = "Workspace: Toggle scratchpad" })

hl.on("input.keyboard.key", function(keycode, _, state)
    local pressed = state == 1 or state == true -- Число, а 0 в Lua теж істина
    if superKeycodes[keycode] then
        superHeld = math.max(0, superHeld + (pressed and 1 or -1))
        if pressed then
            superFresh = superFresh + 1
            hl.timer(function() superFresh = superFresh - 1 end, { timeout = 250, type = "oneshot" })
        elseif pressedS then
            if pressedS == "typed" then hl.dispatch(hl.dsp.global("quickshell:searchTypedS")) else toggle_scratchpad() end
            pressedS = nil
        end
        return
    end
    if not pressed and pressedS and sKeycodes[keycode] then
        pressedS = nil
        toggle_scratchpad()
    end
    if not pressed or superHeld == 0 then return end
    hl.dispatch(hl.dsp.global("quickshell:searchToggleReleaseInterrupt"))
end)
for _, button in ipairs({ ":272", ":273", ":274", ":275", ":276", ":277", "_up", "_down" }) do
    hl.bind("SUPER + mouse" .. button, hl.dsp.global("quickshell:searchToggleReleaseInterrupt"), { non_consuming = true })
end

-- Super + права кнопка тягне кут вікна з будь-якого місця, тож край міг вийти за екран, поки курсор ще посередині.
-- На час перетягування найбільший розмір вікна обмежено відстанню від протилежного кута до краю екрана.
-- Правило з тегом, а не set_prop: Hyprland 0.57 падає, коли max_size повертають через "unset".
local resized
hl.bind("SUPER + mouse:273", function()
    local window, cursor = hl.get_active_window(), hl.get_cursor_pos()
    local monitor = window and window.monitor
    if not (window and window.floating and cursor and monitor) then return end
    local reserved = monitor.reserved
    local function side(name, index) return type(reserved) == "table" and (reserved[name] or reserved[index]) or 0 end
    local turned = monitor.transform % 2 == 1
    local width = (turned and monitor.height or monitor.width) / monitor.scale
    local height = (turned and monitor.width or monitor.height) / monitor.scale
    local left, right = window.at.x, window.at.x + window.size.x
    local top, bottom = window.at.y, window.at.y + window.size.y
    local room_x = cursor.x < (left + right) / 2 and right - monitor.x - side("left", 1) or monitor.x + width - side("right", 3) - left
    local room_y = cursor.y < (top + bottom) / 2 and bottom - monitor.y - side("top", 2) or monitor.y + height - side("bottom", 4) - top
    resized = "address:" .. window.address
    -- Вікно, яке вже виходить за екран, не стискається саме
    hl.window_rule({ name = "resize-room", match = { tag = "resize-room" }, max_size = {
        math.floor(math.max(room_x, window.size.x)), math.floor(math.max(room_y, window.size.y)) } })
    hl.dispatch(hl.dsp.window.tag({ window = resized, tag = "+resize-room" }))
end, { non_consuming = true })
hl.bind("mouse:273", function()
    if not resized then return end
    if hl.get_window(resized) then hl.dispatch(hl.dsp.window.tag({ window = resized, tag = "-resize-room" })) end
    resized = nil
end, { release = true, ignore_mods = true, non_consuming = true })
