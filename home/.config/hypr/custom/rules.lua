-- Свої правила вікон (перенесено з custom/rules.conf)

-- Tearing для ігор Steam (менша затримка вводу)
hl.window_rule({match = {class = "^(steam_app).*"}, immediate = true})
-- Scrap Mechanic: immediate + повний екран
hl.window_rule({match = {class = "^(ScrapMechanic.exe)$"}, immediate = true})
hl.window_rule({match = {class = "^(ScrapMechanic.exe)$"}, fullscreen = true})

-- Apple-дизайн (Super+I → «Дизайн»)
require("custom.apple")
