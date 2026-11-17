import QtQuick
import "SFieldTools.js" as Tools

/**
 * TextEditor(text:). Tab types a tab, Shift+Tab and Ctrl+Tab leave.
 * .findNavigator(isPresented:): Ctrl+F or Command+F, Ctrl+G and Ctrl+Shift+G go through the matches.
 * The side of the text follows its language: Arabic and Hebrew start at the right.
 */
FocusScope {
    id: root
    property string text
    property string title
    property string prompt
    property string textEditorStyle: "automatic" // automatic, plain
    property string fontFamily: Theme.fontFamily
    property string textStyle: "body"
    property real lineSpacing: 0
    property int characterLimit: 0
    property bool readOnly: false
    property bool findDisabled: false
    property bool replaceDisabled: false
    property bool findPresented: false
    property color tint: Theme.accent
    property real contentMargin: textEditorStyle === "plain" ? 0 : 10
    readonly property alias input: edit
    readonly property SFieldFindBar finder: bar.item // null until something is looked for the first time
    signal edited

    function clear(): void { edit.remove(0, edit.length); }
    function insert(s: string): void { edit.remove(edit.selectionStart, edit.selectionEnd); edit.insert(edit.cursorPosition, s); }
    // Replacing everything is one step for a person, though the document counts many
    property var batches: []
    function undo(): void {
        const batch = batches.find(b => b.after === edit.text);
        edit.undo();
        if (batch) for (let i = 0; i < 10000 && edit.canUndo && edit.text !== batch.before; i++) edit.undo();
    }
    function redo(): void {
        const batch = batches.find(b => b.before === edit.text);
        const undone = edit.text;
        edit.redo();
        if (batch && edit.text !== undone) for (let i = 0; i < 10000 && edit.canRedo && edit.text !== batch.after; i++) edit.redo();
    }

    // Find
    property string query
    property bool matchCase: false
    property int match: -1
    readonly property var matches: {
        if (!findPresented || query === "") return [];
        const where = matchCase ? edit.text : edit.text.toLowerCase(), what = matchCase ? query : query.toLowerCase(), found = [];
        for (let i = where.indexOf(what); i >= 0 && found.length < 2000; i = where.indexOf(what, i + what.length)) found.push(i);
        return found;
    }
    onMatchesChanged: if (match >= matches.length) match = matches.length - 1
    function find(): void {
        if (findDisabled) return;
        if (edit.selectedText && edit.selectedText.length < 80 && !/[\n\u2029]/.test(edit.selectedText)) query = edit.selectedText;
        findPresented = true;
        findNear();
        Qt.callLater(bar.item.focusQuery);
    }
    function findNear(): void { const i = matches.findIndex(p => p >= edit.selectionStart); show(i < 0 ? 0 : i); }
    function findNext(step: int): void { if (matches.length) show((match + step + matches.length) % matches.length); }
    function show(i: int): void {
        match = matches.length ? Math.max(0, i) : -1;
        if (match < 0) return;
        edit.select(matches[match], matches[match] + query.length);
        reveal(edit.positionToRectangle(matches[match]), 40);
    }
    function dismissFind(): void { findPresented = false; edit.forceActiveFocus(); }
    function replace(by: string): void {
        if (match < 0 || readOnly) return;
        const p = matches[match], n = query.length;
        edit.remove(p, p + n);
        edit.insert(p, by);
        edit.cursorPosition = p + by.length;
        findNear();
    }
    function replaceAll(by: string): int {
        if (readOnly) return 0;
        const all = matches, n = query.length, before = edit.text;
        for (let i = all.length - 1; i >= 0; i--) { edit.remove(all[i], all[i] + n); edit.insert(all[i], by); }
        if (all.length) batches = [...batches.slice(-9), { before: before, after: edit.text }];
        return all.length;
    }
    function reveal(r: rect, room: real): void {
        if (r.y - room < scroll.contentY) scroll.contentY = Math.max(0, r.y - room);
        else if (r.y + r.height + room > scroll.contentY + scroll.height) scroll.contentY = Math.max(0, Math.min(scroll.contentHeight - scroll.height, r.y + r.height + room - scroll.height));
    }

    onFindPresentedChanged: if (findPresented) bar.active = true
    onTextChanged: if (edit.text !== text) edit.text = text
    onActiveFocusChanged: if (!activeFocus) { menu.item?.close(); edit.focus = true; }
    implicitWidth: 360
    implicitHeight: 140
    opacity: enabled || (parent && !parent.enabled) ? 1 : Theme.disabledOpacity

    SFieldFrame {
        id: frame
        anchors.fill: parent
        style: root.textEditorStyle === "plain" ? "plain" : "roundedBorder"
        focused: edit.activeFocus
        readOnly: root.readOnly
        pointed: hover.hovered && root.enabled
        HoverHandler { id: hover }
        Item { // The bar comes from the top edge and leaves to it
            id: slot
            property real shown: root.findPresented ? bar.item?.implicitHeight ?? 0 : 0
            x: 1; y: 1
            width: parent.width - 2
            height: shown
            clip: true
            visible: shown > 0.5
            Behavior on shown { SSpring { response: 0.3 } }
            Loader { id: bar; active: false; width: parent.width; y: parent.height - height; enabled: root.findPresented; sourceComponent: SFieldFindBar { editor: root; radius: frame.radius - 1 } }
        }
        Flickable {
            id: scroll
            anchors { fill: parent; topMargin: slot.height + 1; bottomMargin: root.characterLimit > 0 ? counter.height + 6 : 1; leftMargin: 1; rightMargin: 1 }
            contentWidth: width
            contentHeight: edit.height
            boundsBehavior: Flickable.StopAtBounds
            pressDelay: 0
            interactive: false // A drag selects text; the wheel and the scroll bar scroll
            clip: true
            WheelHandler {
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                onWheel: e => {
                    const range = scroll.contentHeight - scroll.height, by = e.pixelDelta.y || e.angleDelta.y * 0.5;
                    const next = Math.max(0, Math.min(range, scroll.contentY - by));
                    e.accepted = range > 0 && next !== scroll.contentY; // At the end the page goes on
                    if (e.accepted) scroll.contentY = next;
                }
            }
            Repeater { // Under the text
                model: root.matches
                Repeater {
                    id: spot
                    required property int modelData
                    required property int index
                    readonly property bool current: index === root.match
                    model: { // A match can go on in the next line
                        edit.width; edit.contentHeight;
                        const parts = [], end = Math.min(edit.length, spot.modelData + root.query.length);
                        if (spot.modelData >= end) return parts; // The text has just become shorter
                        let from = spot.modelData, r = edit.positionToRectangle(from);
                        for (let p = from + 1; p <= end; p++) {
                            const q = edit.positionToRectangle(p);
                            if (q.y > r.y + 1) { const l = edit.positionToRectangle(p - 1); parts.push({ x: Math.min(r.x, l.x), y: r.y, w: Math.abs(l.x - r.x), h: r.height }); r = q; from = p; }
                            else if (p === end) parts.push({ x: Math.min(r.x, q.x), y: r.y, w: Math.abs(q.x - r.x), h: r.height });
                        }
                        return parts;
                    }
                    Rectangle {
                        required property var modelData
                        x: modelData.x - 1; y: modelData.y; width: modelData.w + 2; height: modelData.h
                        radius: 3
                        color: spot.current ? Theme.yellow : Qt.alpha(Theme.yellow, 0.3)
                    }
                }
            }
            TextEdit {
                id: edit
                width: scroll.width
                height: Math.max(implicitHeight, scroll.height)
                focus: true
                activeFocusOnTab: root.enabled
                topPadding: root.contentMargin * 0.8; bottomPadding: topPadding
                leftPadding: root.contentMargin; rightPadding: root.contentMargin + 4
                text: root.text
                tabStopDistance: 28 * Theme.textScale
                textFormat: TextEdit.PlainText
                wrapMode: TextEdit.Wrap
                readOnly: root.readOnly
                font.family: root.fontFamily
                font.pixelSize: Theme.textSize(root.textStyle)
                color: Theme.label
                selectByMouse: true
                persistentSelection: root.findPresented
                // The current match is yellow with dark letters, in both themes
                selectionColor: root.findPresented && root.match >= 0 && selectionStart === root.matches[root.match] ? Theme.yellow : Theme.textSelection
                selectedTextColor: root.findPresented && root.match >= 0 && selectionStart === root.matches[root.match] ? "#1d1d1f" : Theme.label
                renderType: Text.NativeRendering
                cursorDelegate: SFieldCaret { input: edit; tint: root.tint }
                onTextChanged: if (root.text !== text) { Theme.write(root, "text", text); root.edited(); }
                onCursorRectangleChanged: if (activeFocus) Qt.callLater(() => root.reveal(edit.cursorRectangle, 4))
                Keys.onShortcutOverride: e => { if (root.isFind(e)) e.accepted = true; } // Before the search of the window
                Keys.onPressed: e => root.handleKey(e)
                Accessible.role: Accessible.EditableText
                Accessible.name: root.title || root.prompt
                Accessible.multiLine: true
                Accessible.readOnly: root.readOnly
            }
            SText {
                x: edit.leftPadding; y: edit.topPadding
                width: edit.width - edit.leftPadding - edit.rightPadding
                visible: edit.text === "" && edit.preeditText === ""
                text: root.prompt
                color: Theme.placeholder
                font.family: root.fontFamily
                font.pixelSize: edit.font.pixelSize
                wrapMode: Text.WordWrap
                Accessible.ignored: true
            }
            SFieldScroller { flickable: scroll }
        }
        SText {
            id: counter
            visible: root.characterLimit > 0
            anchors { right: parent.right; bottom: parent.bottom; rightMargin: 10; bottomMargin: 5 }
            text: `${edit.length} / ${root.characterLimit}`
            style: "subheadline"
            font.features: ({ tnum: 1 })
            color: edit.length > root.characterLimit ? Theme.destructive : Theme.label2
        }
        MouseArea {
            anchors { fill: scroll }
            acceptedButtons: Qt.RightButton
            cursorShape: undefined // Without this every MouseArea sets an arrow over what is below
            onPressed: e => { edit.forceActiveFocus(Qt.MouseFocusReason); const p = mapToItem(frame, e.x, e.y); menu.active = true; menu.item.popup(p.x, p.y); }
        }
        Loader { id: menu; active: false; sourceComponent: SFieldMenu { parent: frame; input: edit } } // From the first press of the right button
    }
    function isFind(e): bool { return !findDisabled && e.key === Qt.Key_F && !!(e.modifiers & (Qt.ControlModifier | Qt.MetaModifier)) && !(e.modifiers & Qt.AltModifier); }
    function handleKey(e): void {
        const ctrl = e.modifiers & (Qt.ControlModifier | Qt.MetaModifier), shift = e.modifiers & Qt.ShiftModifier;
        if (menu.item?.handleKey(e)) return;
        if (isFind(e)) find();
        else if (ctrl && e.key === Qt.Key_G && findPresented) findNext(shift ? -1 : 1);
        else if (ctrl && e.key === Qt.Key_Z && !readOnly) shift ? redo() : undo();
        else if (ctrl && e.key === Qt.Key_Y && !readOnly) redo();
        else if (e.key === Qt.Key_Escape && findPresented) dismissFind();
        else if (e.key === Qt.Key_Backtab || (e.key === Qt.Key_Tab && (ctrl || readOnly))) {
            const forward = e.key === Qt.Key_Tab;
            edit.nextItemInFocusChain(forward)?.forceActiveFocus(forward ? Qt.TabFocusReason : Qt.BacktabFocusReason);
        } else { Tools.handleKey(e, edit, false); return; }
        e.accepted = true;
    }
    SForbiddenArea {}
}
