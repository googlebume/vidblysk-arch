import QtQuick

/** The menu of the right button in any text: undo, cut, copy, paste, select all */
SFieldPopup {
    id: root
    property Item input // TextInput or TextEdit
    property bool secret: false
    fitContent: true
    function popup(x: real, y: real): void {
        const some = input.selectedText !== "", edits = !input.readOnly;
        items = [
            { title: Theme.tr("Скасувати"), key: "undo", detail: "Ctrl+Z", enabled: edits && input.canUndo },
            { title: Theme.tr("Повторити"), key: "redo", detail: "Ctrl+Shift+Z", enabled: edits && input.canRedo },
            { separator: true },
            { title: Theme.tr("Вирізати"), key: "cut", detail: "Ctrl+X", enabled: edits && some && !secret },
            { title: Theme.tr("Скопіювати"), key: "copy", detail: "Ctrl+C", enabled: some && !secret },
            { title: Theme.tr("Вставити"), key: "paste", detail: "Ctrl+V", enabled: edits && input.canPaste },
            { separator: true },
            { title: Theme.tr("Вибрати все"), key: "selectAll", detail: "Ctrl+A", enabled: input.length > 0 }
        ];
        at = Qt.point(x, y);
        show();
    }
    onChosen: (i, item) => { input.forceActiveFocus(); input[item.key](); }
}
