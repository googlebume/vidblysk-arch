#!/usr/bin/env python3
"""Gives Qt/KDE and GTK apps the look of the shell. Run by shell.qml with one JSON argument:
{"dark": bool, "font": str, "accent": str, "glass": opacity of windows 0..1, "specular": bool, "refraction": bool, "contrast": bool, "motion": bool,
"controls": bool, window buttons, "corners": 1 is the usual radius,
"palette": {m3 role: "#rrggbb"}, "other": the palette of the other theme}
Open apps follow: Qt through qtstyle/appleglass.cpp, GTK 3 through the name of its theme, GTK 4 between light and dark."""
import colorsys, configparser, fcntl, hashlib, json, os, re, select, shutil, subprocess, sys, time
from pathlib import Path

sys.dont_write_bytecode = True
import apple_kvantum
from apple_kvantum import mix

env = os.environ.get
HOME = Path.home()
CONFIG = Path(env("XDG_CONFIG_HOME") or HOME / ".config")
DATA = Path(env("XDG_DATA_HOME") or HOME / ".local/share")
STATE = Path(env("XDG_STATE_HOME") or HOME / ".local/state") / "quickshell/user/generated/apple_apps.json"
BEGIN, END = "/* apple-mode begin */", "/* apple-mode end */"
DOLPHIN_UI, DOLPHIN_STATE = DATA / "kxmlgui5/dolphin/dolphinui.rc", STATE.parents[3] / "dolphinstaterc"
DOLPHIN_DONE = STATE.with_name("apple_dolphin")  # Not empty once the layout below was written
# Like Finder: back and forward, the path, view modes, actions, search
DOLPHIN_TOOLBAR = ["go_back", "go_forward", "-", "url_navigators", "-", "icons", "compact", "details", "columns", "-",
                   "create_dir", "show_hidden_files", "split_view", "-", "toggle_search", "hamburger_menu"]
# QMainWindow::saveState with Places on the left and the other panels hidden
DOLPHIN_PANELS = "AAAA/wAAAAD9AAAAAwAAAAAAAAC0AAAEJ/wCAAAAAvsAAAAWAGYAbwBsAGQAZQByAHMARABvAGMAawAAAAAsAAACAAAAAEQA////+wAAABQAcABsAGEAYwBlAHMARABvAGMAawEAAAIzAAACIAAAAFAA////AAAAAQAAALQAAAQn/AIAAAAB+wAAABAAaQBuAGYAbwBEAG8AYwBrAAAAACwAAAQnAAABBQD///8AAAADAAAHdAAAACr8AQAAAAH7AAAAGAB0AGUAcgBtAGkAbgBhAGwARABvAGMAawAAAAAAAAAHdAAAAooAB///AAAF/gAABCcAAAAEAAAABAAAAAgAAAAI/AAAAAEAAAACAAAAAQAAABYAbQBhAGkAbgBUAG8AbwBsAEIAYQByAQAAAAD/////AAAAAAAAAAA="
IFACE = "org.gnome.desktop.interface"


STYLE = STATE.with_name("apple_style.json")  # Read by qtstyle/appleglass.cpp
PLUGINS = HOME / ".local/lib/qt6/plugins"  # Where qtstyle/build.sh installs it

GLASS_APPS = "dolphin,kdialog,xdg-desktop-portal-kde"  # Their lists are glass as well


def run(*cmd):
    return subprocess.run(cmd, capture_output=True, text=True).stdout.strip()


def ini(path):
    c = configparser.RawConfigParser(strict=False, delimiters=("=",), comment_prefixes=("#",))
    c.optionxform = str
    if path.exists():
        c.read(path, encoding="utf-8")
    return c


def write(path, text):
    path.parent.mkdir(parents=True, exist_ok=True)
    path = path.resolve()  # Keep symlinks
    tmp = path.with_name(path.name + ".apple-tmp")
    tmp.write_text(text, encoding="utf-8")
    tmp.replace(path)


def set_ini(values):  # {(file, group, key): value or None to delete}
    files = {file: ini(CONFIG / file) for file, _, _ in values}
    for (file, group, key), value in values.items():
        if files[file].get(group, key, fallback=None) == value:
            continue  # Starting kwriteconfig6 for every key takes most of the time of a theme switch
        if file in ("qt6ct/qt6ct.conf", "Kvantum/kvantum.kvconfig"):  # QSettings format, kwriteconfig would escape it differently
            path = CONFIG / file
            c = files[file]
            if not c.has_section(group):
                c.add_section(group)
            if value is None:
                c.remove_option(group, key)
            else:
                c.set(group, key, value)
            lines = []
            for section in c.sections():
                lines += [f"[{section}]", *(f"{k}={v}" for k, v in c.items(section)), ""]
            write(path, "\n".join(lines))
        else:
            tail = ["--delete", ""] if value is None else ["--", value]
            run("kwriteconfig6", "--file", str(CONFIG / file), "--group", group, "--key", key, *tail)


