-- Свої змінні оточення (перенесено з custom/env.conf)

hl.env("BROWSER", "google-chrome-stable")

-- Обгортка для `qs`, що прибирає змінні __QUICKSHELL_CRASH_* після краш-рестарту
-- (інакше кнопки бару запускають дублікати шелла). Див. ~/.config/hypr/custom/bin/qs
if os.getenv("QS_WRAPPER_IN_PATH") == nil then
    hl.env("PATH", HOME .. "/.config/hypr/custom/bin:" .. (os.getenv("PATH") or ""))
    hl.env("QS_WRAPPER_IN_PATH", "1")
end
