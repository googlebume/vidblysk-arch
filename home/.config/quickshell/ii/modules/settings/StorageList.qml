import QtQuick
import QtQuick.Controls
import Quickshell
import qs.modules.common.widgets
import qs.kit

/**
 * A long list inside of a page: only the rows in sight exist. Tab goes to the list, the arrows to its rows, Space and Enter press one.
 */
ListView {
    id: root
    property var rows: []
    property string idProperty: "id"
    property string label
    property real tallest: 330
    property bool byKeyboard: false
    signal activated(var row)
    readonly property bool ringShown: activeFocus && byKeyboard

    implicitHeight: Math.min(tallest * Math.max(1, Theme.textScale), contentHeight)
    height: implicitHeight
    clip: contentHeight > height
    interactive: contentHeight > height + 1
    boundsBehavior: Flickable.StopAtBounds
    cacheBuffer: 200
    spacing: 2
    keyNavigationEnabled: true
    highlightFollowsCurrentItem: true
    highlightMoveDuration: Theme.duration(120)
    activeFocusOnTab: count > 0
    Accessible.role: Accessible.List
    Accessible.name: label
    model: ScriptModel {
        values: root.rows
        objectProp: root.idProperty
    }
    function pointAt(index: int): void { // A press on a row: the arrows go on from it
        currentIndex = index;
        forceActiveFocus();
        byKeyboard = false;
    }
    onActiveFocusChanged: {
        if (!activeFocus) byKeyboard = false;
        else if (currentIndex < 0) currentIndex = 0;
    }
    onFocusChanged: if (focus) byKeyboard = true
    Keys.onPressed: event => {
        byKeyboard = true;
        if (event.key === Qt.Key_Home) currentIndex = 0;
        else if (event.key === Qt.Key_End) currentIndex = count - 1;
        else if ([Qt.Key_Space, Qt.Key_Return, Qt.Key_Enter].includes(event.key) && !event.isAutoRepeat) {
            if (rows[currentIndex]) activated(rows[currentIndex]);
        } else {
            event.accepted = false;
            return;
        }
        event.accepted = true;
    }
    ScrollBar.vertical: StyledScrollBar {}
}