def strip_gtk(path):
    text = path.read_text(encoding="utf-8") if path.exists() else ""
    return re.sub(re.escape(BEGIN) + ".*?" + re.escape(END) + r"\n?", "", text, flags=re.S).rstrip() + "\n"


def nearest_icons(color):
    """Folder icons come in ready colors only"""
    hue, _, saturation = colorsys.rgb_to_hls(*(int(color[i:i + 2], 16) / 255 for i in (1, 3, 5)))
    if saturation < .15:
        return "grey"
    hues = {"pink": .96, "yellow": .13, "green": .37, "blue": .58, "purple": .78}
    return min(hues, key=lambda name: min(abs(hue - hues[name]), 1 - abs(hue - hues[name])))


def rgb(color):
    return ",".join(str(int(color[i:i + 2], 16)) for i in (1, 3, 5))


def kde_scheme(name, p, dark):
    text, dim, accent = p["onSurface"], p["outline"], p["primary"]
    window, view = p["background"], p["surfaceContainerLow"] if not dark else "#1a1a1c"
    button = p["surfaceContainerHigh"] if dark else "#ffffff"

    def group(title, bg, alt, fg=text, inactive=dim, link=accent):
        return f"""[Colors:{title}]
BackgroundNormal={rgb(bg)}
BackgroundAlternate={rgb(alt)}
DecorationFocus={rgb(accent)}
DecorationHover={rgb(accent)}
ForegroundActive={rgb(link)}
ForegroundInactive={rgb(inactive)}
ForegroundLink={rgb(link)}
ForegroundNegative={rgb(p['error'])}
ForegroundNeutral={rgb('#ff9f0a' if dark else '#b25000')}
ForegroundNormal={rgb(fg)}
ForegroundPositive={rgb(p['success'])}
ForegroundVisited={rgb('#bf5af2' if dark else '#8944ab')}
"""
    on = p["onPrimary"]
    return "\n".join([
        """[ColorEffects:Disabled]
ColorEffect=0
ContrastAmount=0.65
ContrastEffect=1
IntensityAmount=0.1
IntensityEffect=2

[ColorEffects:Inactive]
ChangeSelectionColor=false
ColorEffect=0
ContrastEffect=0
Enable=false
IntensityEffect=0
""",
        group("Window", window, p["surfaceContainer"]),
        group("View", view, mix(text, view, 0.04)),
        group("Button", button, p["secondaryContainer"]),
        group("Header", window, window),
        group("Complementary", window, p["surfaceContainer"]),
        group("Tooltip", p["surfaceContainerHigh"], p["surfaceContainer"]),
        group("Selection", accent, accent, on, mix(on, accent, 0.8), on),
        f"[General]\nColorScheme={name}\nName={name}\n",
        "[KDE]\ncontrast=4\n",
        f"[WM]\nactiveBackground={rgb(window)}\nactiveBlend={rgb(text)}\nactiveForeground={rgb(text)}\n"
        f"inactiveBackground={rgb(window)}\ninactiveBlend={rgb(dim)}\ninactiveForeground={rgb(dim)}\n",
    ])


def portal_colors(p, glass):
    """The "Open with" window of the KDE portal is QML, Kvantum doesn't draw its background, only its colors do."""
    window, clear = p["background"], glass < 1
    # The window adds this color to what is behind without multiplying it by its alpha
    tinted = ",".join(str(round(int(window[i:i + 2], 16) * glass)) for i in (1, 3, 5)) + f",{round(glass * 255)}"
    return {
        ("xdg-desktop-portal-kderc", "Colors:Window", "BackgroundNormal"): tinted if clear else None,
        ("xdg-desktop-portal-kderc", "Colors:Header", "BackgroundNormal"): rgb(window) + ",0" if clear else None,
        ("xdg-desktop-portal-kderc", "Colors:View", "BackgroundNormal"): rgb(window) + ",0" if clear else None,
        # The selected row is a light tint of the accent, as in Kvantum
        ("xdg-desktop-portal-kderc", "Colors:Selection", "ForegroundNormal"): rgb(p["onSurface"]),
    }


