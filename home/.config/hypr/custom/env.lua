-- Свої змінні оточення (перенесено з custom/env.conf)

hl.env("BROWSER", "google-chrome-stable")

-- Обгортка для `qs`, що прибирає змінні __QUICKSHELL_CRASH_* після краш-рестарту
-- (інакше кнопки бару запускають дублікати шелла). Див. ~/.config/hypr/custom/bin/qs
if os.getenv("QS_WRAPPER_IN_PATH") == nil then
    hl.env("PATH", HOME .. "/.config/hypr/custom/bin:" .. (os.getenv("PATH") or ""))
    hl.env("QS_WRAPPER_IN_PATH", "1")
end

-- Стиль кнопок і повзунків Qt-програм: ~/.config/quickshell/ii/qtstyle
hl.env("QT_PLUGIN_PATH", os.getenv("HOME") .. "/.local/lib/qt6/plugins")

-- Діалоги «Відкрити» і «Зберегти» в програмах Qt і GTK 3 теж від вибраного файлового менеджера, через портал
hl.env("PLASMA_INTEGRATION_USE_PORTAL", "1")
hl.env("GTK_USE_PORTAL", "1")
