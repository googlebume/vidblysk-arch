hl.bind("CTRL+SUPER+Slash", hl.dsp.exec_cmd("xdg-open ~/.config/illogical-impulse/config.json"), {description = "Edit shell config"})
hl.bind("CTRL+SUPER+ALT+Slash", hl.dsp.exec_cmd("xdg-open ~/.config/hypr/custom/keybinds.lua"), {description = "Edit user keybinds"})

-- Не відкривати пошук на відпусканні Super, якщо поки він був затиснутий натиснули ще щось
-- (Super+Enter тощо). Це незлитий PR end-4 #3737; прибрати, коли потрапить у dots.
local superKeycodes = { [125] = true, [126] = true, [133] = true, [134] = true } -- Super_L/R (evdev і xkb)
local superHeld = 0
hl.on("input.keyboard.key", function(keycode, _, pressed)
    if superKeycodes[keycode] then
        superHeld = math.max(0, superHeld + (pressed and 1 or -1))
        return
    end
    if not pressed or superHeld == 0 then return end
    hl.dispatch(hl.dsp.global("quickshell:searchToggleReleaseInterrupt"))
end)
for _, button in ipairs({ ":272", ":273", ":274", ":275", ":276", ":277", "_up", "_down" }) do
    hl.bind("SUPER + mouse" .. button, hl.dsp.global("quickshell:searchToggleReleaseInterrupt"), { non_consuming = true })
end