def qt6ct_palette(p, dark):
    text, window, accent = p["onSurface"], p["background"], p["primary"]
    view = "#1a1a1c" if dark else p["surfaceContainerLow"]
    button = p["surfaceContainerHigh"] if dark else "#ffffff"
    # WindowText Button Light Midlight Dark Mid Text BrightText ButtonText Base Window Shadow Highlight
    # HighlightedText Link LinkVisited AlternateBase NoRole ToolTipBase ToolTipText PlaceholderText Accent
    roles = [text, button, mix("#ffffff", button, .2), mix("#ffffff", button, .1), mix("#000000", button, .4),
             mix("#000000", button, .2), text, "#ffffff", text, view, window, "#000000", accent, p["onPrimary"], accent,
             "#bf5af2" if dark else "#8944ab", mix(text, view, .04), window, p["surfaceContainerHigh"], text, p["outline"], accent]
    off = list(roles)
    for i in (0, 6, 8, 13):
        off[i] = mix(text, window, .4)
    line = lambda colors: ", ".join("#ff" + c[1:] for c in colors)
    return f"[ColorScheme]\nactive_colors={line(roles)}\ndisabled_colors={line(off)}\ninactive_colors={line(roles)}\n"


def gtk_colors(p, dark, menu, contrast, gtk4):
    view = "#1a1a1c" if dark else "#ffffff"
    colors = {
        "accent_color": p["primary"], "accent_bg_color": p["primary"], "accent_fg_color": p["onPrimary"],
        "destructive_color": p["error"], "destructive_bg_color": p["error"], "destructive_fg_color": "#ffffff",
        "success_color": p["success"], "success_bg_color": p["success"], "success_fg_color": "#ffffff",
        "window_bg_color": p["background"], "headerbar_bg_color": p["background"], "headerbar_backdrop_color": p["background"],
        "card_bg_color": p["surfaceContainerLow"], "sidebar_bg_color": p["surfaceContainerLow"],
        "secondary_sidebar_bg_color": p["background"], "view_bg_color": view, "overview_bg_color": view,
        "popover_bg_color": p["surfaceContainer"], "dialog_bg_color": p["surfaceContainer"],
        "sidebar_border_color": p["outlineVariant"],
    }
    # The fills, the border and the ring of kit/Theme.qml
    ink = lambda usual, more: "rgba(%s, %s)" % (rgb(p["onSurface"]), more if contrast else usual)
    colors |= {
        "control_fill": ink(.12 if dark else .08, .17), "control_fill_hover": ink(.17 if dark else .12, .23),
        "control_fill_active": ink(.25 if dark else .2, .32), "control_border": ink(.2 if dark else .16, .75),
        "control_edge": ink(0, .75), "control_ring": "rgba(%s, %s)" % (rgb(p["primary"]), 1 if contrast else .65),
        "control_main": p["primary"], "control_danger": p["error"],
        "control_shade": "#ffffff" if dark else "#000000", "control_label2": ink(.66 if dark else .64, .85),
    }
    for name in ("window", "headerbar", "card", "sidebar", "secondary_sidebar", "view", "overview", "popover", "dialog"):
        colors[name + "_fg_color"] = p["onSurface"]
    if gtk4:
        hover = lambda a: "rgba(%s, %s)" % (rgb(p["primary"]), a)
        colors |= {
            "accent_hover_color": hover(.1), "accent_vibrant_hover_color": hover(.18), "accent_active_color": hover(.16),
            "accent_vibrant_active_color": hover(.26), "sidebar_row_active_bg_color": p["primary"],
            "sidebar_row_active_fg_color": p["onPrimary"], "secondary_sidebar_backdrop_color": p["background"],
            "thumbnail_bg_color": p["surfaceContainer"], "thumbnail_fg_color": p["onSurface"],
            "surface_container_highest": p["surfaceContainerHighest"], "surface_container_high": p["surfaceContainerHigh"],
            "on_surface_variant": p["onSurfaceVariant"], "surface_variant": p["surfaceVariant"], "outline": p["outline"],
        }
    css = "\n".join(f"@define-color {k} {v};" for k, v in colors.items()) + "\n"
    if gtk4:  # Apps without libadwaita read only the variables
        css += ":root {\n" + "".join(f"  --{k.replace('_', '-')}: {v};\n" for k, v in colors.items()) + "}\n"
    if menu < 1:  # Otherwise the menus of the theme stay as they are
        css += f"{GTK4_MENUS if gtk4 else GTK3_MENUS} {{ background-color: alpha(@popover_bg_color, {menu}); }}\n"
        css += "popover listview.view { background: none; }\n" if gtk4 else ""  # Drop-down lists
        if gtk4:  # GTK 4.24 tells Hyprland itself where to blur, and without this it says nowhere.
            # The opacity keeps GTK from reporting solid parts, such as the item under the pointer: Hyprland does not blur under them,
            # but the lens of custom/glass bends the background from there too, and a sharp frame would appear around the item
            css += "popover > contents { backdrop-filter: blur(24px); opacity: 0.999; }\n"
    return css


