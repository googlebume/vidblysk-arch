"""Draws the Kvantum theme of the Apple mode: the shell's controls for Qt apps.
Kvantum stretches the pieces of a capsule 2-3 times, so its rim is drawn that much thinner."""

SHINE = {"topleft": 1, "top": .95, "topright": .7, "left": .6, "right": .35, "bottomleft": .4, "bottom": .5, "bottomright": .5}
CAPSULES = ("button", "tbutton", "combo", "focus", "slider", "progress", "scrollbar")  # Stay capsules with any corners
SIDES = ("topleft", "top", "topright", "left", "", "right", "bottomleft", "bottom", "bottomright")


class Svg:
    def __init__(self, corners=1):
        self.parts, self.x, self.corners = [], 0, corners

    def add(self, name, width, height, body):
        """body: list of (path, color, alpha). Coordinates start at 0,0. The clear box fixes the element's bounds."""
        x, self.x = self.x, self.x + width + 4
        paths = "".join(f'<path d="{d}" fill="{c}" fill-opacity="{a}" fill-rule="evenodd"/>' for d, c, a in body)
        self.parts.append(f'<g id="{name}" transform="translate({x},0)"><path d="M0 0H{width}V{height}H0Z" fill="#000" '
                          f'fill-opacity="0"/>{paths}</g>')

    def frame(self, names, size, fill=None, border=None, inset=0, line=1, interior=True, shine=0):
        """Nine pieces of a rounded rectangle. size: the frame.* value, which is also the radius plus the inset."""
        def shape(i, full, r):
            """Rounded rectangle cut to the piece at column cx, row cy."""
            lo, hi = i, full - i
            return (f"M{lo + r} {lo}H{hi - r}A{r} {r} 0 0 1 {hi} {lo + r}V{hi - r}A{r} {r} 0 0 1 {hi - r} {hi}"
                    f"H{lo + r}A{r} {r} 0 0 1 {lo} {hi - r}V{lo + r}A{r} {r} 0 0 1 {lo + r} {lo}Z")

        def corner(i, r, fx, fy):
            """Quarter disc, mirrored for the other corners."""
            px = lambda v: size - v if fx else v
            sweep = 1 if fx == fy else 0
            py = lambda v: size - v if fy else v
            return f"M{px(i)} {py(size)}V{py(i + r)}A{r} {r} 0 0 {sweep} {px(i + r)} {py(i)}H{px(size)}V{py(size)}Z"

        # The size of the frame also moves what is inside, so squarer corners are drawn within the same frame.
        # Rounder ones come from frame.expansion, see kvconfig()
        capsule = names.startswith(CAPSULES)
        r = max((size - inset) * (1 if capsule else min(1, self.corners)), .01)
        for name in names.split():
            for side in SIDES:
                if not side and not interior:
                    continue
                body = []
                if side in ("topleft", "topright", "bottomleft", "bottomright"):
                    fx, fy = side.endswith("right"), side.startswith("bottom")
                    outer, inner = corner(inset, r, fx, fy), corner(inset + line, max(r - line, .01), fx, fy)
                    w = h = size
                    edge = outer + inner
                    light = inner + corner(inset + line * 2.2, max(r - line * 2.2, .01), fx, fy)
                elif side in ("top", "bottom", "left", "right"):
                    a, b, c = inset, inset + line, size
                    if side in ("bottom", "right"):
                        a, b, c = size - a, size - b, 0
                    if side in ("top", "bottom"):
                        w, h = 10, size
                        outer, inner, edge = f"M0 {a}H10V{c}H0Z", f"M0 {b}H10V{c}H0Z", f"M0 {a}H10V{b}H0Z"
                        light = f"M0 {b}H10V{b + (b - a) * 1.2}H0Z"
                    else:
                        w, h = size, 10
                        outer, inner, edge = f"M{a} 0H{c}V10H{a}Z", f"M{b} 0H{c}V10H{b}Z", f"M{a} 0H{b}V10H{a}Z"
                        light = f"M{b} 0H{b + (b - a) * 1.2}V10H{b}Z"
                else:
                    w = h = 10
                    outer = inner = "M0 0H10V10H0Z"
                    edge = None
                if fill:
                    body.append((inner if border else outer, *fill))
                if border and edge:
                    body.append((edge, *border))
                if shine and edge:  # Lit from the top left, as in glassRim.frag
                    body.append((light, "#ffffff", round(shine * SHINE[side], 3)))
                self.add(f"{name}-{side}" if side else name, w, h, body)

    def icon(self, names, body, size=16):
        for name in names.split():
            self.add(name, size, size, body)

    def text(self):
        return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{self.x}" height="64" viewBox="0 0 {self.x} 64">'
                + "\n".join(self.parts) + "</svg>\n")


