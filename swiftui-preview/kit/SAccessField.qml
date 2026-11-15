import QtQuick

/** A plain text field with a check. For the color panel and the focus samples; the full TextField is another component. */
Item {
    id: root
    property alias text: input.text
    property alias input: input
    property string placeholder
    property string label
    property string controlSize: "regular"
    property bool invalid: false
    property int alignment: Text.AlignLeft
    property bool mono: false
    readonly property var m: Theme.metrics(controlSize)
    signal edited(string text) // Typed by the person
    signal submitted // Return
    signal stepped(int by) // Up, Down; with Shift by 10

    implicitWidth: 160
    implicitHeight: m.height
    opacity: enabled || (parent && !parent.enabled) ? 1 : Theme.disabledOpacity
    Rectangle {
        anchors.fill: parent
        radius: Math.min(root.m.radius, height / 2)
        color: Theme.controlBg
        border.width: 1
        border.color: root.invalid ? Theme.destructive : hover.hovered && root.enabled ? Theme.track : Theme.controlBorder
        Behavior on border.color { SFade {} }
        SFocusRing { shown: input.activeFocus; gap: -2; border.color: root.invalid ? Qt.alpha(Theme.destructive, 0.65) : Theme.focusRing }
    }
    HoverHandler { id: hover; cursorShape: Qt.IBeamCursor }
    SText {
        visible: input.text === "" && input.preeditText === ""
        anchors.fill: input
        text: root.placeholder; color: Theme.placeholder; elide: Text.ElideRight
        font.pixelSize: root.m.font; verticalAlignment: Text.AlignVCenter
    }
    TextInput {
        id: input
        anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
        focus: true
        activeFocusOnTab: root.enabled
        clip: true
        color: Theme.label
        selectionColor: Theme.textSelection
        selectedTextColor: Theme.label
        selectByMouse: true
        horizontalAlignment: root.alignment
        verticalAlignment: Text.AlignVCenter
        font.family: root.mono ? Theme.monoFamily : Theme.fontFamily
        font.pixelSize: root.m.font
        renderType: Text.NativeRendering
        onTextEdited: root.edited(text)
        onAccepted: root.submitted()
        onActiveFocusChanged: activeFocus && (focusReasonIsTab()) ? selectAll() : deselect()
        function focusReasonIsTab(): bool { return !hover.hovered; } // A click puts the cursor where it lands
        Keys.onUpPressed: event => root.stepped(event.modifiers & Qt.ShiftModifier ? 10 : 1)
        Keys.onDownPressed: event => root.stepped(event.modifiers & Qt.ShiftModifier ? -10 : -1)
        Accessible.role: Accessible.EditableText
        Accessible.name: root.label || root.placeholder
        Accessible.description: root.invalid ? Theme.tr("Неправильне значення") : ""
    }
    SForbiddenArea {}
}
