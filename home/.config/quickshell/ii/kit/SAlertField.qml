import QtQuick

/** Small one-line field for alerts and dialogs of the kit. */
FocusScope {
    id: root
    property alias text: input.text
    property string prompt
    property bool secure: false
    property bool invalid: false
    property string label: prompt
    property var m: Theme.metrics("regular")
    signal submitted
    function selectAll(): void { input.selectAll(); }
    implicitWidth: 200
    implicitHeight: m.height
    opacity: enabled ? 1 : Theme.disabledOpacity
    Rectangle {
        anchors.fill: parent
        radius: root.m.radius
        color: Theme.controlBg
        border.width: 1
        border.color: root.invalid ? Theme.destructive : hover.hovered ? Theme.label3 : Theme.controlBorder
        Behavior on border.color { SFade {} }
        SFocusRing { shown: input.activeFocus }
    }
    SText {
        anchors.fill: input
        verticalAlignment: Text.AlignVCenter
        visible: input.text === "" && input.preeditText === ""
        text: root.prompt; color: Theme.placeholder; elide: Text.ElideRight
    }
    TextInput {
        id: input
        focus: true
        activeFocusOnTab: root.enabled
        anchors { fill: parent; leftMargin: 9; rightMargin: 9 }
        verticalAlignment: TextInput.AlignVCenter
        font.family: Theme.fontFamily; font.pixelSize: root.m.font
        color: Theme.label; selectionColor: Theme.textSelection; selectedTextColor: Theme.label
        selectByMouse: true; clip: true
        echoMode: root.secure ? TextInput.Password : TextInput.Normal
        onAccepted: root.submitted()
        Accessible.role: Accessible.EditableText
        Accessible.name: root.label
    }
    HoverHandler { id: hover; cursorShape: Qt.IBeamCursor }
    SForbiddenArea {}
}