def mix(a, b, part):  # part of a
    return "#" + "".join(f"{round(int(a[i:i+2], 16) * part + int(b[i:i+2], 16) * (1 - part)):02x}" for i in (1, 3, 5))


def round_rect(x, y, w, h, r):
    return (f"M{x + r} {y}H{x + w - r}A{r} {r} 0 0 1 {x + w} {y + r}V{y + h - r}A{r} {r} 0 0 1 {x + w - r} {y + h}"
            f"H{x + r}A{r} {r} 0 0 1 {x} {y + h - r}V{y + r}A{r} {r} 0 0 1 {x + r} {y}Z")


def line(points, w):
    """Polyline as filled bars with round ends."""
    out = ""
    for (x1, y1), (x2, y2) in zip(points, points[1:]):
        length = ((x2 - x1) ** 2 + (y2 - y1) ** 2) ** .5
        nx, ny = (y1 - y2) / length * w / 2, (x2 - x1) / length * w / 2
        r = w / 2
        out += (f"M{x1 + nx:.3f} {y1 + ny:.3f}L{x2 + nx:.3f} {y2 + ny:.3f}A{r} {r} 0 0 0 {x2 - nx:.3f} {y2 - ny:.3f}"
                f"L{x1 - nx:.3f} {y1 - ny:.3f}A{r} {r} 0 0 0 {x1 + nx:.3f} {y1 + ny:.3f}Z")
    return out


CHEVRON = {
    "up": [(4, 10), (8, 6), (12, 10)], "down": [(4, 6), (8, 10), (12, 6)],
    "left": [(10, 4), (6, 8), (10, 12)], "right": [(6, 4), (10, 8), (6, 12)],
}
CHECK = [(4.4, 8.4), (7, 11), (11.8, 5.2)]


def bars(points, w, color, alpha=1):  # Separate paths, otherwise evenodd cuts a hole at the joint
    return [(line([a, b], w), color, alpha) for a, b in zip(points, points[1:])]


