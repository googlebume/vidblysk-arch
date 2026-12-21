#!/usr/bin/env python3
"""Draws the diagrams of README.md and README.en.md: ./assets/readme/diagrams.py
Every picture comes in two languages and for the light and the dark theme of GitHub."""
import re
from html import escape
from pathlib import Path

HERE = Path(__file__).parent
II = HERE.parents[1] / "home/.config/quickshell/ii"
PAGES = len(re.findall(r"\bfile: \"", (II / "modules/settings/SettingsNav.qml").read_text()))
ROWS = sum(len(re.findall(r"^\s*(?:Settings(?:Switch|Slider|Number|Choice|Picker|Field)|Ctrl(?:Switch|Slider))\s*\{", f.read_text(), re.M))
           for f in (II / "modules/settings").glob("*.qml"))
SURFACES = len(re.findall(r"property int \w+:", re.search(r"property JsonObject surfaces: JsonObject \{(.*?)\}", (II / "modules/common/Config.qml").read_text(), re.S)[1]))

THEMES = {
    "light": dict(card="#f5f5f7", edge="#d2d2d7", text="#1d1d1f", soft="#6e6e73", blue="#0066cc", purple="#8944ab", green="#248a3d", chip="#ffffff"),
    "dark": dict(card="#1c1c1e", edge="#3a3a3c", text="#f5f5f7", soft="#a1a1a6", blue="#4da3ff", purple="#da8fff", green="#5fd97c", chip="#2c2c2e"),
}
FONT = "-apple-system, 'SF Pro Text', Inter, 'Segoe UI', 'Noto Sans', Helvetica, Arial, sans-serif"
MONO = "ui-monospace, 'SF Mono', 'JetBrains Mono', Consolas, monospace"


class Picture:
    def __init__(self, height, theme, title):
        self.c, self.height, self.title, self.parts = THEMES[theme], height, title, []

    def card(self, x, y, w, h, tint=None):
        self.parts.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="16" fill="{self.c["card"]}" stroke="{self.c[tint or "edge"]}" stroke-width="{1.5 if tint else 1}"/>')

    def text(self, x, y, text, size=14, color="text", weight=400, anchor="start", mono=False):
        self.parts.append(f'<text x="{x}" y="{y}" font-family="{MONO if mono else FONT}" font-size="{size}" font-weight="{weight}" fill="{self.c[color]}" text-anchor="{anchor}">{escape(text)}</text>')

    def chip(self, x, y, w, text, color):
        self.parts.append(f'<rect x="{x}" y="{y}" width="{w}" height="28" rx="8" fill="{self.c["chip"]}" stroke="{self.c["edge"]}"/>')
        self.text(x + w / 2, y + 19, text, 13, color, 600, "middle", True)

    def arrow(self, path, tip, color):
        x, y = tip
        self.parts.append(f'<path d="{path}" fill="none" stroke="{self.c[color]}" stroke-width="2" stroke-linecap="round"/>'
                          f'<path d="M{x - 8} {y - 6} L{x} {y} L{x - 8} {y + 6}" fill="none" stroke="{self.c[color]}" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/>')

    def save(self, name):
        (HERE / name).write_text(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 960 {self.height}" role="img" aria-label="{escape(self.title)}">\n' + "\n".join(self.parts) + "\n</svg>\n")


def numbers(p, t):
    for i, (value, label) in enumerate(zip((PAGES, ROWS, SURFACES, 2), t["numbers"])):
        x = 1 + i * 242
        p.card(x, 1, 232, 108)
        p.text(x + 116, 56, str(value), 40, ("blue", "purple", "green", "blue")[i], 700, "middle")
        p.text(x + 116, 86, label, 14, "soft", 400, "middle")


def settings(p, t):
    p.card(1, 101, 220, 120, "blue")
    p.text(111, 150, t["window"], 17, "text", 600, "middle")
    p.text(111, 178, "Super + I", 14, "soft", 400, "middle", True)
    for i, (store, color, (name, what)) in enumerate(zip(("config.json", "custom/settings.lua", t["direct"]), ("blue", "purple", "green"), t["targets"])):
        y = 1 + i * 110
        middle = y + 50
        p.arrow(f"M221 161 C262 161 262 {middle} 306 {middle}", (306, middle), color)
        p.chip(314, middle - 14, 190, store, color)
        p.arrow(f"M504 {middle} H548", (548, middle), color)
        p.card(556, y, 403, 100)
        p.text(576, y + 42, name, 17, "text", 600)
        p.text(576, y + 68, what, 14, "soft")


def repository(p, t):
    for i, (title, lines) in enumerate(t["places"]):
        x = 1 + i * 359
        p.card(x, 1, 240, 168, "blue" if i == 1 else None)
        p.text(x + 120, 40, title, 17, "text", 600, "middle")
        for n, line in enumerate(lines):
            p.text(x + 120, 74 + n * 26, line, 14, "soft", 400, "middle")
    for x, command, color in ((241, "sync.sh", "purple"), (600, "install.sh", "green")):
        p.text(x + 58, 72, command, 13, color, 600, "middle", True)
        p.arrow(f"M{x + 10} 88 H{x + 108}", (x + 108, 88), color)


TEXTS = {
    "uk": {
        "numbers": ("сторінок налаштувань", "параметрів усього", "панелей зі своїм склом", "мови інтерфейсу"),
        "window": "Вікно налаштувань", "direct": "служби системи",
        "targets": (("Оболонка", "Dock, смуга меню, панелі, прозорість, анімації"), ("Hyprland", "Миша, тачпад, клавіатура, відступи, жести"), ("Пристрої", "Звук, мікрофон, камера, екран, живлення, мережа")),
        "places": (("Ваш комп'ютер", ("~/.config і скрипти", "файли /etc", "список програм")), ("Репозиторій", ("без паролів і токенів:", "sync.sh зупиниться,", "якщо їх знайде")), ("Новий комп'ютер", ("програми, /etc, служби,", "домашня папка; старі", "файли йдуть у резерв"))),
        "titles": ("Оболонка в числах", "Куди записуються налаштування", "Як система потрапляє в репозиторій і назад"),
    },
    "en": {
        "numbers": ("settings pages", "settings in total", "panels with own glass", "interface languages"),
        "window": "Settings window", "direct": "system services",
        "targets": (("Shell", "Dock, menu bar, panels, transparency, animations"), ("Hyprland", "Mouse, touchpad, keyboard, gaps, gestures"), ("Devices", "Sound, microphone, camera, display, power, network")),
        "places": (("Your computer", ("~/.config and scripts", "files in /etc", "list of packages")), ("Repository", ("no passwords or tokens:", "sync.sh stops", "if it finds any")), ("New computer", ("packages, /etc, services,", "home folder; old files", "are kept as a backup"))),
        "titles": ("The shell in numbers", "Where the settings are stored", "How the system gets into the repository and back"),
    },
}

for lang, t in TEXTS.items():
    for theme in THEMES:
        for (name, height, draw), title in zip((("numbers", 110, numbers), ("settings", 322, settings), ("repository", 170, repository)), t["titles"]):
            picture = Picture(height, theme, title)
            draw(picture, t)
            picture.save(f"{name}-{lang}-{theme}.svg")