def gtk_common(corners):
    return GTK_COMMON.replace("@R@", f"{round(8 * corners)}px")


def gtk4_css(palettes, menu, corners, contrast):
    """Apps read this file once, but choose between the two halves whenever the theme changes."""
    now = next(iter(palettes))  # GTK before 4.20, as in Flatpak, skips @media and keeps these colors
    return gtk_colors(palettes[now], now, menu[now], contrast, True) + "".join(
        f"@media (prefers-color-scheme: {'dark' if dark else 'light'}) {{\n{gtk_colors(p, dark, menu[dark], contrast, True)}}}\n"
        for dark, p in palettes.items()) + gtk_common(corners) + GTK4 + dialogs(GTK4_BUTTONS, ":focus:focus-visible") + GTK4_DIALOGS.replace("@A@", f"{round(20 * corners) + 4}px")


def gtk3_theme(p, dark, menu, corners, contrast):
    """GTK 3 reads its own gtk.css once, but a theme again whenever its name changes. So the look is a theme with two names."""
    parent = Path("/usr/share/themes") / ("adw-gtk3-dark" if dark else "adw-gtk3")
    # A copy, because Flatpak apps have another /usr
    copy, original = DATA / "themes" / GTK3_NAMES[0] / parent.name, parent / "gtk-3.0/gtk.css"
    if original.exists() and (not (copy / "gtk.css").exists() or original.stat().st_mtime != (copy / "gtk.css").stat().st_mtime):
        shutil.copytree(original.parent, copy, dirs_exist_ok=True)
    css = f'@import url("../../{GTK3_NAMES[0]}/{parent.name}/gtk.css");\n{gtk_colors(p, dark, menu, contrast, False)}{gtk_common(corners)}{GTK3}{dialogs(GTK3_BUTTONS, ":focus")}{GTK3_DIALOGS}'
    now = run("gsettings", "get", IFACE, "gtk-theme").strip("'")
    current = DATA / "themes" / now / "gtk-3.0/gtk.css"
    if now in GTK3_NAMES and current.exists() and current.read_text(encoding="utf-8") == css:
        return now
    name = GTK3_NAMES[now == GTK3_NAMES[0]]
    theme = DATA / "themes" / name
    for file in ("gtk.css", "gtk-dark.css"):
        write(theme / "gtk-3.0" / file, css)
    write(theme / "index.theme", f"[Desktop Entry]\nType=X-GNOME-Metatheme\nName={name}\n\n[X-GNOME-Metatheme]\nGtkTheme={name}\n")
    link = theme / "gtk-4.0"  # For GTK 4 apps without libadwaita
    if link.is_symlink():
        link.unlink()
    if not link.exists():
        link.symlink_to(parent / "gtk-4.0")
    link = HOME / ".themes" / name  # Where GTK looks in Flatpak
    if (DATA / "flatpak").is_dir() and not link.exists():
        link.parent.mkdir(exist_ok=True)
        link.unlink(missing_ok=True)
        link.symlink_to(theme)
    return name


GTK3_NAMES = ("Vidblysk", "Vidblysk-2")


GTK3_MENUS = "menu, .menu, .context-menu, popover.background"
GTK4_MENUS = "popover > contents, popover > arrow"

