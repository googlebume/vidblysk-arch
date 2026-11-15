import QtQuick

/** Search of a toolbar. minimized: a round button that grows into a field to the leading side and shrinks back when it is left empty. */
FocusScope {
    id: root
    property SToolbarItem item
    property Item hull: null // The glass below. It goes along with the pulled cross
    property bool minimized: false
    property real fieldWidth: 170
    readonly property bool open: !minimized || input.activeFocus || input.text !== ""
    implicitHeight: 36
    implicitWidth: open ? fieldWidth : 38
    enabled: item.enabled
    opacity: enabled ? 1 : Theme.disabledOpacity
    function start(): void { input.forceActiveFocus(Qt.ShortcutFocusReason); }
    Accessible.role: Accessible.EditableText
    Accessible.name: item.searchPrompt
    Rectangle { anchors.fill: parent; anchors.margins: 3; radius: height / 2; color: over.hovered && !root.open ? Theme.fill2 : "transparent"; SHullRing { hull: root.hull; shown: input.activeFocus; gap: -3; grow: -3; targetRadius: parent.radius } }
    HoverHandler { id: over; cursorShape: root.open ? Qt.IBeamCursor : Qt.PointingHandCursor }
    TapHandler { onTapped: root.start() }
    SIcon { id: glass; x: root.open ? 10 : 10; anchors.verticalCenter: parent.verticalCenter; name: "search"; size: 18; color: input.activeFocus ? Theme.label : Theme.label2 }
    TextInput {
        id: input
        anchors { left: glass.right; leftMargin: 5; right: clear.left; rightMargin: 2; verticalCenter: parent.verticalCenter }
        focus: true
        activeFocusOnTab: root.enabled
        clip: true
        opacity: root.open ? 1 : 0
        text: root.item.searchText
        onTextEdited: root.item.searchText = text
        onAccepted: root.item.triggered()
        font.family: Theme.fontFamily; font.pixelSize: Theme.textSize("body")
        color: Theme.label; selectionColor: Theme.textSelection; selectedTextColor: Theme.label
        selectByMouse: true
        Keys.onEscapePressed: { if (text !== "") root.item.searchText = ""; else focus = false; }
        SText { visible: input.text === "" && input.preeditText === ""; text: root.item.searchPrompt; color: Theme.placeholder; width: parent.width; elide: Text.ElideRight }
    }
    SControl {
        id: clear
        visible: input.text !== ""
        width: visible ? 26 : 8; height: parent.height
        anchors.right: parent.right
        focusable: false
        label: Theme.tr("Очистити пошук")
        onClicked: root.item.searchText = ""
        plate: bed
        hull: root.hull
        Rectangle { id: bed; anchors.centerIn: parent; width: 22; height: 22; radius: 11; color: clear.down ? Theme.fillPressed : "transparent" }
        SIcon { anchors.centerIn: parent; name: "cancel"; filled: true; size: 15; color: clear.hovered ? Theme.label2 : Theme.label3 }
    }
}
