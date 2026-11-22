pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common
import qs.modules.ii.overlay
import qs.kit

OverlayBackground {
    id: root

    property alias content: editor.text
    property bool isClickthrough: false
    property var copyListEntries: [] // Lines that begin with "-", with their place in the text
    property bool copied: false

    implicitWidth: 300
    implicitHeight: 200

    function saveContent(): void {
        saveDebounce.stop();
        noteFile.setText(root.content);
    }
    Component.onDestruction: { // Closed right after typing
        if (!saveDebounce.running) return;
        noteFile.blockWrites = true;
        saveContent();
    }

    function updateCopyListEntries(): void {
        const input = editor.input, entries = [];
        const from = Math.min(input.selectionStart, input.selectionEnd), to = Math.max(input.selectionStart, input.selectionEnd);
        let start = 0;
        for (const line of root.content.split("\n")) {
            const end = start + line.length, bullet = line.match(/^\s*-\s+(.*\S)\s*$/);
            // No button on the line that is being edited or is selected
            if (bullet && !(input.activeFocus && to >= start && from <= end)) {
                const first = input.positionToRectangle(start), last = input.positionToRectangle(end);
                entries.push({ content: bullet[1], y: first.y, height: last.y + last.height - first.y });
            }
            start = end + 1;
        }
        if (entries.length || copyListEntries.length) copyListEntries = entries;
    }
    function scheduleCopyList(): void { Qt.callLater(root.updateCopyListEntries); }

    STextEditor {
        id: editor
        anchors {
            fill: parent
            bottomMargin: status.height + 10
        }
        textEditorStyle: "plain"
        contentMargin: 16
        textStyle: "title3"
        title: Translation.tr("Notes")
        prompt: Translation.tr("Write a note here.\nTo make items that you can copy, start a line with \"-\":\n\nShopping list\n- 2x Bread\n- 1x Milk\n- 6x Apples")
        onEdited: if (input.activeFocus) saveDebounce.restart()
        onTextChanged: root.scheduleCopyList()
        onWidthChanged: root.scheduleCopyList()

        Connections {
            target: editor.input
            function onCursorPositionChanged(): void { root.scheduleCopyList(); }
            function onSelectedTextChanged(): void { root.scheduleCopyList(); }
            function onActiveFocusChanged(): void { root.scheduleCopyList(); }
            function onContentHeightChanged(): void { root.scheduleCopyList(); }
        }
        Item {
            parent: editor.input.parent // Scrolls with the text
            width: editor.width
            Repeater {
                model: ScriptModel { values: root.copyListEntries }
                delegate: OverlayButton {
                    id: copyButton
                    required property var modelData
                    property bool justCopied: false
                    x: editor.width - width - 12
                    y: modelData.y
                    size: Math.min(modelData.height, 24) // Lines are close together
                    iconSize: 16
                    icon: justCopied ? "check" : "content_copy"
                    label: Translation.tr("Copy")
                    onClicked: {
                        Quickshell.clipboardText = modelData.content;
                        justCopied = true;
                        reset.restart();
                    }
                    Timer { id: reset; interval: 700; onTriggered: copyButton.justCopied = false }
                }
            }
        }
    }

    SText {
        id: status
        anchors {
            right: parent.right
            bottom: parent.bottom
            margins: 8
            rightMargin: 14
        }
        text: saveDebounce.running ? Translation.tr("Saving…") : noteFile.failed ? Translation.tr("Cannot save") : Translation.tr("Saved")
        color: noteFile.failed ? Theme.destructive : Theme.label2
        style: "subheadline"
        Accessible.role: Accessible.StaticText
        Accessible.name: text
    }

    Timer {
        id: saveDebounce
        interval: 500
        onTriggered: root.saveContent()
    }

    FileView {
        id: noteFile
        property bool failed: false
        path: Qt.resolvedUrl(Directories.notesPath)
        onLoaded: if (!saveDebounce.running && root.content !== text()) root.content = text()
        onSaved: failed = false
        onSaveFailed: failed = true
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound) noteFile.setText("");
            else console.log("[Overlay Notes] Error loading file: " + error);
        }
    }
}