# Same controls as in apple_kvantum.py. GTK 3 and 4 share the selectors unless noted. @R@ is the radius of a field
GTK_COMMON = """\
button.text-button, button.image-button, combobox button, menubutton > button { border-radius: 99px; }
button, combobox, dropdown { font-weight: 500; }
treeview header button { border-radius: 0; }
entry, spinbutton { border-radius: @R@; }
.linked > entry:not(:first-child) { border-top-left-radius: 0; border-bottom-left-radius: 0; }
.linked > entry:not(:last-child) { border-top-right-radius: 0; border-bottom-right-radius: 0; }
spinbutton button.image-button { border-radius: 0; }
spinbutton button.image-button:last-child { border-radius: 0 @R@ @R@ 0; }
.linked:not(.vertical) > button:not(:first-child) { border-top-left-radius: 0; border-bottom-left-radius: 0; }
.linked:not(.vertical) > button:not(:last-child) { border-top-right-radius: 0; border-bottom-right-radius: 0; }
.linked.vertical > button { border-radius: @R@; }
.linked.vertical > button:not(:first-child) { border-top-left-radius: 0; border-top-right-radius: 0; }
.linked.vertical > button:not(:last-child) { border-bottom-left-radius: 0; border-bottom-right-radius: 0; }
button.text-button.toggle:checked, button.image-button.toggle:checked:not(.popup) {
  background-color: @accent_bg_color;
  color: @accent_fg_color;
}
notebook > header.top > tabs > tab, notebook > header.bottom > tabs > tab {
  min-height: 24px;
  margin: 5px 1px;
  border-radius: 99px;
}
notebook > header.top > tabs > tab:not(.reorderable-page),
notebook > header.bottom > tabs > tab:not(.reorderable-page) { box-shadow: none; }
notebook > header > tabs > tab:checked { background-color: alpha(currentColor, 0.14); }
"""
GTK3 = """
scale.horizontal > contents > trough > slider { min-width: 22px; min-height: 14px; margin: -6px; border-radius: 99px; }
treeview.view:selected, treeview.view:selected:focus, list row:selected {
  background-color: alpha(@accent_bg_color, 0.3);
  color: @window_fg_color;
}
"""
GTK4 = """
scale.horizontal > trough > slider { min-width: 24px; min-height: 16px; margin: -6px; border-radius: 99px; transform: none; }
dropdown > button { border-radius: 99px; }
switch, switch:checked { border: none; padding: 2px; }
switch { background: alpha(currentColor, 0.2); }
switch:checked { background: var(--accent-bg-color); }
switch > slider, switch:checked > slider { min-width: 20px; min-height: 16px; margin: 0; background: #ffffff; outline: none; }
"""

# Dialogs: kit/SAlert.qml, SButton.qml of the size "large", SToggle.qml, SFocusRing.qml. The long selectors outweigh those of adw-gtk3
GTK3_BUTTONS = (".background .dialog-vbox .dialog-action-box .dialog-action-area button:not(.link)",)
GTK4_BUTTONS = ("window.dialog .dialog-action-box .dialog-action-area > button", "window.messagedialog .response-area > button",
                "dialog-host > dialog.alert .response-area > button")


def dialogs(buttons, focus):
    return ("".join(DIALOG_BUTTONS.replace("@B@", b) for b in buttons) + CHECKS).replace("@F@", focus)