def svg(p, dark, window_alpha, menu_alpha, clear=False, own_buttons=False, corners=1):
    """clear: for file windows, where text fields are glass too. own_buttons: qtstyle/ draws tool buttons itself."""
    s, ink = Svg(corners), "#ffffff" if dark else "#000000"
    text, accent, on = p["onSurface"], p["primary"], p["onPrimary"]
    raised = p["surfaceContainerHigh"] if dark else "#ffffff"
    tint = lambda d, l: (ink, d if dark else l)
    hairline = tint(.14, .12)

    # Buttons and combo boxes: glass capsules with a rim
    glass = lambda d, l: ("#ffffff", d if dark else l)
    rim = dict(border=tint(.1, .1), line=.4, shine=.4 if dark else .95)
    if own_buttons:
        s.frame(" ".join(f"tbutton-{state}" for state in ("normal", "focused", "pressed", "toggled", "toggled-inactive")), 8)
    for name in ("button", "combo") if own_buttons else ("button", "tbutton", "combo"):
        s.frame(f"{name}-normal", 8, glass(.1, .6), **rim)
        s.frame(f"{name}-focused", 8, glass(.17, .95), **rim)
        s.frame(f"{name}-pressed", 8, tint(.27, .18), **rim)
        # Toolbar buttons share one capsule, where a solid blue segment would have square corners
        s.frame(f"{name}-toggled", 8, (accent, 1 if name != "tbutton" else .5 if dark else .28), **rim)
        s.frame(f"{name}-toggled-inactive", 8, tint(.27, .18), **rim)
    # Kvantum writes on a default button with the normal text color, so solid blue only fits white text
    s.frame("button-default", 8, (accent, 1 if dark and on == "#ffffff" else .3))
    for state in ("normal", "toggled"):
        for side in ("", "-top", "-bottom"):
            s.add(f"button-separator-{state}{side}", 1, 10, [("M0 0H1V10H0Z", *tint(.1, .1))])
    s.icon("button-default-indicator", [])
    s.frame("focus", 8, None, (accent, .6), line=3, interior=False)

    # Text fields
    for name in ("lineedit", "tlineedit"):
        s.frame(f"{name}-normal", 7, tint(.07, 0) if dark else ("#ffffff", .55 if clear else 1), hairline, shine=(.25 if dark else .9) * clear)
        s.frame(f"{name}-focused", 7, tint(.07, 0) if dark else ("#ffffff", 1), (accent, .75), line=2)

    # Tabs: segmented control
    s.frame("tab-normal", 8, tint(.06, .04))
    s.frame("tab-focused", 8, tint(.1, .07))
    s.frame("tab-pressed tab-toggled", 8, tint(.24, .16))
    s.frame("tabframe-normal", 10, tint(.04, .025), tint(.08, .07))
    s.frame("group-normal", 10, None, hairline, interior=False)
    s.frame("common-normal", 8, None, hairline, interior=False)

    # Rows
    s.frame("itemview-focused menubaritem-focused", 6, tint(.07, .05))
    # Dolphin and file dialogs draw selected names in the normal text color, and folders are blue too
    s.frame("itemview-pressed itemview-toggled", 6, (accent, .45 if dark else .28))
    s.frame("menuitem-pressed menuitem-toggled", 6, (accent, 1))
    s.frame("itemview-toggled-inactive itemview-pressed-inactive", 6, tint(.16, .1))
    s.frame("menubaritem-pressed menubaritem-toggled", 6, tint(.16, .1))
    s.frame("menuitem-normal", 6, None)
    s.add("menuitem-separator", 10, 9, [("M0 4H10V5H0Z", *hairline)])
    s.frame("menu-normal", 10, (raised, menu_alpha), hairline, shine=(.25 if dark else .9) * (menu_alpha < 1))
    s.frame("tooltip-normal", 8, (raised, 1), hairline)
    s.frame("header-normal header-pressed header-toggled", 2, None)
    s.frame("header-focused", 2, tint(.07, .05))
    s.add("header-separator", 1, 10, [("M0 2H1V8H0Z", *hairline)])

    # Windows
    s.add("window-normal", 10, 10, [("M0 0H10V10H0Z", p["background"], window_alpha)])
    s.add("dialog-normal", 10, 10, [("M0 0H10V10H0Z", p["background"], window_alpha)])
    s.frame("menubar-normal dock-normal dock-focused", 1, None)

    # Sliders, progress and scroll bars
    s.frame("slider-normal", 2, tint(.16, .12))
    s.frame("slider-toggled slider-focused", 2, (accent, 1))
    s.frame("slider-toggled-inactive", 2, (accent, 1))
    # Kvantum turns the knob of a horizontal slider by 90 degrees
    knob = [(round_rect(0, 0, 16, 24, 8), "#000000", .18), (round_rect(.7, .7, 14.6, 22.6, 7.3), "#ffffff", 1)]
    for state in ("normal", "focused", "pressed", "disabled"):
        s.add(f"slidercursor-{state}", 16, 24, knob)
    s.frame("progress-normal", 3, tint(.16, .12))
    s.frame("progress-pattern-normal progress-pattern-normal-inactive", 3, (accent, 1))
    s.frame("progress-pattern-disabled", 3, tint(.27, .18))
    s.frame("scrollbarslider-normal", 5, tint(.3, .25), inset=2)
    s.frame("scrollbarslider-focused scrollbarslider-pressed", 5, tint(.5, .45), inset=1)

    # Check boxes and radio buttons
    for prefix in ("checkbox", "item-checkbox", "menu-checkbox", "radio", "menu-radio"):
        r = 7 if "radio" in prefix else 4.5
        box = round_rect(1, 1, 14, 14, r)
        off = [(box, *(tint(.1, 0) if dark else ("#ffffff", 1))), (box + round_rect(2, 2, 12, 12, r - 1), *tint(.3, .28))]
        s.icon(f"{prefix}-normal {prefix}-focused {prefix}-pressed", off)
        blue = [(box, accent, 1)]
        if "radio" in prefix:
            checked = blue + [(round_rect(5.25, 5.25, 5.5, 5.5, 2.75), on, 1)]
        else:
            checked = blue + bars(CHECK, 1.8, on)
            for state in ("normal", "focused", "pressed", "normal-inactive"):
                s.icon(f"{prefix}-tristate-{state}", blue + bars([(4.8, 8), (11.2, 8)], 1.8, on))
        for state in ("normal", "focused", "pressed", "normal-inactive"):
            s.icon(f"{prefix}-checked-{state}", checked)

    # Arrows and small marks
    for state, alpha in {"normal": .75, "focused": 1, "pressed": 1, "toggled": 1, "disabled": .3}.items():
        for kind in ("arrow", "flat-arrow", "tarrow"):
            for side, points in CHEVRON.items():
                color = on if kind == "arrow" and state == "toggled" else text
                s.icon(f"{kind}-{side}-{state}", bars(points, 1.6, color, alpha))
        s.icon(f"tree-plus-{state}", bars(CHEVRON["right"], 1.6, text, alpha))
        s.icon(f"tree-minus-{state}", bars(CHEVRON["down"], 1.6, text, alpha))
        s.icon(f"carrow-{state} larrow-{state}", bars([(5, 6.2), (8, 3.4), (11, 6.2)], 1.5, text, alpha)
               + bars([(5, 9.8), (8, 12.6), (11, 9.8)], 1.5, text, alpha))
        s.icon(f"menuitem-left-{state}", bars(CHEVRON["left"], 1.6, on if state == "focused" else text, alpha))
        s.icon(f"menuitem-right-{state}", bars(CHEVRON["right"], 1.6, on if state == "focused" else text, alpha))
        cross = bars([(5, 5), (11, 11)], 1.5, text, alpha) + bars([(11, 5), (5, 11)], 1.5, text, alpha)
        s.icon(f"tab-close-{state} mdi-close-{state}", cross)
        s.icon(f"splitter-grip-{state}", [])
    s.icon("dock-close", bars([(5, 5), (11, 11)], 1.5, text, .7) + bars([(11, 5), (5, 11)], 1.5, text, .7))
    s.icon("dock-restore", [(round_rect(4, 4, 8, 8, 2) + round_rect(5.3, 5.3, 5.4, 5.4, 1), text, .7)])
    s.icon("resize-grip-normal toolbar-handle toolbar-separator", [])
    return s.text()


