.pragma library
// Words of the kit in English, for every language of the shell but Ukrainian. Only of the components the shell uses
const words = {
    " з ": " of ", "%1 з %2": "%1 of %2", ", вибрати місяць і рік": ", select a month and a year", ", сьогодні": ", today", ", число": ", number",
    "B, синій": "B, blue", "B, яскравість": "B, brightness", "Caps Lock увімкнено": "Caps Lock is on", "G, зелений": "G, green", "H, відтінок": "H, hue",
    "K, рівень сірого": "K, gray level", "R, червоний": "R, red", "S, насиченість": "S, saturation", "α, непрозорість": "α, opacity",
    "Введіть ціле число": "Enter a whole number", "Введіть число": "Enter a number", "Ввести": "Enter", "Вибрати все": "Select all", "Вирізати": "Cut",
    "Вкладки": "Tabs", "Враховувати регістр": "Match case", "Вставити": "Paste", "Відтінок %1°, насиченість %2%": "Hue %1°, saturation %2%",
    "Година": "Hour", "Готово": "Done", "Далі": "Next", "День": "Day", "Завантаження": "Loading", "Зайвих символів: %1": "Extra characters: %1",
    "Заміна": "Replacement", "Замінити": "Replace", "Замінити на": "Replace with", "Заповніть це поле": "Enter a value in this field", "Зберегти колір": "Save color",
    "Збережений колір ": "Saved color ", "Знайти": "Find", "Календар": "Calendar", "Коло кольорів": "Color wheel", "Колір": "Color", "Колір у hex": "Hex color",
    "Меню": "Menu", "Модель кольору": "Color model", "Місяць": "Month", "Надіслати": "Send", "Наступний збіг": "Next match", "Наступний місяць": "Next month",
    "Не більше ніж %1": "No more than %1", "Не вибрано": "Not selected", "Не менше ніж %1": "No less than %1", "Немає": "None",
    "Немає результатів": "No results", "Немає результатів для «%1»": "No results for “%1”", "Неправильне значення": "The value is not correct", "Очистити": "Clear",
    "Перебіг": "Progress", "Перевірте написання або спробуйте інший запит.": "Make sure that the spelling is correct, or enter a different word.", "Перевірено": "Checked", "Перейти": "Go",
    "Повзунки": "Sliders", "Повторити": "Redo", "Подробиці": "Details", "Показати пароль": "Show password", "Половина дня": "AM or PM", "Помилка": "Error",
    "Попередній збіг": "Previous match", "Попередній місяць": "Previous month", "Приєднатися": "Join", "Прокрутка": "Scroll bar", "Піпетка": "Color sampler",
    "Піпетка недоступна: немає зображення вікна": "The color sampler is not available: no picture of the window",
    "Піпетка, лише в цьому вікні": "Color sampler, only in this window", "Рік": "Year", "Скасувати": "Undo", "Скопіювати": "Copy", "Спектр": "Spectrum",
    "Спосіб вибору": "Selection method", "Сторінка ": "Page ", "Сховати пароль": "Hide password", "Сьогодні": "Today", "Сірий": "Gray", "Сітка": "Grid",
    "Сітка кольорів": "Color grid", "Усі": "All", "Хвилина": "Minute", "Шукати": "Search", "Яскравість": "Brightness"
};
function english(text) { return words[text] ?? text; }
