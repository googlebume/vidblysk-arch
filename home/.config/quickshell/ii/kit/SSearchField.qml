import QtQuick
import "SFieldTools.js" as Tools

/**
 * .searchable(text:tokens:isPresented:prompt:) with .searchSuggestions, .searchCompletion, .searchScopes.
 * suggestions: [{ title, icon, detail, section, completion: "text" | token: { title, icon } }]. The page filters them by `text`.
 * Escape clears, the next Escape leaves. Ctrl+F or Command+F comes here when `findShortcut` is on.
 */
FocusScope {
    id: root
    property alias text: field.text
    property string prompt: Theme.tr("Пошук")
    property var tokens: [] // [{ title, icon }]
    property var suggestions: []
    property var recents: [] // Strings, the newest first. Shown while the field is empty
    property int recentsLimit: 5
    property var scopes: []
    property alias scope: scopeBar.selection
    property string scopeActivation: "automatic" // automatic, onTextEntry, onSearchPresentation
    property string controlSize: "regular"
    property string icon: "search"
    property bool working: false
    property bool findShortcut: false
    property color tint: Theme.accent
    readonly property bool isSearching: activeFocus || text !== "" || tokens.length > 0 // Environment: isSearching
    readonly property bool isPresented: list.item?.shown ?? false
    readonly property alias input: field.input
    readonly property SFieldPopup popup: list.item // null until the list has something to show for the first time
    readonly property bool scopesShown: scopes.length > 0 && (scopeActivation === "onSearchPresentation" ? isSearching : text !== "" || tokens.length > 0)
    property int selectedToken: -1
    signal submitted(string text)
    signal dismissed
    signal keyPressed(var event) // Before the field looks at it. Accept the event to keep it: arrows for results that the page shows itself

    function dismiss(): void { // dismissSearch()
        clear();
        list.item?.close();
        dismissed();
        root.focus = false; // Gives the focus back to the window
    }
    function clear(): void { setText(""); tokens = []; selectedToken = -1; }
    function setText(s: string): void { Theme.write(field, "text", s); } // The binding of the page stays
    function present(): void { field.input.forceActiveFocus(Qt.ShortcutFocusReason); field.selectAll(); refresh(); }
    function remember(s: string): void {
        const t = s.trim();
        if (t) recents = [t, ...recents.filter(r => r !== t)].slice(0, recentsLimit);
    }
    function addToken(token): void { if (!tokens.some(t => t.title === token.title)) tokens = [...tokens, token]; }
    function removeToken(i: int): void { tokens = tokens.filter((t, j) => j !== i); selectedToken = -1; }
    function submit(): void { remember(text); list.item?.close(); submitted(text); }
    function refresh(): void {
        const rows = [];
        let section = "";
        if (text === "" && recents.length) {
            rows.push({ title: Theme.tr("Нещодавні"), header: true });
            recents.forEach(r => rows.push({ title: r, icon: "history", completion: r }));
            if (suggestions.length) rows.push({ separator: true });
        }
        for (const s of suggestions) {
            if (s.section && s.section !== section) { section = s.section; rows.push({ title: section, header: true }); }
            rows.push(s);
        }
        if (text === "" && recents.length) rows.push({ separator: true }, { title: Theme.tr("Очистити нещодавні"), icon: "delete", forget: true });
        const wanted = rows.length > 0 && field.activeFocus;
        if (wanted) list.active = true;
        const popup = list.item;
        if (!popup) return;
        const was = popup.items[popup.current]?.title;
        popup.items = rows;
        popup.current = was ? rows.findIndex(r => r.title === was && !r.header) : -1;
        if (wanted) popup.show(); else popup.close();
    }
    onSuggestionsChanged: if (isPresented || (field.activeFocus && text !== "")) refresh()
    onActiveFocusChanged: if (!activeFocus) { list.item?.close(); selectedToken = -1; field.focus = true; } // Next time it starts in the text, not in the scopes
    Keys.onEscapePressed: event => handleKey(event) // From the scopes

    implicitWidth: 260
    implicitHeight: field.height + scopeHolder.height
    Shortcut { sequences: [StandardKey.Find, "Meta+F"]; enabled: root.findShortcut && root.enabled && root.visible; onActivated: root.present() }

    STextField {
        id: field
        width: parent.width
        focus: true
        title: Theme.tr("Пошук")
        prompt: root.tokens.length ? "" : root.prompt
        icon: root.icon
        borderShape: "capsule"
        controlSize: root.controlSize
        tint: root.tint
        working: root.working
        submitLabel: "search"
        Accessible.role: Accessible.EditableText
        onEdited: { root.selectedToken = -1; root.refresh(); }
        onSubmitted: root.submit()
        onKeyPressed: event => root.handleKey(event)
        leadingItems: Repeater {
            model: root.tokens
            SFieldToken {
                id: chip
                required property var modelData
                required property int index
                text: modelData.title
                icon: modelData.icon ?? ""
                m: Theme.metrics(root.controlSize === "large" || root.controlSize === "extraLarge" ? "regular" : "small")
                tint: root.tint
                selected: index === root.selectedToken
                pressed: press.pressed
                hovered: press.containsMouse
                MouseArea { id: press; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; hoverEnabled: true; onPressed: { field.forceActiveFocus(Qt.MouseFocusReason); root.selectedToken = chip.index; } }
            }
        }
        accessories: SFieldButton {
            anchors.verticalCenter: parent?.verticalCenter
            controlSize: root.controlSize
            icon: "cancel"; filled: true; label: Theme.tr("Очистити пошук")
            enabled: root.enabled && (root.text !== "" || root.tokens.length > 0)
            opacity: enabled ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.duration(120) } }
            onClicked: { root.clear(); field.forceActiveFocus(); root.refresh(); }
        }
    }
    TapHandler { target: field; onTapped: if (field.activeFocus && !root.isPresented && root.text === "") root.refresh() }
    Item {
        id: scopeHolder
        property real shown: root.scopesShown ? scopeBar.height + 8 : 0
        anchors { top: field.bottom; left: parent.left; right: parent.right }
        height: shown
        clip: shown < scopeBar.height + 8
        visible: shown > 0.5
        Behavior on shown { SSpring { response: 0.3 } }
        SSearchScopes { id: scopeBar; y: parent.height - height; scopes: root.scopes; enabled: root.scopesShown }
    }
    Loader {
        id: list
        active: false // From the first suggestion
        sourceComponent: SFieldPopup {
            parent: root // Under the scopes, so that both can be used
            controlSize: root.controlSize === "small" ? "small" : "regular"
            onChosen: (i, item) => {
                field.forceActiveFocus();
                if (item.forget) { root.recents = []; return; }
                if (item.token) { root.addToken(item.token); root.setText(""); root.refresh(); return; }
                root.setText(item.completion ?? item.title);
                field.input.cursorPosition = field.input.length;
                root.submit();
            }
        }
    }
    function handleKey(event): void {
        keyPressed(event);
        if (event.accepted) return;
        const enter = event.key === Qt.Key_Return || event.key === Qt.Key_Enter;
        if (event.key === Qt.Key_Escape) { // Not two steps for the list and the text: one key, one result
            if (text !== "" || tokens.length) { clear(); list.item?.close(); } else dismiss();
            event.accepted = true;
            return;
        }
        if (list.item?.handleKey(event)) return;
        const first = field.input.cursorPosition === 0 && field.input.selectedText === "", last = tokens.length - 1;
        if (selectedToken >= 0) {
            if (event.key === Qt.Key_Left) selectedToken = Math.max(0, selectedToken - 1);
            else if (event.key === Qt.Key_Right) selectedToken = selectedToken === last ? -1 : selectedToken + 1;
            else if (event.key === Qt.Key_Backspace || event.key === Qt.Key_Delete) removeToken(selectedToken);
            else return;
        } else if ((event.key === Qt.Key_Left || event.key === Qt.Key_Backspace) && first && last >= 0) selectedToken = last;
        else if (event.key === Qt.Key_Down && !enter) refresh();
        else return;
        event.accepted = true;
    }
}
