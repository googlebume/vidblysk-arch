import QtQuick
import "SFieldTools.js" as Tools

/**
 * NSTokenField. Enter, comma, semicolon and leaving the field turn the text into a token.
 * Left goes to the tokens, Shift extends, Backspace selects and then removes, a double click gives the text back, drag reorders.
 */
FocusScope {
    id: root
    property var tokens: [] // Strings
    property string title
    property string prompt
    property var suggestions: [] // Strings, shown while typing
    property string controlSize: "regular"
    property color tint: Theme.accent
    property bool readOnly: false
    property bool isRequired: false
    property var validator: null // validator(text) returns what is wrong with a new token, or ""
    property string error
    property string hint
    property bool reservesMessage: true
    readonly property string problem: isRequired && tokens.length === 0 ? Theme.tr("Додайте хоча б одне значення") : ""
    readonly property string message: error || refusal || (touched ? problem : "")
    property bool touched: false
    property string refusal
    readonly property bool invalid: message !== ""
    readonly property alias input: line
    readonly property alias text: line.text
    readonly property bool isPresented: list.shown
    property int anchor: -1 // Selection of tokens: from anchor to head
    property int head: -1
    readonly property int from: Math.min(anchor, head)
    readonly property int to: Math.max(anchor, head)
    readonly property var m: Theme.metrics(controlSize)
    signal changed

    function add(raw: string): bool {
        const t = raw.trim();
        if (t === "") return true;
        if (tokens.some(x => Tools.fold(x) === Tools.fold(t))) { refusal = Theme.tr("%1 вже є").arg(t); return false; }
        const wrong = validator ? validator(t) : "";
        if (wrong) { refusal = wrong; return false; }
        refusal = "";
        tokens = [...tokens, t];
        changed();
        return true;
    }
    function remove(first: int, last: int): void {
        if (readOnly || first < 0) return;
        tokens = tokens.filter((x, i) => i < first || i > last);
        select(-1);
        changed();
    }
    function select(i: int): void { anchor = i; head = i; }
    function edit(i: int): void { if (readOnly) return; take(); const t = tokens[i]; remove(i, i); line.text = t; line.forceActiveFocus(); }
    function take(): bool { // The typed text becomes tokens
        const rest = line.text.split(/[,;\n]/).filter(p => !add(p));
        line.text = rest.join(", ").trim();
        list.close();
        return rest.length === 0;
    }
    function validate(): bool { touched = true; return problem === ""; }
    onProblemChanged: if (problem === "") touched = false
    property Item form: null
    property bool ready: false
    Component.onCompleted: { sync(); Qt.callLater(() => ready = true); form = Tools.ancestor(root, "isForm"); form?.addField(root); }
    Component.onDestruction: form?.removeField(root)

    // Delegates live as long as their token, so that they can move
    ListModel { id: names }
    onTokensChanged: sync()
    function sync(): void {
        for (let i = names.count - 1; i >= 0; i--) if (tokens.indexOf(names.get(i).name) < 0) {
            const chip = chips.itemAt(i);
            if (chip && visible && !Theme.reduceMotion) ghost.createObject(area, { x: chip.x, y: chip.y, width: chip.width, text: chip.text });
            names.remove(i);
        }
        tokens.forEach((t, i) => {
            let at = -1;
            for (let j = i; j < names.count; j++) if (names.get(j).name === t) { at = j; break; }
            if (at < 0) names.insert(i, { name: t }); else if (at !== i) names.move(at, i, 1);
        });
        while (names.count > tokens.length) names.remove(names.count - 1);
        place();
    }
    Component { // A removed token shrinks away on its place, the way it came
        id: ghost
        Item {
            id: gone
            property real there: 1
            property string text
            height: root.step - 4
            SFieldToken { m: root.m; tint: root.tint; text: gone.text; width: gone.width; Accessible.ignored: true }
            z: -1; scale: 0.4 + 0.6 * there; opacity: there
            onThereChanged: if (there < 0.02) destroy()
            Behavior on there { SSpring { response: 0.24; epsilon: 0.005 } }
            Component.onCompleted: there = 0
        }
    }
    // Lays the tokens in lines. Positions are plain data: a token springs to its place unless it is under the pointer
    property var spots: []
    property point end: Qt.point(0, 0)
    property int lines: 1
    readonly property real step: Math.round(m.height * 0.72) + 4
    function place(): void {
        const found = [], gap = 4, room = area.width;
        let x = 0, row = 0;
        for (let i = 0; i < names.count; i++) {
            const w = Math.min(room, chips.itemAt(i)?.implicitWidth ?? 0);
            if (x > 0 && x + w > room) { x = 0; row++; }
            found.push({ x: x, y: row * step });
            x += w + gap;
        }
        const wanted = Math.min(room, Math.max(60, line.contentWidth + 8));
        if (x > 0 && x + wanted > room) { x = 0; row++; }
        spots = found;
        end = Qt.point(x, row * step);
        lines = row + 1;
    }

    implicitWidth: 320
    implicitHeight: frame.height + (reservesMessage || invalid ? note.height + 4 : 0)
    opacity: enabled || (parent && !parent.enabled) ? 1 : Theme.disabledOpacity
    onActiveFocusChanged: if (!activeFocus) { if (line.text !== "") { touched = true; take(); } select(-1); list.close(); }

    SFieldFrame {
        id: frame
        width: parent.width
        height: Math.max(root.m.height, root.lines * root.step - 4 + 2 * area.y)
        m: root.m
        focused: root.activeFocus
        invalid: root.invalid
        readOnly: root.readOnly
        pointed: hover.hovered && root.enabled
        Behavior on height { enabled: root.activeFocus; SSpring { response: 0.28 } }
        HoverHandler { id: hover }
        MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onPressed: { root.select(-1); line.forceActiveFocus(Qt.MouseFocusReason); } }
        Item {
            id: area
            x: 5
            y: Math.round((root.m.height - root.step + 4) / 2)
            width: parent.width - 10
            height: parent.height - 2 * y
            onWidthChanged: root.place()
            Repeater {
                id: chips
                model: names
                onItemAdded: Qt.callLater(root.place)
                SFieldToken {
                    id: chip
                    required property int index
                    required property string name
                    readonly property var spot: root.spots[index] ?? { x: 0, y: 0 }
                    property bool settled: false // New tokens appear in place, they do not fly in from the corner
                    text: name
                    m: root.m
                    tint: root.tint
                    width: Math.min(implicitWidth, area.width)
                    selected: index >= root.from && index <= root.to && root.from >= 0
                    pressed: mouse.pressed
                    hovered: mouse.containsMouse
                    lifted: mouse.drag2
                    z: lifted ? 5 : 0
                    fresh: root.ready && !settled
                    onImplicitWidthChanged: root.place()
                    Component.onCompleted: Qt.callLater(() => { if (chip) chip.settled = true; })
                    Binding { target: chip; property: "x"; value: chip.spot.x; when: !mouse.drag2; restoreMode: Binding.RestoreNone }
                    Binding { target: chip; property: "y"; value: chip.spot.y; when: !mouse.drag2; restoreMode: Binding.RestoreNone }
                    Behavior on x { enabled: chip.settled && !mouse.drag2 && !Theme.reduceMotion; SSpring { response: 0.3; dampingFraction: 0.82 } }
                    Behavior on y { enabled: chip.settled && !mouse.drag2 && !Theme.reduceMotion; SSpring { response: 0.3; dampingFraction: 0.82 } }
                    MouseArea {
                        id: mouse
                        property bool drag2: false
                        cursorShape: drag2 ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                        property point grab
                        property point start
                        anchors.fill: parent
                        hoverEnabled: true
                        preventStealing: true
                        enabled: root.enabled
                        onPressed: e => {
                            line.forceActiveFocus(Qt.MouseFocusReason);
                            if (e.modifiers & Qt.ShiftModifier && root.anchor >= 0) root.head = chip.index; else root.select(chip.index);
                            grab = Qt.point(e.x, e.y);
                            start = mapToItem(area, e.x, e.y);
                        }
                        onPositionChanged: e => {
                            if (!pressed || root.readOnly) return;
                            const p = mapToItem(area, e.x, e.y);
                            if (!drag2 && Math.hypot(p.x - start.x, p.y - start.y) < 5) return;
                            drag2 = true;
                            // Gives way a little at the edge, but never leaves the field
                            const hold = (v, high) => v < 0 ? -3 * (1 - Math.exp(v / 30)) : v > high ? high + 3 * (1 - Math.exp((high - v) / 30)) : v;
                            chip.x = hold(p.x - grab.x, Math.max(0, area.width - chip.width));
                            chip.y = hold(p.y - grab.y, Math.max(0, area.height - chip.height));
                            let best = chip.index, near = 1e9; // The free place nearest to the middle of the token
                            for (let i = 0; i < names.count; i++) {
                                const s = root.spots[i], w = chips.itemAt(i).width;
                                const d = Math.abs(s.x + w / 2 - chip.x - chip.width / 2) + 3 * Math.abs(s.y - chip.y);
                                if (d < near) { near = d; best = i; }
                            }
                            if (best !== chip.index) { names.move(chip.index, best, 1); root.select(chip.index); root.place(); }
                        }
                        onReleased: drop()
                        onCanceled: drop()
                        function drop(): void {
                            if (!drag2) return;
                            drag2 = false;
                            const order = [];
                            for (let i = 0; i < names.count; i++) order.push(names.get(i).name);
                            root.tokens = order;
                            root.changed();
                        }
                        onDoubleClicked: root.edit(chip.index)
                    }
                }
            }
            TextInput {
                id: line
                x: root.end.x + (root.tokens.length ? 1 : 4)
                y: root.end.y
                width: Math.max(10, area.width - x)
                height: root.step - 4
                focus: true
                activeFocusOnTab: root.enabled
                clip: true
                readOnly: root.readOnly
                cursorVisible: activeFocus && root.from < 0
                font.family: Theme.fontFamily
                font.pixelSize: root.m.font
                color: Theme.label
                selectionColor: Theme.textSelection
                selectedTextColor: Theme.label
                selectByMouse: true
                verticalAlignment: TextInput.AlignVCenter
                renderType: Text.NativeRendering
                cursorDelegate: SFieldCaret { input: line; tint: root.tint; visible: line.activeFocus && root.from < 0 }
                onContentWidthChanged: root.place()
                onTextEdited: {
                    root.refusal = "";
                    if (root.from >= 0) { const typed = text; root.remove(root.from, root.to); text = typed; } // Typing replaces selected tokens
                    if (/[,;]/.test(text)) { root.take(); return; }
                    const t = Tools.fold(text.trim());
                    list.items = t === "" ? [] : root.suggestions.filter(s => root.tokens.indexOf(s) < 0 && Tools.fold(s).split(/\s+/).concat(Tools.fold(s)).some(w => w.startsWith(t))).map(s => ({ title: s }));
                    if (list.items.length) { list.show(); list.current = 0; } else list.close();
                }
                Keys.onPressed: e => root.handleKey(e)
                Accessible.role: Accessible.EditableText
                Accessible.name: root.title
                Accessible.description: root.message || root.tokens.join(", ")
            }
            SText {
                x: 4; height: root.step - 4; width: area.width - 8
                visible: root.tokens.length === 0 && line.text === ""
                text: root.prompt || root.title
                color: Theme.placeholder
                font.pixelSize: root.m.font
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideRight
                Accessible.ignored: true
            }
        }
        SFieldPopup {
            id: list
            parent: frame
            controlSize: root.controlSize
            onChosen: (i, item) => { line.text = ""; root.add(item.title); line.forceActiveFocus(); }
        }
    }
    function handleKey(event): void {
        if (list.handleKey(event)) return;
        const last = tokens.length - 1, shift = event.modifiers & Qt.ShiftModifier, atStart = line.cursorPosition === 0 && line.selectedText === "";
        const go = i => { if (shift && anchor >= 0) head = Math.max(0, Math.min(last, i)); else select(i > last ? -1 : Math.max(0, i)); };
        const erase = event.key === Qt.Key_Backspace || event.key === Qt.Key_Delete;
        if (from >= 0) {
            if (event.key === Qt.Key_Left) go(head - 1);
            else if (event.key === Qt.Key_Right) go(head + 1);
            else if (event.key === Qt.Key_Home) go(0);
            else if (event.key === Qt.Key_End || event.key === Qt.Key_Escape) select(-1);
            else if (erase) remove(from, to);
            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) edit(from);
            else if (event.matches(StandardKey.Copy)) { clipboard.text = tokens.slice(from, to + 1).join(", "); clipboard.selectAll(); clipboard.copy(); }
            else return;
        } else if (event.matches(StandardKey.SelectAll) && line.text === "" && last >= 0) { anchor = 0; head = last; }
        else if ((event.key === Qt.Key_Left || event.key === Qt.Key_Backspace) && atStart && last >= 0) select(last);
        else if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && line.text.trim() !== "") take();
        else { Tools.handleKey(event, line, false); return; }
        event.accepted = true;
    }
    TextEdit { id: clipboard; visible: false }
    SText {
        id: note
        anchors { top: frame.bottom; topMargin: 4 }
        width: parent.width
        height: Math.max(implicitHeight, Math.ceil(Theme.textSize("subheadline") * 1.3))
        visible: root.reservesMessage || root.invalid
        text: root.message || root.hint
        style: "subheadline"
        wrapMode: Text.WordWrap
        color: root.invalid ? Theme.destructive : Theme.label2
    }
    SForbiddenArea {}
}