DIALOG_BUTTONS = """
@B@ {
  min-height: 34px;
  padding: 0 16px;
  border: none;
  border-radius: 99px;
  font-size: 13px;
  font-weight: 500;
  color: @dialog_fg_color;
  background-image: none;
  background-color: @control_fill;
  box-shadow: inset 0 0 0 1px @control_edge;
}
@B@:hover { background-color: @control_fill_hover; }
@B@:active { background-color: @control_fill_active; }
@B@.destructive-action { color: @destructive_color; }
@B@.suggested-action, @B@.default { background-color: @control_main; color: @accent_fg_color; font-weight: 600; }
@B@.suggested-action:hover, @B@.default:hover { background-color: mix(@control_main, @control_shade, 0.08); }
@B@.suggested-action:active, @B@.default:active { background-color: mix(@control_main, @control_shade, 0.2); }
@B@.destructive-action.default { background-color: @control_danger; color: @destructive_fg_color; }
@B@.destructive-action.default:hover { background-color: mix(@control_danger, @control_shade, 0.08); }
@B@.destructive-action.default:active { background-color: mix(@control_danger, @control_shade, 0.2); }
/* Only one button has a color: the one that Return presses */
@B@.default ~ button.suggested-action { background-color: @control_fill; color: @dialog_fg_color; font-weight: 500; }
@B@:disabled { background-color: @control_fill; color: @dialog_fg_color; opacity: 0.4; }
@B@@F@ { outline: 3px solid @control_ring; outline-offset: 1px; }
"""
CHECKS = """
checkbutton > check, checkbutton > radio {
  min-width: 14px;
  min-height: 14px;
  padding: 0;
  border: 1px solid @control_border;
  background-image: none;
  background-color: @control_fill;
  box-shadow: none;
}
checkbutton > check { margin: 0; border-radius: 5px; }
checkbutton:hover > check, checkbutton:hover > radio { background-color: @control_fill_hover; }
checkbutton > check:checked, checkbutton > check:indeterminate, checkbutton > radio:checked, checkbutton > radio:indeterminate {
  border-color: @control_main;
  background-color: @control_main;
  color: @accent_fg_color;
}
checkbutton@F@ { outline: none; }
checkbutton@F@ > check, checkbutton@F@ > radio { box-shadow: 0 0 0 1px @dialog_bg_color, 0 0 0 4px @control_ring; }
"""
GTK3_DIALOGS = """
.background .dialog-vbox .dialog-action-box .dialog-action-area button:not(.link) { margin: 0 4px; -gtk-outline-radius: 99px; }
window.dialog .dialog-action-area, dialog .dialog-action-area { padding: 6px 6px 8px; }
messagedialog.background .dialog-action-area { margin: 0; padding: 12px 14px 18px; }
messagedialog.csd.background, messagedialog.csd .titlebar, messagedialog.csd decoration { border-radius: 0; } /* Hyprland rounds windows */
messagedialog.background .titlebar .title { font-size: 11px; color: @control_label2; }
/* The first label is the title. GTK itself makes it bold and 1.2 times larger when there is a second one */
messagedialog.background .dialog-vbox > box:not(.dialog-action-box) label { font-size: 12px; }
messagedialog.background .dialog-vbox > box:not(.dialog-action-box) label:first-child { font-weight: 600; }
messagedialog.background .dialog-vbox > box:not(.dialog-action-box) > box > label:not(:first-child) { color: @control_label2; }
checkbutton > check:not(:only-child) { margin-right: 7px; }
"""
GTK4_DIALOGS = """
window.dialog.message .dialog-action-area, window.messagedialog .response-area, dialog.alert .response-area { margin: 0; padding: 12px 18px 18px; border-spacing: 8px; }
dialog-host > dialog.alert sheet { border-radius: @A@; }
window.dialog.message.csd:not(.solid-csd), window.messagedialog.csd:not(.solid-csd) { border-radius: 0; } /* Hyprland rounds windows */
window.dialog.message .titlebar { background: none; }
window.dialog.message .titlebar .title { font-size: 11px; color: @control_label2; }
window.dialog.message .dialog-vbox > box > box > box > label, window.messagedialog .body, dialog.alert .body { font-size: 12px; color: @control_label2; }
window.dialog.message box.dialog-vbox.vertical > box > box > box > label.title, window.messagedialog .heading-bin label, dialog.alert .heading-bin label {
  font-size: 13px;
  font-weight: 700;
  color: @dialog_fg_color;
}
window.dialog.message .dialog-vbox checkbutton, window.messagedialog checkbutton, dialog.alert checkbutton { font-size: 12px; }
checkbutton { border-spacing: 7px; }
"""


def hyprtoolkit(p, dark, font, corners):
    """The dialogs of Hyprland itself: an app that does not respond, permissions, what to share. They read it when they open."""
    argb = lambda c: "0xff" + c[1:]
    values = {
        "background": argb(p["surfaceContainer"]), "base": argb(p["surfaceContainerHigh"]), "alternate_base": argb(p["surfaceContainerHighest"]),
        "text": argb(p["onSurface"]), "bright_text": argb(p["onPrimary"]), "accent": argb(p["primary"]), "accent_secondary": argb(p["primary"]),
        "link_text": argb(p["primary"]), "font_family": font, "rounding_large": round(12 * corners), "rounding_small": round(8 * corners),
        "h1_size": 15, "h2_size": 13, "h3_size": 12, "font_size": 11, "small_font_size": 10,
    }
    return "# Written by scripts/colors/apple_apps.py of the shell\n" + "".join(f"{k} = {v}\n" for k, v in values.items())


