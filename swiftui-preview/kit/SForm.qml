import QtQuick
import "SFieldTools.js" as Tools

/**
 * Form { Section … }. formStyle: automatic/columns (macOS), grouped.
 * Fields inside register themselves: `isValid`, `missing` and `submit()` work over all of them. Enter in a field submits.
 */
Column {
    id: root
    readonly property bool isForm: true
    property string formStyle: "automatic"
    readonly property bool columns: formStyle !== "grouped"
    property color cardColor: Theme.dark ? Theme.fill2 : Theme.contentBg
    property real spacing2: 9 // Between rows in columns
    property var rows: []
    property var fields: []
    property bool working: false
    readonly property real labelColumn: Math.min(width * 0.45, rows.reduce((w, r) => r.visible ? Math.max(w, r.titleWidth) : w, 0))
    readonly property var wrong: fields.filter(f => f.enabled && (f.problem !== "" || f.error !== "")).sort(Tools.treeOrder) // Also what the fields do not show yet
    readonly property bool isValid: wrong.length === 0
    readonly property var missing: wrong.map(f => f.title)
    signal submitted
    signal refused // Enter, while something is missing

    function addRow(r: Item): void { rows = [...rows, r]; }
    function removeRow(r: Item): void { rows = rows.filter(x => x !== r); }
    function addField(f: Item): void { fields = [...fields, f]; }
    function removeField(f: Item): void { fields = fields.filter(x => x !== f); }
    function submit(): bool {
        if (working) return false;
        if (isValid) { submitted(); return true; }
        reveal();
        refused();
        return false;
    }
    /** Shows every problem and goes to the first one from the top */
    function reveal(): void {
        const list = wrong.slice();
        for (const f of list) f.validate();
        (list[0]?.input ?? list[0])?.forceActiveFocus(Qt.TabFocusReason); // Not the button inside, if it was the last one
    }
    width: parent?.width ?? 480
    spacing: columns ? 18 : 20
    Accessible.role: Accessible.Form
    Keys.onPressed: event => {
        if (event.key !== Qt.Key_Return && event.key !== Qt.Key_Enter) return;
        submit();
        event.accepted = true;
    }
}