def kvconfig(p, dark, clear=False, glass_menus=False, corners=1):
    text, dim, accent, on = p["onSurface"], p["outline"], p["primary"], p["onPrimary"]
    raised = p["surfaceContainerHigh"] if dark else "#ffffff"
    view = "#1a1a1c" if dark else "#ffffff"
    base, alt = (view + ("59" if dark else "73"), "#ffffff0a" if dark else "#0000000a") if clear else (view, "#202022" if dark else "#f6f6f7")
    colors = {
        "window": p["background"], "inactive.window": p["background"], "base": base, "inactive.base": base,
        "alt.base": alt, "button": raised, "light": p["surfaceContainerHighest"],
        "mid.light": p["surfaceContainerHighest"], "dark": "#101011" if dark else "#c8c8cc", "mid": p["surfaceContainer"],
        "highlight": mix(accent, view, .45 if dark else .28), "inactive.highlight": p["surfaceContainerHighest"], "tooltip.base": raised,
        "text": text, "window.text": text, "button.text": text, "tooltip.text": text, "disabled.text": dim,
        "highlight.text": text, "inactive.highlight.text": text, "link": accent, "link.visited": "#bf5af2" if dark else "#8944ab",
    }

    def section(name, inherits="PanelButtonCommand", **o):
        lines = [f"inherits={inherits}"] if inherits else []
        for key, value in o.items():
            if key == "size":
                lines += [f"frame.{side}={value}" for side in ("top", "bottom", "left", "right")]
            elif key == "margin":
                lines += [f"text.margin.{side}={v}" for side, v in zip(("top", "bottom", "left", "right"), value)]
            elif key == "element":
                lines += [f"frame.element={value}", f"interior.element={value}"]
            elif key == "toggled":
                lines += [f"text.{s}.color={value}" for s in ("press", "toggle", "press.inactive", "toggle.inactive")]
            else:
                lines.append(f"{key.replace('_', '.')}={str(value).lower() if isinstance(value, bool) else value}")
        return f"[{name}]\n" + "\n".join(lines) + "\n"

    plain = dict(frame=False, interior=False)
    # Kvantum has no free radius: what is lower than frame.expansion becomes a capsule, the rest keeps its corners
    grown = lambda radius: round(2 * radius * corners) + 4 if corners > 1 else 0
    return "\n".join([
        """[%General]
comment=Generated by the Quickshell Apple mode. Change it in the shell settings
x11drag=none
alt_mnemonic=true
left_tabs=false
attach_active_tab=false
mirror_doc_tabs=true
group_toolbar_buttons=true
toolbar_item_spacing=6
toolbar_interior_spacing=4
spread_progressbar=true
composite=true
menu_shadow_depth=0
tooltip_shadow_depth=0
spread_menuitems=true
scroll_width=10
scroll_arrows=false
scroll_min_extent=40
transient_scrollbar=true
scrollbar_in_view=true
slider_width=4
slider_handle_width=16
slider_handle_length=24
tickless_slider_handle_size=22
check_size=16
progressbar_thickness=6
menubar_mouse_tracking=true
toolbutton_style=0
click_behavior=0
translucent_windows=true
blurring=false
popup_blurring=false
opaque=vlc,smplayer,kdenlive,digikam,VirtualBox,VirtualBoxVM,obs,krita,cmake-gui,designer6,assistant6,linguist6,qdbusviewer6,qv4l2,qvidcap
inline_spin_indicators=true
combo_as_lineedit=true
combo_menu=true
remove_extra_frames=true
layout_spacing=6
layout_margin=10
small_icon_size=16
large_icon_size=32
button_icon_size=16
toolbar_icon_size=16
animate_states=false
respect_DE=true
no_window_pattern=false
""",
        "[GeneralColors]\n" + "\n".join(f"{k}.color={v}" for k, v in colors.items()) + "\n",
        """[Hacks]
transparent_dolphin_view=false
transparent_ktitle_label=true
respect_darkness=true
force_size_grip=false
normal_default_pushbutton=false
iconless_pushbutton=true
middle_click_scroll=false
""",
        section("PanelButtonCommand", None, focusFrame=True, frame=True, interior=True, element="button", size=6, frame_expansion=44,
                indicator_element="arrow", indicator_size=12, margin=(2, 2, 6, 6), text_iconspacing=5, text_shadow=0,
                text_normal_color=text, text_focus_color=text, text_press_color=text, text_toggle_color=on,
                text_toggle_inactive_color=text, min_width="+0.3font", min_height="+0.4font"),
        section("PanelButtonTool", element="tbutton", indicator_element="tarrow", text_toggle_color=text),
        section("ToolbarButton", "PanelButtonTool", margin=(3, 3, 3, 3)),
        section("ComboBox", element="combo", indicator_element="carrow"),
        section("DropDownButton", indicator_element="arrow-down"),
        section("IndicatorSpinBox", indicator_element="arrow", indicator_size=10),
        section("LineEdit", element="lineedit", size=7, frame_expansion=grown(7), margin=(1, 1, 1, 1), min_height="+0.3font"),
        section("ToolbarLineEdit", "LineEdit", element="tlineedit"),
        section("CheckBox", **{**plain, "interior": True}, interior_element="checkbox", toggled=text, margin=(1, 1, 4, 4),
                min_width=0, min_height=0),
        section("RadioButton", "CheckBox", interior_element="radio"),
        section("GenericFrame", frame=True, interior=False, element="common", size=2, frame_expansion=0),
        section("GroupBox", "GenericFrame", element="group", size=8, margin=(2, 2, 4, 4), text_bold=True, toggled=text),
        section("Tab", element="tab", size=6, margin=(3, 3, 8, 8), toggled=text, indicator_element="tab", indicator_size=14),
        section("TabFrame", element="tabframe", size=8, frame_expansion=0),
        section("TabBarFrame", "GenericFrame", **plain),
        section("ToolboxTab", toggled=text),
        section("TreeExpander", **plain, indicator_element="tree", indicator_size=12),
        section("HeaderSection", element="header", size=2, frame_expansion=0, margin=(3, 3, 6, 6), toggled=text),
        section("SizeGrip", None, indicator_element="resize-grip"),
        section("Dock", **plain, element="dock", size=0, frame_expansion=0, indicator_element="dock"),
        section("DockTitle", **plain, text_bold=True, text_normal_color=dim, text_focus_color=dim),
        section("Toolbar", element="menubar", size=1, frame_expansion=0, indicator_element="toolbar", indicator_size=0,
                margin=(4, 4, 4, 4)),
        section("MenuBar", element="menubar", size=1, frame_expansion=0),
        section("MenuBarItem", element="menubaritem", size=5, frame_expansion=grown(6), margin=(2, 2, 4, 4), toggled=text),
        section("Menu", element="menu", size=10 if glass_menus else 6, frame_expansion=0),
        section("MenuItem", element="menuitem", size=5, frame_expansion=grown(6), indicator_element="menuitem", margin=(1, 1, 4, 4),
                text_focus_color=on, text_press_color=on, min_height=0),
        section("ItemView", element="itemview", size=5, frame_expansion=grown(6), margin=(1, 1, 2, 2), toggled=text, min_width=0, min_height=0),
        section("Slider", element="slider", size=2, frame_expansion=0),
        section("SliderCursor", frame=False, interior_element="slidercursor"),
        section("Progressbar", element="progress", size=3, frame_expansion=0, toggled=text),
        section("ProgressbarContents", element="progress-pattern", size=3, frame_expansion=0),
        section("Scrollbar", indicator_size=10),
        section("ScrollbarSlider", element="scrollbarslider", size=5, frame_expansion=0),
        section("ScrollbarGroove", **plain),
        section("Splitter", None, indicator_size=0),
        section("TitleBar", **plain),
        section("ToolTip", "GenericFrame", interior=True, element="tooltip", size=7),
        section("Window", None, interior=True, interior_element="window"),
        section("Dialog", None, interior=True, interior_element="dialog"),
        section("StatusBar", "GenericFrame", **plain),
        section("Focus", None, frame=True, frame_element="focus", size=6, frame_expansion=0),
    ])
