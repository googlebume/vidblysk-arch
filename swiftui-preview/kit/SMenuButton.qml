import QtQuick

/**
 * Menu("…") { … }: a pull-down button. `items` as in SMenu.
 *
 *   SMenuButton { text: "Дії"; icon: "bolt"; items: [ … ]; onChosen: item => … }
 *   SMenuButton { text: "Додати"; primaryAction: () => add(); items: [ … ] }   // a click acts, the arrow or a long press opens
 *
 * menuStyle: automatic, button (takes buttonStyle), borderlessButton. menuIndicator: automatic, visible, hidden.
 */
SControl {
    id: root
    property string text
    property string icon
    property var items: []
    property string menuStyle: "automatic"
    property string buttonStyle: "bordered" // bordered, borderedProminent, borderless, plain, glass, glassProminent
    property string borderShape: "automatic" // automatic, capsule, roundedRectangle, circle
    property string menuIndicator: "automatic"
    property var primaryAction: null
    property alias menuOrder: menu.menuOrder
    property alias dismissBehavior: menu.dismissBehavior
    property Item backdrop: null
    property bool opaque: false // Of the menu, see SMenu
    readonly property alias menu: menu
    readonly property bool isOpen: menu.isOpen
    signal chosen(var item)

    readonly property bool split: primaryAction !== null
    readonly property bool indicated: menuIndicator !== "hidden"
    readonly property real arrowWidth: !indicated ? 0 : split ? m.icon + 10 : m.icon - 1
    readonly property bool onArrow: split && indicated && pressPoint.x > width - arrowWidth
    property bool held: false // The long press has opened the menu
    readonly property real side: plate.bare ? 7 : text === "" ? 7 : m.padding

    label: text || icon
    plate: plate
    role: split ? Accessible.Button : Accessible.ButtonMenu
    implicitHeight: plate.bare ? m.height - 4 : m.height
    implicitWidth: borderShape === "circle" && !indicated ? implicitHeight : Math.max(implicitHeight, content.implicitWidth + side * 2 + (indicated ? arrowWidth + (split ? 0 : 3 - Math.min(4, side / 3)) : 0))
    function show(): void { menu.press(root); }
    onPressed: {
        held = false;
        if (!split || !keyDown && onArrow) show();
        else if (!keyDown) longPress.restart();
    }
    onReleased: longPress.stop()
    onDownChanged: if (!down) longPress.stop()
    onClicked: {
        if (menu.isOpen || held) return;
        if (split) { if (!onArrow || byKeyboard) primaryAction(); }
        else if (!menu.isOpen) menu.open(root); // From a screen reader
    }
    Keys.onDownPressed: { menu.open(root); menu.go(1); }
    Timer { id: longPress; interval: 450; onTriggered: { root.held = true; root.show(); } }
    SMenu { id: menu; opaque: root.opaque; label: root.label; items: root.items; tint: root.tint; onChosen: item => root.chosen(item) }

    SMenuPlate {
        id: plate
        anchors.fill: parent
        buttonStyle: root.menuStyle === "borderlessButton" ? "borderless" : root.buttonStyle
        tint: root.tint; backdrop: root.backdrop
        radius: root.borderShape === "capsule" || root.borderShape === "circle" || (root.borderShape === "automatic" && glass) ? height / 2 : Math.min(root.m.radius, height / 2)
        down: !root.split && (root.down || menu.isOpen); hovered: root.hovered; focusShown: root.focusVisible
        Item { // The pressed half of a split button
            visible: root.split && (root.down || menu.isOpen)
            readonly property bool atEnd: menu.isOpen || root.onArrow
            clip: true
            x: atEnd ? parent.width - width : 0
            width: atEnd ? root.arrowWidth : parent.width - root.arrowWidth; height: parent.height
            Rectangle { x: -parent.x; width: plate.width; height: plate.height; radius: plate.radius; color: Theme.fill }
        }
        Rectangle {
            visible: root.split && root.indicated
            x: parent.width - root.arrowWidth; width: 1; height: parent.height - 12; anchors.verticalCenter: parent.verticalCenter
            color: Qt.alpha(plate.ink, 0.25)
        }
    }
    Row {
        id: content
        x: root.indicated ? root.side : (root.width - width) / 2
        anchors.verticalCenter: parent.verticalCenter
        spacing: root.m.gap
        SIcon { visible: root.icon !== ""; anchors.verticalCenter: parent.verticalCenter; name: root.icon; size: root.m.icon; color: plate.ink }
        SText { visible: root.text !== ""; anchors.verticalCenter: parent.verticalCenter; text: root.text; color: plate.ink; font.pixelSize: root.m.font; font.weight: plate.prominent ? 600 : 500 }
    }
    SIcon {
        visible: root.indicated
        x: root.split ? root.width - root.arrowWidth + (root.arrowWidth - width) / 2 : root.width - width - Math.min(root.side, 8)
        anchors.verticalCenter: parent.verticalCenter
        name: "keyboard_arrow_down"; size: root.m.icon - 1; color: Qt.alpha(plate.ink, plate.ink.a * 0.8)
    }
}
