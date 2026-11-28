#!/usr/bin/env bash
# Дає Hyprland шейдер із заломленням (refraction.glsl). Запускає apple.lua після старту Hyprland,
# а оболонка — після зміни повзунків «Сила розмиття», «Заломлення» та «Блік на краю».
# Основа береться із заголовків встановленої версії, тому після оновлення шейдер збирається заново.
# Помилка в шейдері дає білий екран, тож спершу його перевіряє glslangValidator. Не зійшлося — лишається звичайне розмиття.
set -euo pipefail
fail() { echo "Заломлення скла не застосовано: $1" >&2; exit 1; }
here=$(dirname "$(realpath "$0")")
include=/usr/include/hyprland/src
out=${XDG_RUNTIME_DIR:?}/hypr-glass-${HYPRLAND_INSTANCE_SIGNATURE:?}
command -v glslangValidator >/dev/null || fail "немає glslangValidator (пакунок glslang)"
commit=$(hyprctl version | grep -oE '[0-9a-f]{40}' | head -1) || true
[ -n "$commit" ] && grep -q "$commit" "$include/version.h" || fail "Hyprland оновлено, потрібен перезапуск сеансу"

mkdir -p "$out"
python3 - "$include/render/shaders" "$here/refraction.glsl" "$out/surface.frag" <<'PY' || fail "шейдер не підходить до цієї версії Hyprland"
import json, os, pathlib, re, subprocess, sys
shaders, lens, out = map(pathlib.Path, sys.argv[1:])

def stock(name):
    text = (shaders / f"{name}.inc").read_text()
    return text[text.index('R"#(') + 4:text.rindex(')#"')]

try: options = json.loads(pathlib.Path(os.environ.get("XDG_CONFIG_HOME", os.path.expanduser("~/.config")), "illogical-impulse/config.json").read_text())["appearance"]["apple"]
except (OSError, ValueError, KeyError): options = {}
glass = lens.read_text()
# The stronger the blur, the more it hides the lens, so the lens follows it. 1 at 40%
kit = options.get("kit", {})
values = {
    "BLUR": max(0, options.get("blurStrength", 100) / 40) ** 0.5,
    "BEND": max(0, kit.get("glassBend", 100)) / 100,
    "GLOW": max(0, kit.get("glassRim", 100)) / 100 if options.get("specular", True) else 0,
}
for name, value in values.items():
    glass, found = re.subn(rf"(const float {name} +=) 1\.0;", lambda m: f"{m[1]} {value:.3f};", glass)
    if not found: sys.exit(f"немає {name} у refraction.glsl")

source, sampled = re.subn(r"texture\(blurredBG, blurUV\)", "glassBackdrop(blurUV, pixColor.a)", stock("surface.frag"))
source, placed = re.subn(r"^void main\(\)", lambda m: glass + m[0], source, count=1, flags=re.M)
if not sampled or not placed: sys.exit("surface.frag змінився")

def expand(text, defines): # The validator does not follow #include by itself
    return re.sub(r'^[ \t]*#include "(.+?)"', lambda m: defines if m[1] == "defines.h" else expand(stock(m[1]), defines), text, flags=re.M)

# Variants that Hyprland builds
for features in ("", "DISCARD", "ROUNDING", "DISCARD ROUNDING", "DISCARD ROUNDING CM", "DISCARD ROUNDING CM TINT MIRROR"):
    for blur in ("", " BLUR"):
        on = {"RGBA", *(features + blur).split()}
        names = set(re.findall(r"\bUSE_(\w+)", expand(source, stock("defines.h"))))
        defines = re.sub(r"^#define USE_.*\n", "", stock("defines.h"), flags=re.M) + "".join(f"\n#define USE_{n} {int(n in on)}" for n in sorted(names))
        run = subprocess.run(["glslangValidator", "--stdin", "-S", "frag"], input=expand(source, defines), capture_output=True, text=True)
        if run.returncode: sys.exit(f"{' '.join(sorted(on))}:\n{run.stdout[:800]}")
out.write_text(source)
PY
hyprctl reloadshaders "$out"
