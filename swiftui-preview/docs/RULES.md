# Rules for the kit

A port of the look and behavior of SwiftUI (macOS 26) to QtQuick. It is a preview: it runs in its own window and touches nothing else.

## Limits
- Work only in `swiftui-preview/`, only in files you own. Shared files (`Theme`, `SControl`, `SButton`, `SGlass`, `SText`, `SIcon`, `SSpring`, `SPage`, `SExample`, `Main.qml`, `docs/*.py`, scripts) are read-only for you: report what they lack. Other agents work here at the same time.
- Do not touch `../home`, `~/.config`, Hyprland or the running shell. No git commands that write. Install nothing.
- Never open a window on the user's screen: only `./shot.sh` and `./test.sh`, both use a hidden display. Do not run `./run.sh`, `qs`, `hyprctl`. Temporary files go to the scratchpad folder.
- Plain QtQuick only: no Quickshell imports, no QtQuick.Controls styles. `QtQuick.Templates as T` is fine for `T.Popup`.

## Code
- Look first at `kit/Theme.qml`, `kit/SControl.qml`, `kit/SButton.qml`, `pages/ButtonsPage.qml`. Same naming, same order of states.
- What the user does must not break a binding of the page. In a control never assign `value`, `isOn`, `text`, `selection` from a handler: `Theme.write(root, "value", v)` for a typed property, `SKeep { id: kept; of: root; name: "selection"; root.selection: kept.next }` and `kept.take(v, () => picked(v))` for a `var`. Then tell with a signal.
- What is seen only at times is made only then: popups, menus, the liquid of a knob, a status mark go into a Loader. One text or symbol costs 50 KB, a curve-rendered symbol 130 KB, a glass 290 KB, a liquid track 345 KB.
- One file per component, `kit/S<SwiftUIName>.qml`, API close to SwiftUI: `selection`, `isOn`, `controlSize`, `tint`, style as a string property. Components do not know the gallery.
- No raw colors, sizes of type or durations where Theme has a token. Never name a property `on` + capital letter: QML takes it for a signal handler.
- Short English comments that say why. Text on pages is in Ukrainian, API names stay in English.
- Glass only for floating controls and popups. Popups pass `backdrop: Theme.backdrop`.

## States every component needs
rest, hover, pressed at once on pointer down, drag out cancels, keyboard focus ring, selected or on, mixed where it exists, disabled, working / invalid / empty where they make sense. The full keyboard map of macOS. `Accessible.role`, name, value. Layout does not move between states.

## Motion
- Movement: `SSpring` through `Behavior`, so it can be interrupted and keeps its speed. Color and opacity: `SFade` or `Theme.duration()`.
- A dragged thing follows the pointer exactly, keeps the grab offset, goes on with the speed of the release, resists softly past an edge.
- Popups grow from their source. What comes from one side leaves to the same side. `Theme.reduceMotion`: a short fade instead of movement. Nothing runs while it is at rest or hidden.

## Page
`pages/<Name>Page.qml`, root `SPage`, one `SExample` per API with the SwiftUI name as the title. Every style, every size, every state; all live. Page must not be wider than its card at a window of 1280 and of 900 px.

## Checklist
Fill `docs/checklist/<collection>.tsv`, tab-separated, all rows, status and an explanation in Ukrainian, short:
- `component`: ported, name the kit component and property: `SToggle toggleStyle: "checkbox"`
- `partial`: a component exists but lacks something, say what
- `equivalent`: QML has it already, name what: `Column { spacing }`
- `missing`: could be ported and is not, say why
- `apple-only`: hardware or service of Apple
- `not-ui`: Swift language, types, protocols without a look
Be honest: `partial` and `missing` are useful, a false `component` is harm. `python3 -I docs/check.py docs/checklist/<file>.tsv` must show no problems.

## Done means
1. `./shot.sh` in dark, light, `--contrast`, `--scale 1.6`, `--size 900x1400`: no QML warnings, you have looked at the pictures and fixed what is ugly, cut or overlapping. Use `--scroll` for long pages, `--size 1280x2400` to see more at once.
2. `tests/tst_<name>.qml` passes: click, drag out, keyboard, disabled, edges of values. Open popups in a test and capture them with `grabImage` or `grabToImage`, look at the picture.
3. The checklist is full.
Report in Ukrainian, at most 25 lines: components, what was verified and how, what is partial or missing, what the shared files lack.

# Liquid (added later, comes before older advice)
The user judged the first controls weaker than the ones in their own shell. The shell in `../home/.config/quickshell/ii` (read only) is the bar to reach: port its feel first, then go further.
- `SLiquid` (singleton): a pressed control swells, stretches after the pointer, lights up under it, sends a ring of light, springs back. `SControl` does it by itself when you set `plate:` to its visible body (a direct child with `radius` and `color`). Never add your own press scale to such a control.
- `SLiquidBridge`: necks of water to neighbours nearer than 8.5 px. `property bool liquidApart: true` on an item keeps it out.
- `SGlassRim`: edge light that runs after the pointer. `SLiquidKnob`: knob with a flowing lens over the real picture. `SLiquidSelection`: selection that flows, its leading edge first.
- `Theme.liquid` turns it all on, `Theme.liquidGlass` is true when the full effect is allowed. Without it: still, plain, readable.
- What the user likes most is `SGlassContainer` with `SGlassShape` (`shaders/glassField.frag`): shapes that melt into one another.
- Nothing may draw at rest: `./hidden.sh qml6 Main.qml -- --page Name --idle` prints the frames drawn in 2 s.