def finder_layout():
    """Once: only the Places sidebar and a Finder toolbar. Later changes made in Dolphin itself stay."""
    if not DOLPHIN_UI.exists():
        return
    done = open(DOLPHIN_DONE, "a+")
    try:
        fcntl.flock(done, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except BlockingIOError:
        return  # An earlier run is already waiting for Dolphin to close
    if done.tell():
        return
    while pids := run("pgrep", "-u", str(os.getuid()), "-x", "dolphin").split():
        try:  # A running Dolphin would overwrite its files on exit. This sleeps until it does
            select.select([os.pidfd_open(int(pids[0]))], [], [])
        except ProcessLookupError:
            pass
    ui = DOLPHIN_UI.read_text(encoding="utf-8")
    layout = DOLPHIN_STATE.read_text(encoding="utf-8") if DOLPHIN_STATE.exists() else ""
    items = "".join("  <Separator/>\n" if name == "-" else f'  <Action name="{name}"/>\n' for name in DOLPHIN_TOOLBAR)
    write(DOLPHIN_UI, re.sub(r'(<ToolBar[^>]*name="mainToolBar"[^>]*>\n).*?( </ToolBar>)',
                             lambda m: m[1] + items + '  <text context="@title:menu" translationDomain="dolphin">Main Toolbar</text>\n' + m[2],
                             ui, flags=re.S))

    if re.search(r"(?m)^State=", layout):
        layout = re.sub(r"(?m)^State=.*$", lambda _: "State=" + DOLPHIN_PANELS, layout)
    else:
        layout += f"\n[State]\nState={DOLPHIN_PANELS}\n"
    write(DOLPHIN_STATE, layout)
    done.write("1")


def apply(o, state):
    p, dark, font = o["palette"], o["dark"], o["font"]
    kfont = lambda size, weight=400: f"{font},{size},-1,5,{weight},0,0,0,0,0,0,0,0,0,0,1"
    icons = "breeze-plus-dark" if dark else "breeze-plus"
    glass, corners = round(o["glass"], 2), o.get("corners", 1)
    # Hyprland blurs behind menus (popups in apple.lua). They are denser than windows, since text lies right on the glass
    menu = 1 if glass >= 1 or o.get("contrast") or not o.get("refraction") else max(glass, .62 if dark else .68)
    tela = {"wallpaper": "grey", "graphite": "grey", "red": "pink", "orange": "yellow"}.get(o["accent"], o["accent"])
    if tela.startswith("#"):
        tela = nearest_icons(tela)
    # Apps load the style only if they know where it is. This script and they get the environment from the same place
    own = (PLUGINS / "styles/appleglass.so").exists() and str(PLUGINS) in env("QT_PLUGIN_PATH", "").split(":")
    values = {
        ("kdeglobals", "General", "font"): kfont(10), ("kdeglobals", "General", "menuFont"): kfont(10),
        ("kdeglobals", "General", "toolBarFont"): kfont(10), ("kdeglobals", "General", "smallestReadableFont"): kfont(9),
        ("kdeglobals", "WM", "activeFont"): kfont(10, 600),
        ("kdeglobals", "Icons", "Theme"): icons, ("kdeglobals", "KDE", "widgetStyle"): "AppleGlass" if own else "kvantum-dark" if dark else "kvantum",
        ("kdeglobals", "KFileDialog Settings", "Places Icons Auto-resize"): "false",
        ("kdeglobals", "KFileDialog Settings", "Places Icons Static Size"): "22",
        ("Kvantum/kvantum.kvconfig", "General", "theme"): "Apple",
        # Unlike the main theme, here Kvantum doesn't pick the dark variant itself
        ("Kvantum/kvantum.kvconfig", "Applications", "AppleGlass"): GLASS_APPS if glass < 1 and not dark else None,
        ("Kvantum/kvantum.kvconfig", "Applications", "AppleGlassDark"): GLASS_APPS if glass < 1 and dark else None,
        ("dolphinrc", "General", "ShowStatusBar"): "Small",
        ("darklyrc", "Common", "CornerRadius"): str(round(8 * corners)),
        ("darklyrc", "Style", "TabDrawHighlight"): "false",
        ("qt6ct/qt6ct.conf", "Appearance", "style"): "AppleGlass" if own else "Darkly",  # Ark and other apps that don't read kdeglobals
        ("qt6ct/qt6ct.conf", "Appearance", "custom_palette"): "true",
        ("qt6ct/qt6ct.conf", "Appearance", "color_scheme_path"): str(CONFIG / "qt6ct/colors/apple.conf"),
        ("qt6ct/qt6ct.conf", "Appearance", "icon_theme"): icons,
        ("qt6ct/qt6ct.conf", "Fonts", "general"): f'"{kfont(10)}"',
        **portal_colors(p, glass),
    }
    gsettings = {"font-name": f"{font} 10.5"}
    if (DATA / "icons" / f"Tela-circle-{tela}").is_dir():
        gsettings["icon-theme"] = f"Tela-circle-{tela}"

    source = Path(__file__).read_text() + Path(apple_kvantum.__file__).read_text()
    digest = lambda *what: hashlib.sha1((json.dumps(what, sort_keys=True) + str(own) + source).encode()).hexdigest()
    key, colors = digest(o), digest(p, dark, font, o["accent"], o.get("contrast"))
    if state.get("applied") != key:
        # First what open Qt apps show, they take it as soon as STYLE changes
        kvantum = "AppleDark" if dark else "Apple"  # The names that the styles kvantum-dark and kvantum look for
        file_apps = kvantum.replace("Apple", "AppleGlass")
        for path, clear in ((f"Apple/{kvantum}", False), (f"{file_apps}/{file_apps}", True)):
            path = CONFIG / "Kvantum" / path
            write(path.with_suffix(".svg"), apple_kvantum.svg(p, dark, glass, menu, clear, own, corners))
            write(path.with_suffix(".kvconfig"), apple_kvantum.kvconfig(p, dark, clear, menu < 1, corners))
        set_ini({k: v for k, v in values.items() if k[0].startswith("Kvantum/")})
        write(CONFIG / "qt6ct/colors/apple.conf", qt6ct_palette(p, dark))
        if os.access(CONFIG / "hypr", os.W_OK):  # Not in the sandbox of box/box.sh
            write(CONFIG / "hypr/hyprtoolkit.conf", hyprtoolkit(p, dark, font, corners))
        style = {
            "dark": dark, "specular": o.get("specular", True), "contrast": o.get("contrast", False), "motion": o.get("motion", True), "controls": o.get("controls", True),
            "accent": p["primary"], "onAccent": p["onPrimary"], "ink": p["onSurface"], "window": p["background"], "outline": p["outline"], "error": p["error"], "alert": p["surfaceContainer"],
            "theme": key,  # So the file changes with the Kvantum theme too
        }
        write(STYLE, json.dumps(style))
    # The other theme gets its own density of menus
    menus = {d: 1 if menu >= 1 else max(glass, .62 if d else .68) for d in (False, True)}
    gtk3 = gtk3_theme(p, dark, menu, corners, o.get("contrast", False))
    gsettings["gtk-theme"] = gtk3
    for path, text in ((CONFIG / "gtk-3.0/gtk.css", "/* The colors are in the theme Vidblysk, see scripts/colors/apple_apps.py of the shell */\n"),
                       (CONFIG / "gtk-4.0/gtk.css", None)):  # Matugen rewrites these, so check every time
        text = text or strip_gtk(path) + f"\n{BEGIN}\n{gtk4_css({dark: p, not dark: o.get('other') or p}, menus, corners, o.get('contrast', False)).strip()}\n{END}\n"
        if not path.exists() or path.read_text(encoding="utf-8") != text:
            write(path, text)
    if state.get("gtk") != gsettings:
        for k, v in gsettings.items():
            run("gsettings", "set", IFACE, k, v)
        state["gtk"] = gsettings
    if state.get("applied") != key:
        # GTK 3 on X11 reads this file instead of gsettings
        values |= {("gtk-3.0/settings.ini", "Settings", "gtk-theme-name"): gtk3,
                   ("gtk-3.0/settings.ini", "Settings", "gtk-application-prefer-dark-theme"): "1" if dark else "0",
                   ("gtk-3.0/settings.ini", "Settings", "gtk-font-name"): f"{font} 10.5"}
        set_ini(values)
    if state.get("colors") != colors:  # Slow, and a slider of transparency doesn't need it
        # plasma-apply-colorscheme ignores a scheme with the current name, so two names take turns
        base = "AppleDark" if dark else "AppleLight"
        name = base + "2" if ini(CONFIG / "kdeglobals").get("General", "ColorScheme", fallback="") == base else base
        write(DATA / "color-schemes" / f"{name}.colors", kde_scheme(name, p, dark))
        run("plasma-apply-colorscheme", name)
        run("dbus-send", "--type=signal", "/KDEPlatformTheme", "org.kde.KDEPlatformTheme.refreshFonts")
        if state.get("applied") != key:
            time.sleep(.1)  # Open KDE apps have put the plain colors of the scheme over those of the style by now
            write(STYLE, json.dumps(style | {"settled": True}))
    if not own and state.get("applied") != key:
        # Without our style Kvantum itself has to be loaded again. 2 is KGlobalSettings::StyleChanged
        run("dbus-send", "--type=signal", "/KGlobalSettings", "org.kde.KGlobalSettings.notifyChange", "int32:2", "int32:0")
    state |= {"applied": key, "colors": colors}
    write(STATE, json.dumps(state))


apply(json.loads(sys.argv[1]), json.loads(STATE.read_text()) if STATE.exists() else {})
if os.fork() == 0:  # On its own, because it can wait for Dolphin, and the shell waits for this script
    os.setsid()
    finder_layout()
