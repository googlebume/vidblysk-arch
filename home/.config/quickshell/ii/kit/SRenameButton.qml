import QtQuick

/** RenameButton and .renameAction: starts the renaming of `target`, a text field, or calls renameAction. In a menu use `menuItem`. */
SButton {
    id: root
    property Item target: null // Gets the focus and its text selected
    property var renameAction: null
    readonly property var menuItem: ({ text: Theme.tr("Перейменувати"), icon: "edit", intent: "change", enabled: enabled, action: () => begin() })
    text: Theme.tr("Перейменувати")
    icon: "edit"
    intent: "change"
    enabled: target !== null || renameAction !== null
    function begin(): void {
        if (renameAction) renameAction();
        if (!target) return;
        target.forceActiveFocus(Qt.OtherFocusReason);
        if (typeof target.selectAll === "function") target.selectAll();
    }
    onTriggered: begin()
}