# Color of an action
`intent` of a control, `SToolbarItem` or group item: `destructive` red, `change` yellow, `create` green, `info` blue. The color shows only while the control is pressed (`pressColor`, drawn by `SLiquid`; the plate uses `pressFill(usual)`). At rest nothing is colored. `buttonRole: "destructive"` and `"confirm"` set it by themselves.
Without `intent` SButton, SToolbarItem and items of a group, menu, sidebar, quick actions, alert take it from the symbol: `Theme.intentIcons`, `intentOf(icon, role)`, `intentOfItem(item)`. So plus, minus, trash, pencil, save, send are colored with nothing to do. Give `intent` where the symbol does not tell or there is none, and `intent: ""` where a plus or a minus is not an action (zoom, new tab), and to undo and redo in a text or a list: `undo` alone means "bring the usual value back", yellow. `intent: item.intent ?? ""` in a delegate switches this off, write `Theme.intentOfItem(item)`. An own control: `SControl { intent: … }` with `pressFill(usual)` in its plate.
The user switches all of it with `Theme.actionColors`. For a press use `Theme.intentColor` (transparent when off), for what is colored at rest `Theme.intentTone`. A row that is filled whole under white text, as in a menu: `Theme.intentFill(intent)`, it is only as deep as the text needs; of the red one `Theme.dangerFill`.
Only for actions whose result matters: delete, stop, archive, rename, add, save, send. Never for navigation, formatting, plain options. A label keeps 4.5 : 1 on the pressed plate, an icon 3 : 1. Color is a hint on top of the icon and the text, never the only sign.

# For a program that uses the kit
- Bindings stay: `SToggle { isOn: config.dark; onToggled: on => config.dark = on }`. The control writes its own value past the binding, so nothing has to be bound again in the handler (old code that does goes on working). A page that does not write the value into its model keeps what the user has chosen until the model changes. A `var` (`selection`, `selections`, `value` of STextField) must be written in the handler itself, not later; when the page changes nothing there, the binding rests until the next choice.
- A menu, a list of suggestions and the find bar are made when they open. `SMenu.panelAt(0)`, `SSearchField.popup` and `STextEditor.finder` are null before that; `SMenu.surface` is the menu itself, which is never visible, so `surface.visible` tells whether something is on the screen.
- `liquidTrack` of a plain SToggle and SSlider is null at rest.
- Results that a page shows itself under an SSearchField: `onKeyPressed: event => { … event.accepted = true; }` for the arrows.
- A live chart: `SChart { animateChanges: false }`, else it draws every frame between two values.
- STable: `flexible: true` in a column gives it the room the others leave. `animateChanges: false` for rows that come every second, `asynchronousImages: false` for pictures from a theme of icons.
- Words of the kit go through `Theme.tr("…")`, with `%1` for values. Another language: `Theme.translate = text => dictionary[text] ?? text`.
- Bold text: `SText { weight: 700 }`, not `font.weight` or `font.bold`. A family without a `wght` axis: `Theme.fontVariable = false`.
- An alert, sheet or popover in a Loader: unload it on `onClosed`, not when `visible` is false.
- `design: "glass"` over a picture: without the full effect (contrast, less transparency or motion) the track is solid, `Theme.overPicture(fill)`.
- STable: `image: row => source` in a column puts a picture before the text, `icon: row => name` a symbol.
- A handler with another `parent` must never get null, not even while it is created: `parent: root.home ?? root`. Otherwise the garbage collector may take it.
- `Theme.glassFill` below 0.94 is only for windows with nothing of their own under the glass: the compositor blurs what is behind the window, not the content of the window, so text would show through sharp. Over own content set `opaque: true` (SMenu, SMenuButton, SPopUpButton, SPicker, SContextMenu, SAlert, SPopover, SSheet, SGlass, SGlassMorph) or give a `backdrop`. What lies over another alert or sheet is solid by itself.
- Colors of another theme: `Theme.colors = { label, windowBg, contentBg, groupedBg, raisedBg, controlBg, destructive, success, link }`, any of them; the accent is `Theme.customAccent`.
- A button that must not take the focus from a field: `focusOnPress: false`. The same for SToggle, SSlider and SPicker. A small control: `reach` px around it take a press too.
- A scroll bar for an own Flickable or ListView: `SScrollBar { flickable: list; anchors { right: list.right; top: list.top; bottom: list.bottom } }`, next to the list, not in it.
- Symbols need the font Material Symbols Rounded. Own copy: `Theme.symbolFont = loader.name` of a FontLoader. Without it SIcon shows plain characters.
- Return in an alert presses the default button, but the focused one after Tab. For what cannot be undone give `isDefault` to no button that destroys.
- Cursors: a hand over what can be pressed, a beam over text, "not allowed" over what is disabled (`SForbidden`). `cursorShape` of an SControl changes it. A MouseArea without `cursorShape` sets an arrow and hides the cursor of everything below it: give one over a field or a button `cursorShape: undefined`, a cover of a popup `Qt.ArrowCursor`. An own part that is no SControl: put `SForbiddenArea {}` into it.
- An alert whose answer is checked first: `keepsOpen: true` in the action, then `dismiss()`.
- What follows the pointer must compare the place first: Qt repeats the hover after every frame, and a clock started by it draws for ever.
- A shadow is `SShadow`, never `RectangularShadow`: Qt leaves 3-4 KB of each behind. A handler with the `parent` of another item goes back before the end: `Component.onDestruction: hover.parent = root`. A shell opens and closes the same things all day.
- The value of a slider while it is moved: `SSlider { valueText: v => "…" }`, not an SHelpTag, which stays where it came. An own control that is dragged: `SValueTag { knob: …; saying: …; text: … }`.
