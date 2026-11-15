import QtQuick

/** The find and replace bar of STextEditor (.findNavigator) */
Rectangle {
    id: root
    property Item editor
    readonly property bool replaces: !editor.replaceDisabled && !editor.readOnly
    property bool replaceShown: false
    readonly property alias queryField: query
    readonly property alias replaceField: by
    function focusQuery(): void { query.forceActiveFocus(); query.selectAll(); }
    implicitHeight: lines.height + 13
    color: "transparent"
    topLeftRadius: radius; topRightRadius: radius
    Rectangle { anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: 1; color: Theme.separator }
    Column {
        id: lines
        x: 6; y: 6
        width: parent.width - 12
        spacing: 5
        Row {
            width: parent.width
            spacing: 5
            STextField {
                id: query
                width: parent.width - buttons.width - 5
                controlSize: "small"
                icon: "search"
                title: Theme.tr("Знайти")
                text: root.editor.query
                clearButton: true
                suffix: root.editor.query === "" ? "" : root.editor.matches.length ? Theme.tr("%1 з %2").arg(root.editor.match + 1).arg(root.editor.matches.length) : Theme.tr("Немає")
                monospacedDigit: true
                onTextChanged: if (root.editor.query !== text) { root.editor.query = text; root.editor.findNear(); }
                Connections { target: root.editor; function onQueryChanged() { query.text = root.editor.query; } }
                onKeyPressed: e => {
                    if (e.key === Qt.Key_Escape) root.editor.dismissFind();
                    else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) root.editor.findNext(e.modifiers & Qt.ShiftModifier ? -1 : 1);
                    else if (e.key === Qt.Key_G && e.modifiers & (Qt.ControlModifier | Qt.MetaModifier)) root.editor.findNext(e.modifiers & Qt.ShiftModifier ? -1 : 1);
                    else return;
                    e.accepted = true;
                }
            }
            Row {
                id: buttons
                spacing: 4
                SButton { controlSize: "small"; icon: "match_case"; label: Theme.tr("Враховувати регістр"); toggled: root.editor.matchCase; onTriggered: { root.editor.matchCase = !root.editor.matchCase; root.editor.findNear(); } }
                SButton { controlSize: "small"; icon: "chevron_left"; label: Theme.tr("Попередній збіг"); enabled: root.editor.matches.length > 0; onTriggered: root.editor.findNext(-1) }
                SButton { controlSize: "small"; icon: "chevron_right"; label: Theme.tr("Наступний збіг"); enabled: root.editor.matches.length > 0; onTriggered: root.editor.findNext(1) }
                SButton { visible: root.replaces; controlSize: "small"; icon: "find_replace"; label: Theme.tr("Заміна"); toggled: root.replaceShown; onTriggered: root.replaceShown = !root.replaceShown }
                SButton { controlSize: "small"; text: Theme.tr("Готово"); onTriggered: root.editor.dismissFind() }
            }
        }
        Row {
            width: parent.width
            spacing: 5
            visible: root.replaceShown && root.replaces
            STextField {
                id: by
                width: parent.width - actions.width - 5
                controlSize: "small"
                icon: "edit"
                title: Theme.tr("Замінити на")
                onKeyPressed: e => {
                    if (e.key === Qt.Key_Escape) root.editor.dismissFind();
                    else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) root.editor.replace(text);
                    else return;
                    e.accepted = true;
                }
            }
            Row {
                id: actions
                spacing: 4
                SButton { controlSize: "small"; text: Theme.tr("Замінити"); enabled: root.editor.match >= 0; onTriggered: root.editor.replace(by.text) }
                SButton { controlSize: "small"; text: Theme.tr("Усі"); enabled: root.editor.matches.length > 0; onTriggered: root.editor.replaceAll(by.text) }
            }
        }
    }
}
