import QtQuick

/** The text clipboard for plain QtQuick: a hidden editor does the work. Only text, no pictures or files. */
Item {
    id: root
    visible: false
    readonly property bool hasText: probe.canPaste
    function copy(text: string): void { probe.text = text; probe.selectAll(); probe.copy(); probe.clear(); }
    function text(): string { probe.clear(); probe.paste(); const t = probe.text; probe.clear(); return t; }
    TextEdit { id: probe; textFormat: TextEdit.PlainText }
}
