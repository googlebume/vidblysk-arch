-- Загальні налаштування (перенесено з custom/general.conf)

hl.config({
    input = {
        kb_layout = "us,ua",
        kb_options = "grp:alt_shift_toggle",
        sensitivity = 1.0,
    },
    misc = {
        -- Не перекидати на воркспейс вікна, яке просить уваги (Telegram, браузер під керуванням агента).
        -- Перемикання на вже відкриті програми робить ~/.local/bin/focus-launch
        focus_on_activate = false,
    },
    gestures = {
        -- Свайп 4 пальцями не зупиняється на сусідньому воркспейсі: що довше тягнеш, то далі гортає
        workspace_swipe_forever = true,
    },
})

-- 5 рядків за один клац колеса (типово 3, тому 5/3)
hl.device({
    name = "logitech-wireless-receiver-mouse",
    scroll_factor = 1.67,
})

-- Повноекранні ігри (content type "game") виводяться напряму, без композитингу:
-- менша затримка і менше роботи GPU/батареї. 2 = лише для ігор, щоб не ловити артефакти в інших програмах
hl.config({ render = { direct_scanout = 2 } })

-- Легше розмиття для вбудованої графіки Intel: 2 проходи замість 3, без xray
-- (xray змушує перемальовувати розмиття під плаваючими вікнами й шарами)
hl.config({ decoration = { blur = { passes = 2, xray = false } } })
