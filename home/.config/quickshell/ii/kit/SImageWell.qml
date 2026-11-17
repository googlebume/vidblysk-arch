import QtQuick

/**
 * NSImageView, isEditable: an image that takes a dropped file. Click selects it, Delete puts the default back,
 * Ctrl+C and Ctrl+V move the address of the file.
 */
SControl {
    id: root
    property url source
    property url defaultSource // Comes back after Delete
    property string placeholder: Theme.tr("Перетягніть зображення")
    property bool isEditable: true
    property string problem: "" // Why the last file was refused
    property alias status: image.status
    signal edited(url source)

    readonly property bool empty: String(source) === ""
    readonly property bool failed: image.status === Image.Error
    function isImage(u: url): bool { return /^file:.*\.(png|jpe?g|gif|webp|svg|bmp|avif|heic)$/i.test(String(u)) || /^(qrc:|data:image\/)/.test(String(u)); } // Files on this machine only
    function offer(u: url): bool {
        if (!isEditable || !enabled) return false;
        problem = isImage(u) ? "" : Theme.tr("Це не файл зображення");
        if (problem) return false;
        source = u;
        edited(u);
        return true;
    }
    function clear(): void { if (!isEditable) return; problem = ""; source = defaultSource; edited(source); }

    label: Theme.tr("Зображення")
    role: Accessible.Graphic
    Accessible.description: problem || (empty ? placeholder : failed ? Theme.tr("Не вдалося відкрити") : String(source).startsWith("data:") ? Theme.tr("Вбудоване зображення") : decodeURIComponent(String(source).split("/").pop()))
    implicitWidth: 132
    implicitHeight: 132
    onActiveFocusChanged: if (!activeFocus) problem = ""
    Keys.onPressed: event => {
        if (event.key === Qt.Key_Delete || event.key === Qt.Key_Backspace) clear();
        else if (event.matches(StandardKey.Copy) && !empty) { clipboard.text = source; clipboard.selectAll(); clipboard.copy(); }
        else if (event.matches(StandardKey.Paste)) { clipboard.clear(); clipboard.paste(); offer(clipboard.text.trim()); }
        else return;
        event.accepted = true;
    }
    TextEdit { id: clipboard; visible: false; textFormat: TextEdit.PlainText }

    Rectangle {
        anchors.fill: parent
        radius: Theme.radius.card
        color: drop.containsDrag ? Qt.alpha(drop.good ? Theme.accent : Theme.destructive, 0.18) : root.down ? Theme.fillPressed : root.hovered ? Theme.fillHover : Theme.fill2
        border.width: drop.containsDrag || root.activeFocus ? 2 : 1
        border.color: drop.containsDrag ? (drop.good ? Theme.accent : Theme.destructive) : root.problem ? Theme.destructive : root.activeFocus ? Theme.accent : Theme.controlBorder
        Behavior on color { enabled: !root.down; SFade {} }
        SFocusRing { shown: root.focusVisible }
    }
    Image {
        id: image
        anchors.fill: parent
        anchors.margins: 6
        source: root.source
        sourceSize: Qt.size(width * 2, height * 2)
        fillMode: Image.PreserveAspectFit
        asynchronous: true
        visible: status === Image.Ready
        opacity: visible ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.duration(180) } }
    }
    SSpinner { anchors.centerIn: parent; visible: image.status === Image.Loading; size: 20 }
    Column {
        anchors.centerIn: parent
        width: parent.width - 16
        spacing: 4
        visible: root.problem !== "" || root.empty || root.failed
        SIcon { anchors.horizontalCenter: parent.horizontalCenter; name: root.problem || root.failed ? "broken_image" : "add_photo_alternate"; size: 28; color: root.problem || root.failed ? Theme.destructive : Theme.label2 }
        SText { width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; style: "subheadline"; level: "secondary"; text: root.problem || (root.failed ? Theme.tr("Не вдалося відкрити") : root.placeholder) }
    }
    DropArea {
        id: drop
        property bool good: false
        property var offered: ""
        anchors.fill: parent
        enabled: root.isEditable && root.enabled
        onEntered: event => { offered = event.hasUrls ? event.urls[0] : event.source?.imageSource ?? ""; good = root.isImage(offered); }
        onDropped: event => { if (root.offer(offered)) event.accept(Qt.CopyAction); root.forceActiveFocus(Qt.MouseFocusReason); }
    }
}
