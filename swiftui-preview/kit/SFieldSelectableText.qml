import QtQuick
import "SFieldTools.js" as Tools

/** Text with .textSelection(.enabled): the pointer and the keyboard select, Ctrl+C and the menu copy. Links work too */
TextEdit {
    id: root
    property string style: "body"
    property string level: "primary"
    property bool focusRing: true
    readonly property var spec: Theme.textStyles[style] ?? Theme.textStyles.body
    property bool byKeyboard: false
    readOnly: true
    selectByMouse: true
    activeFocusOnTab: true
    wrapMode: TextEdit.Wrap
    font.family: Theme.fontFamily
    font.pixelSize: Theme.textSize(style)
    font.weight: spec[2]
    color: ({ secondary: Theme.label2, tertiary: Theme.label3, quaternary: Theme.label4 })[level] ?? Theme.label
    selectionColor: Theme.textSelection
    selectedTextColor: color
    renderType: Text.NativeRendering
    textFormat: TextEdit.PlainText
    cursorVisible: false
    cursorDelegate: Item {}
    onActiveFocusChanged: { if (!activeFocus) deselect(); byKeyboard = false; }
    Keys.onPressed: e => {
        if (menu.handleKey(e)) return;
        byKeyboard = true;
        if (e.key === Qt.Key_Tab || e.key === Qt.Key_Backtab) {
            nextItemInFocusChain(e.key === Qt.Key_Tab)?.forceActiveFocus(e.key === Qt.Key_Tab ? Qt.TabFocusReason : Qt.BacktabFocusReason);
            e.accepted = true;
        } else Tools.handleKey(e, root, false);
    }
    Accessible.role: Accessible.StaticText
    Accessible.name: getText(0, length)
    HoverHandler { cursorShape: root.hoveredLink ? Qt.PointingHandCursor : Qt.IBeamCursor }
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.RightButton; cursorShape: Qt.IBeamCursor; onPressed: e => { root.forceActiveFocus(Qt.MouseFocusReason); menu.popup(e.x, e.y); } }
    SFieldMenu { id: menu; parent: root; input: root }
    SFocusRing { shown: root.activeFocus && root.byKeyboard && root.focusRing; targetRadius: 3 }
}
