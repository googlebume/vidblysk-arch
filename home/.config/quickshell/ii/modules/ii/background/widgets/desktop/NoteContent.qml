import qs
import qs.services
import qs.kit
import qs.modules.common
import QtQuick
import Quickshell.Io

/** The beginning of the notes of the overlay. A short first line is a title. */
WidgetContent {
    id: root
    property string note
    property bool ready: false // Nothing is said before the file is read
    property bool failed: false
    readonly property var parts: { // [title, text]
        const text = note.slice(0, 4000).replace(/^(\s*\n)+/, "").replace(/\s+$/, ""), end = text.indexOf("\n"), first = end < 0 ? text : text.slice(0, end);
        return first.length <= 60 ? [first.trim(), end < 0 ? "" : text.slice(end + 1).replace(/^(\s*\n)+/, "")] : ["", text];
    }
    readonly property bool empty: parts.every(part => part === "")
    readonly property int textSize: Math.max(11, Theme.textSize(({ small: "subheadline", large: "title2" })[options.textSize] ?? "body"))

    summary: !ready ? "" : empty ? notice.title : parts.join("\n").slice(0, 200)
    clickable: true
    onClicked: {
        const open = Persistent.states.overlay.open;
        if (!open.includes("notes")) Persistent.states.overlay.open = [...open, "notes"];
        GlobalStates.overlayOpen = true;
    }

    FileView {
        path: Qt.resolvedUrl(Directories.notesPath)
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            root.note = text();
            root.failed = false;
            root.ready = true;
        }
        onLoadFailed: error => { // The overlay makes the file when it is needed
            root.note = "";
            root.failed = error !== FileViewError.FileNotFound;
            root.ready = true;
        }
    }

    WidgetNotice {
        id: notice
        visible: root.ready && root.empty
        widget: root
        icon: root.failed ? "error" : "note_stack"
        title: root.failed ? Translation.tr("Couldn't read the notes") : Translation.tr("No notes yet")
        note: root.failed || root.readOnly ? "" : Translation.tr("Click to write one")
    }
    SText {
        id: title
        visible: text !== ""
        width: parent.width
        text: root.parts[0]
        font.pixelSize: root.textSize + Math.round(2 * Theme.textScale)
        emphasized: true
        wrapMode: Text.Wrap
        maximumLineCount: 2
        elide: Text.ElideRight
    }
    SText {
        anchors { left: parent.left; right: parent.right; top: title.visible ? title.bottom : parent.top; topMargin: title.visible ? Math.round(4 * Theme.textScale) : 0; bottom: parent.bottom }
        text: root.parts[1]
        font.pixelSize: root.textSize
        wrapMode: Text.Wrap
        elide: Text.ElideRight
    }
}
