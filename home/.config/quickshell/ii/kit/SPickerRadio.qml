import QtQuick

/** .pickerStyle(.radioGroup): one stop for Tab, arrows move the choice */
FocusScope {
    id: root
    required property SPicker picker
    readonly property int current: picker.currentIndex
    readonly property real dot: Math.round((({ mini: 12, small: 14, regular: 16, large: 19, extraLarge: 23 })[picker.controlSize] ?? 16) * Math.max(1, Theme.textScale * 0.9))
    implicitWidth: grid.implicitWidth
    implicitHeight: grid.implicitHeight
    Accessible.role: Accessible.Grouping
    Accessible.name: picker.text
    function go(direction: int): void {
        const at = picker.next(current < 0 ? (direction > 0 ? -1 : picker.items.length) : current, direction);
        if (at < 0) return;
        picker.pick(at);
        const item = buttons.itemAt(at);
        item.forceActiveFocus(Qt.TabFocusReason);
        item.byKeyboard = true;
    }
    Grid {
        id: grid
        columns: root.picker.horizontal ? Math.max(1, root.picker.items.length) : 1
        columnSpacing: 16
        rowSpacing: 6
        Repeater {
            id: buttons
            model: root.picker.items
            SControl {
                focusOnPress: root.picker.focusOnPress
                id: option
                required property var modelData
                required property int index
                readonly property bool on: root.current === index
                enabled: modelData.enabled
                controlSize: root.picker.controlSize
                tint: root.picker.tint
                plate: circle
                label: modelData.text
                role: Accessible.RadioButton
                Accessible.checkable: true
                Accessible.checked: on
                activeFocusOnTab: activeFocus || enabled && (on || (root.current < 0 && index === root.picker.next(-1, 1)))
                implicitWidth: root.dot + m.gap + 1 + words.implicitWidth + (symbol.visible ? symbol.width + m.gap : 0)
                implicitHeight: Math.max(root.dot, words.implicitHeight) + 2
                onClicked: root.picker.pick(index)
                Keys.onDownPressed: root.go(1)
                Keys.onRightPressed: root.go(1)
                Keys.onUpPressed: root.go(-1)
                Keys.onLeftPressed: root.go(-1)
                Rectangle {
                    id: circle
                    readonly property color main: Theme.windowActive ? option.tint : Theme.selection
                    width: root.dot
                    height: root.dot
                    radius: width / 2
                    anchors.verticalCenter: parent.verticalCenter
                    color: option.on ? Theme.mix(main, Theme.dark ? "#ffffff" : "#000000", option.down ? 0.2 : option.hovered ? 0.08 : 0)
                        : option.down ? Theme.fillPressed : option.hovered ? Theme.fillHover : Theme.fill
                    border.width: option.on ? 0 : 1
                    border.color: Theme.controlBorder
                    Behavior on color { enabled: !option.down; SFade {} }
                    SFocusRing { shown: option.focusVisible }
                    Rectangle {
                        property real shown: option.on ? 1 : 0
                        anchors.centerIn: parent
                        width: Math.round(root.dot * 0.38 / 2) * 2
                        height: width
                        radius: width / 2
                        color: Theme.windowActive ? Theme.onColor(option.tint) : Theme.selectionInk
                        opacity: Math.max(0, Math.min(1, shown))
                        scale: Theme.reduceMotion ? 1 : shown
                        Behavior on shown { SSpring { response: 0.28; dampingFraction: 0.7; epsilon: 0.001 } }
                    }
                }
                SIcon { id: symbol; visible: option.modelData.icon !== ""; x: root.dot + option.m.gap + 1; anchors.verticalCenter: parent.verticalCenter; name: option.modelData.icon; size: option.m.icon }
                SText { id: words; x: symbol.x + (symbol.visible ? symbol.width + option.m.gap : 0); anchors.verticalCenter: parent.verticalCenter; text: option.modelData.text; font.pixelSize: option.m.font }
            }
        }
    }
}
