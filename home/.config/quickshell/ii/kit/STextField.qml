import QtQuick
import "SFieldTools.js" as Tools

/**
 * TextField(title, text: $text, prompt:, axis:).
 * textFieldStyle: automatic/roundedBorder, squareBorder, plain. borderShape (.textInputBorderShape): automatic, roundedRectangle, capsule
 * format + value: TextField(value:format:). The message under the field has its place from the start, so that nothing jumps.
 */
FocusScope {
    id: root
    property string text
    property string title // Accessible name. Also the placeholder, when there is no prompt
    property string prompt
    property string textFieldStyle: "automatic"
    property string borderShape: "automatic"
    property string axis: "horizontal" // vertical: grows with the text. Enter submits, Shift+Enter starts a line
    property var lineLimit: [1, 5] // [from, to] lines for the vertical axis
    property string controlSize: "regular"
    property string icon
    property string prefix
    property string suffix
    property bool clearButton: false
    property bool readOnly: false
    property bool working: false // Something is being checked elsewhere
    property bool valid: false // The check went well: a green mark
    property bool showsStatus: working || valid // Keeps the place of the mark, also set it when you will check later
    property bool isRequired: false
    property int characterLimit: 0 // Soft: nothing is thrown away, the field says how much is too much
    property string submitLabel: "return" // return, done, go, join, next, route, search, send, continue
    property bool submitButton: false // Shows the submit label as a button inside the field
    property int echoMode: TextInput.Normal
    property int inputMethodHints: Qt.ImhNone
    property bool autocorrectionDisabled: false
    property int alignment: Text.AlignLeft // .multilineTextAlignment
    property bool monospacedDigit: format !== ""
    property color tint: Theme.accent

    // TextField(value:format:)
    property string format: "" // integer, number, currency, percent
    property var value: null // null while empty or not a number
    property real minimum: -Infinity
    property real maximum: Infinity
    property int decimals: 2
    property string currencySymbol: "₴"
    property var numberLocale: Qt.locale()

    // Validation. `validator(text)` returns what is wrong or "". Shown after leaving the field, gone as soon as it is fixed
    property var validator: null
    property bool validatesWhileTyping: false
    property string error // From outside: the answer of a server
    property string hint
    property string notice // Takes the place of the hint for a while: Caps Lock
    property bool reservesMessage: hint !== "" || validator !== null || format !== "" || characterLimit > 0 || isRequired
    property bool touched: false
    readonly property int excess: characterLimit > 0 ? Math.max(0, text.length - characterLimit) : 0
    readonly property string problem: {
        if (text.trim() === "") return isRequired ? Theme.tr("Заповніть це поле") : "";
        if (excess > 0) return Theme.tr("Зайвих символів: %1").arg(excess);
        if (format !== "") {
            const n = read(text);
            if (isNaN(n)) return Theme.tr("Введіть число");
            if (format === "integer" && n !== Math.round(n)) return Theme.tr("Введіть ціле число");
            if (n < minimum) return Theme.tr("Не менше ніж %1").arg(write(minimum));
            if (n > maximum) return Theme.tr("Не більше ніж %1").arg(write(maximum));
        }
        return validator ? validator(text) : "";
    }
    readonly property string message: error || (touched || validatesWhileTyping || excess > 0 ? problem : "")
    readonly property bool invalid: message !== ""

    property alias accessories: accessories.data // More things at the end of the field
    property alias leadingItems: leading.data // Tokens
    property alias frame: frame
    readonly property Item input: holder.item?.editor ?? null
    readonly property bool multiline: axis === "vertical"
    readonly property bool hovered: hover.hovered && enabled
    readonly property bool menuOpen: menu.item?.shown ?? false
    readonly property var m: Theme.metrics(controlSize)
    readonly property string shownPrompt: prompt || title
    readonly property bool bare: textFieldStyle === "plain"
    signal submitted
    signal edited(bool inserted) // A person changed the text
    signal committed // Enter, or the focus left after an edit
    signal keyPressed(var event) // Before the field looks at it

    function read(s: string): real { const n = Tools.parseNumber(s, numberLocale); return format === "percent" ? n / 100 : n; }
    function write(v): string { return Tools.formatNumber(v, format, decimals, numberLocale, currencySymbol); }
    function validate(): bool { touched = true; return !problem && !error; }
    function clear(): void { if (!input) return; input.remove(0, input.length); input.forceActiveFocus(); }
    function selectAll(): void { input?.selectAll(); }
    function commit(): void {
        if (dirty) touched = true;
        dirty = false;
        if (format !== "" && !problem && value !== null) Theme.write(root, "text", write(value));
        committed();
        const typed = value;
        syncing = true;
        kept.release();
        syncing = false;
        if (value !== typed && format !== "") rewrite(); // The page took another one
    }
    SKeep { id: kept; of: root; name: "value"; root.value: kept.next } // While something is typed the binding of the page waits
    function rewrite(): void { syncing = true; Theme.write(root, "text", write(value)); syncing = false; }
    function submit(): void { dirty = true; commit(); submitted(); }

    function leave(event): void { // A growing field is still a field: Tab goes to the next one
        if (event.key !== Qt.Key_Tab && event.key !== Qt.Key_Backtab) return;
        const forward = event.key === Qt.Key_Tab;
        input.nextItemInFocusChain(forward)?.forceActiveFocus(forward ? Qt.TabFocusReason : Qt.BacktabFocusReason);
        event.accepted = true;
    }

    property bool dirty: false
    property bool typing: false
    property bool syncing: false
    onTextChanged: {
        if (input && input.text !== text) { input.text = text; if (!input.activeFocus && !multiline) input.cursorPosition = 0; }
        if (format === "" || syncing) return;
        const n = read(text);
        syncing = true;
        kept.put(isNaN(n) ? null : n);
        if (!dirty) kept.release();
        syncing = false;
    }
    onValueChanged: {
        if (format !== "" && !syncing) rewrite();
    }
    onProblemChanged: if (problem === "") touched = false
    onActiveFocusChanged: if (!activeFocus) { if (dirty) commit(); menu.item?.close(); holder.focus = true; } // Next time it starts in the text, not in a button
    function takeText(): void { // From the editor
        if (!input || input.text === text) return;
        const inserted = input.length > text.length || typing; // A letter over a selection makes the text shorter
        dirty = true;
        Theme.write(root, "text", input.text); // The binding of the page stays
        edited(inserted);
    }
    function handleKey(event): void {
        typing = event.text.length > 0 && event.text >= " " && event.key !== Qt.Key_Delete;
        if (menu.item?.handleKey(event)) return;
        keyPressed(event);
        if (event.accepted) return;
        if (Tools.handleKey(event, input, echoMode !== TextInput.Normal)) return;
        if (event.key !== Qt.Key_Return && event.key !== Qt.Key_Enter) return;
        if (multiline && event.modifiers & (Qt.ShiftModifier | Qt.AltModifier)) { input.insert(input.cursorPosition, "\n"); event.accepted = true; return; }
        // Goes on to the form around the field, so that Enter can press its default button
        submit();
        if (multiline) { event.accepted = true; Tools.ancestor(root, "isForm")?.submit(); }
    }

    property Item form: null
    Component.onCompleted: { form = Tools.ancestor(root, "isForm"); form?.addField(root); if (format !== "" && value !== null) rewrite(); }
    Component.onDestruction: form?.removeField(root)

    implicitWidth: 200
    implicitHeight: frame.height + (reservesMessage || invalid ? note.height + 4 : 0)
    opacity: enabled || (parent && !parent.enabled) ? 1 : Theme.disabledOpacity

    SFieldFrame {
        id: frame
        readonly property real target: root.multiline && holder.item ? Math.max(root.m.height, holder.item.wanted + 2 * Math.round((root.m.height - holder.item.lineHeight) / 2)) : root.m.height
        width: parent.width
        height: target
        Behavior on height { enabled: root.activeFocus; SSpring { response: 0.25 } }
        style: root.bare ? "plain" : root.textFieldStyle === "squareBorder" ? "squareBorder" : "roundedBorder"
        borderShape: root.borderShape
        m: root.m
        focused: root.input?.activeFocus ?? false // Not while a button inside has it
        invalid: root.invalid
        readOnly: root.readOnly
        pointed: root.hovered
        HoverHandler { id: hover }
        MouseArea { // The icon and the padding belong to the field too
            anchors.fill: parent
            cursorShape: Qt.IBeamCursor
            onPressed: root.input.forceActiveFocus(Qt.MouseFocusReason)
        }
        Row {
            id: leading0
            x: root.bare ? 0 : Math.round(root.m.padding * (root.borderShape === "capsule" ? 0.85 : 0.65))
            height: root.m.height
            spacing: 5
            SIcon { visible: root.icon !== ""; anchors.verticalCenter: parent.verticalCenter; name: root.icon; size: root.m.icon; color: Theme.label2 }
            Row { id: leading; anchors.verticalCenter: parent.verticalCenter; spacing: 3; visible: children.length > 0 } // Not by width: hidden it would never get one
            SText { visible: root.prefix !== ""; anchors.verticalCenter: parent.verticalCenter; text: root.prefix; level: "secondary"; font.pixelSize: root.m.font }
        }
        Loader {
            id: holder
            focus: true
            x: leading0.x + (leading0.width > 0 ? leading0.width + 5 : 0)
            width: Math.max(10, trailing.x - x - (trailing.width > 0 ? 5 : 0))
            height: root.multiline ? frame.target : root.m.height
            sourceComponent: root.multiline ? tall : single
        }
        SText {
            x: holder.x
            width: holder.width
            height: root.m.height
            visible: root.text === "" && !(root.input?.preeditText ?? "")
            text: root.shownPrompt
            color: Theme.placeholder
            font.pixelSize: root.m.font
            horizontalAlignment: root.alignment
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
            Accessible.ignored: true
        }
        Row {
            id: trailing
            anchors { right: parent.right; rightMargin: root.bare ? 0 : Math.round(root.m.padding * 0.5); bottom: parent.bottom }
            height: root.m.height
            spacing: 3
            SText { visible: root.suffix !== ""; anchors.verticalCenter: parent.verticalCenter; text: root.suffix; level: "secondary"; font.pixelSize: root.m.font; rightPadding: 3 }
            Loader {
                visible: root.showsStatus
                active: visible
                sourceComponent: Item {
                    implicitWidth: root.m.icon; implicitHeight: root.m.height
                    SSpinner { anchors.centerIn: parent; visible: root.working; size: root.m.icon - 2 }
                    SIcon {
                        anchors.centerIn: parent
                        visible: !root.working && (root.invalid || root.valid)
                        name: root.invalid ? "error" : "check_circle"; filled: true; size: root.m.icon
                        color: root.invalid ? Theme.destructive : Theme.success
                        scale: visible || Theme.reduceMotion ? 1 : 0.3 // Pops in
                        Behavior on scale { SSpring { response: 0.34; dampingFraction: 0.5; epsilon: 0.001 } }
                        Accessible.ignored: false
                        Accessible.name: root.invalid ? Theme.tr("Помилка") : Theme.tr("Перевірено")
                    }
                }
            }
            Loader {
                visible: root.clearButton
                active: visible
                anchors.verticalCenter: parent.verticalCenter
                sourceComponent: SFieldButton {
                    controlSize: root.controlSize
                    icon: "cancel"; filled: true; label: Theme.tr("Очистити")
                    enabled: root.text !== "" && !root.readOnly && root.enabled
                    opacity: enabled ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: Theme.duration(120) } }
                    onClicked: root.clear()
                }
            }
            Row { id: accessories; anchors.verticalCenter: parent.verticalCenter; spacing: 3; visible: children.length > 0 }
            Loader {
                visible: root.submitButton
                active: visible
                anchors.verticalCenter: parent.verticalCenter
                sourceComponent: SFieldButton {
                    controlSize: root.controlSize
                    icon: ({ search: "search", send: "arrow_upward", go: "arrow_forward", next: "keyboard_arrow_down", done: "check", join: "login", route: "directions" })[root.submitLabel] ?? "keyboard_return"
                    label: ({ search: Theme.tr("Шукати"), send: Theme.tr("Надіслати"), next: Theme.tr("Далі"), done: Theme.tr("Готово"), join: Theme.tr("Приєднатися"), go: Theme.tr("Перейти") })[root.submitLabel] ?? Theme.tr("Ввести")
                    enabled: root.text !== "" && root.enabled
                    reachable: true
                    intent: root.submitLabel === "send" ? "info" : ""
                    ink: root.tint
                    onClicked: root.submit()
                }
            }
        }
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.RightButton
            cursorShape: undefined // Without this every MouseArea sets an arrow over what is below
            onPressed: e => { root.input.forceActiveFocus(Qt.MouseFocusReason); menu.active = true; menu.item.popup(e.x, e.y); }
        }
        Loader { id: menu; active: false; sourceComponent: SFieldMenu { parent: frame; input: root.input; secret: root.echoMode !== TextInput.Normal } } // From the first press of the right button
    }
    Item {
        id: note
        anchors { top: frame.bottom; topMargin: 4 }
        width: parent.width
        height: Math.max(noteText.implicitHeight, Math.ceil(Theme.textSize("subheadline") * 1.3))
        visible: root.reservesMessage || root.invalid
        // The message comes down from under the field
        SSpringValue { id: noted; response: 0.34; dampingFraction: 0.72 }
        Connections { target: root; function onInvalidChanged() { if (root.invalid && root.visible && !Theme.reduceMotion) { noted.track(-7); noted.animateTo(0, 0); } } }
        transform: Translate { y: noted.value }
        Loader { id: noteIcon; active: root.invalid; sourceComponent: SIcon { name: "error"; filled: true; size: Math.round(Theme.textSize("subheadline") * 1.2); color: Theme.destructive } }
        SText {
            id: noteText
            x: root.invalid ? noteIcon.width + 4 : 0
            width: parent.width - x - (counter.visible ? counter.width + 8 : 0)
            text: root.message || root.notice || root.hint
            style: "subheadline"
            wrapMode: Text.WordWrap
            color: root.invalid ? Theme.destructive : Theme.label2
            Accessible.role: root.invalid ? Accessible.AlertMessage : Accessible.StaticText
            Accessible.name: text
        }
        SText {
            id: counter
            visible: root.characterLimit > 0
            anchors.right: parent.right
            text: `${root.text.length} / ${root.characterLimit}`
            style: "subheadline"
            font.features: ({ tnum: 1 })
            color: root.excess > 0 ? Theme.destructive : root.text.length > root.characterLimit * 0.9 ? Theme.label : Theme.label2
        }
    }

    readonly property int returnKey: ({ done: Qt.EnterKeyDone, go: Qt.EnterKeyGo, join: Qt.EnterKeyGo, route: Qt.EnterKeyGo, next: Qt.EnterKeyNext, "continue": Qt.EnterKeyNext, search: Qt.EnterKeySearch, send: Qt.EnterKeySend })[submitLabel] ?? Qt.EnterKeyReturn
    readonly property int hints: inputMethodHints | (autocorrectionDisabled ? Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase : 0) | (format !== "" ? Qt.ImhPreferNumbers : 0)
    Component {
        id: single
        FocusScope {
            focus: true
            readonly property alias editor: line
            readonly property real lineHeight: line.contentHeight
            readonly property real wanted: line.contentHeight
            TextInput {
                id: line
                anchors.fill: parent
                focus: true
                activeFocusOnTab: root.enabled
                clip: true
                text: root.text
                readOnly: root.readOnly
                echoMode: root.echoMode
                passwordCharacter: "•"
                font.family: Theme.fontFamily
                font.pixelSize: root.m.font
                font.features: root.monospacedDigit ? { tnum: 1 } : {}
                color: Theme.label
                selectionColor: Theme.textSelection
                selectedTextColor: Theme.label
                selectByMouse: true
                verticalAlignment: TextInput.AlignVCenter
                horizontalAlignment: root.alignment
                inputMethodHints: root.hints
                renderType: Text.NativeRendering
                EnterKey.type: root.returnKey
                cursorDelegate: SFieldCaret { input: line; tint: root.tint }
                onTextChanged: root.takeText()
                // Tab selects the whole text, a field at rest shows the beginning
                onActiveFocusChanged: {
                    if (!activeFocus) { if (!root.menuOpen) cursorPosition = 0; }
                    else if (!root.hovered) selectAll(); // Not a click: that puts the cursor itself
                }
                Component.onCompleted: cursorPosition = 0
                Keys.onPressed: e => root.handleKey(e)
                Accessible.role: Accessible.EditableText
                Accessible.name: root.title || root.prompt
                Accessible.description: root.message || root.hint
                Accessible.readOnly: root.readOnly
                Accessible.passwordEdit: root.echoMode !== TextInput.Normal
            }
        }
    }
    Component {
        id: tall
        FocusScope {
            id: box
            focus: true
            readonly property alias editor: edit
            readonly property real lineHeight: Math.ceil(metrics.height)
            readonly property int lines: Math.max(root.lineLimit[0], Math.min(root.lineLimit[1], edit.lineCount))
            readonly property real wanted: lines * lineHeight
            FontMetrics { id: metrics; font: edit.font }
            Flickable {
                id: scroll
                anchors.fill: parent
                anchors.topMargin: Math.round((root.m.height - box.lineHeight) / 2)
                anchors.bottomMargin: anchors.topMargin
                contentHeight: edit.height
                contentWidth: width
                interactive: edit.lineCount > root.lineLimit[1]
                boundsBehavior: Flickable.StopAtBounds
                clip: true
                TextEdit {
                    id: edit
                    width: scroll.width
                    focus: true
                    activeFocusOnTab: root.enabled
                    text: root.text
                    textFormat: TextEdit.PlainText
                    wrapMode: TextEdit.Wrap
                    readOnly: root.readOnly
                    font.family: Theme.fontFamily
                    font.pixelSize: root.m.font
                    color: Theme.label
                    selectionColor: Theme.textSelection
                    selectedTextColor: Theme.label
                    selectByMouse: true
                    inputMethodHints: root.hints
                    renderType: Text.NativeRendering
                    cursorDelegate: SFieldCaret { input: edit; tint: root.tint }
                    onTextChanged: root.takeText()
                    onCursorRectangleChanged: Qt.callLater(show)
                    function show(): void {
                        const r = cursorRectangle;
                        if (r.y < scroll.contentY) scroll.contentY = r.y;
                        else if (r.y + r.height > scroll.contentY + scroll.height) scroll.contentY = Math.max(0, r.y + r.height - scroll.height);
                    }
                    Keys.onPressed: e => { root.handleKey(e); if (!e.accepted) root.leave(e); }
                    Accessible.role: Accessible.EditableText
                    Accessible.name: root.title || root.prompt
                    Accessible.description: root.message || root.hint
                    Accessible.multiLine: true
                }
                SFieldScroller { flickable: scroll }
            }
        }
    }
    SForbiddenArea {}
}
