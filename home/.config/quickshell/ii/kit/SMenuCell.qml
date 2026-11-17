import QtQuick

/** One line, header, divider or palette icon of an SMenuPanel. The highlight flows under the cells. */
Item {
    id: root
    readonly property var blank: ({ kind: "divider", item: {}, x: 0, y: 0, w: 0, h: 0, textX: 0, stateW: 0 })
    property var cell: blank
    property var menu
    property Item panel
    property bool hot: false
    readonly property var item: menu.resolved(cell.item)
    readonly property bool line: cell.kind === "item"
    readonly property bool icons: cell.kind === "palette"
    readonly property bool lit: panel.litAt(cell)
    readonly property bool danger: item.role === "destructive"
    readonly property string intent: Theme.intentOfItem(item)
    readonly property bool told: Theme.actionColors && !danger && intent !== "" && lit && (menu.pressing || menu.flashed >= 0) // The color of what it does, only while it is pressed
    readonly property color main: told ? Theme.intentFill(intent) : danger ? Theme.dangerFill : menu.tint
    readonly property color ink: lit ? Theme.onColor(main) : danger ? panel.glass?.dangerInk ?? Theme.destructive : icons && item.checked === true ? menu.tint : Theme.label
    readonly property color ink2: lit ? Qt.alpha(ink, 0.8) : Theme.label2
    readonly property bool usable: cell.selectable === true

    x: cell.x; y: cell.y; width: cell.w; height: cell.h
    Accessible.ignored: cell.kind === "divider"
    Accessible.role: cell.kind === "header" ? Accessible.StaticText : Accessible.MenuItem
    Accessible.name: String(item.text ?? "")
    Accessible.description: String(item.subtitle ?? "")
    Accessible.checkable: item.checked !== undefined
    Accessible.checked: item.checked === true
    Accessible.focused: hot
    Accessible.onPressAction: { const i = panel.cells.indexOf(cell); if (usable && i >= 0) { menu.select(panel.level, i); menu.choose(panel.level); } }

    Rectangle {
        visible: root.cell.kind === "divider"
        x: root.panel.inset; width: parent.width - x * 2; height: 1; anchors.verticalCenter: parent.verticalCenter
        color: Theme.separator
    }
    SText {
        visible: root.cell.kind === "header"
        x: root.panel.inset; width: parent.width - x * 2; anchors.verticalCenter: parent.verticalCenter; anchors.verticalCenterOffset: 1
        text: visible ? root.cell.item.text : ""
        style: "subheadline"; emphasized: true; level: "secondary"; elide: Text.ElideRight
    }
    Rectangle { // The one that is on. The highlight is SMenuSelection
        anchors.fill: parent
        anchors.margins: 1
        visible: root.icons && root.item.checked === true && !root.lit
        radius: Theme.concentric(Theme.radius.popup, root.panel.pad)
        color: Theme.fill
    }
    Item { // A line
        visible: root.line
        anchors.fill: parent
        opacity: root.usable ? 1 : Theme.disabledOpacity
        readonly property real firstLine: root.panel.lineHeight
        SIcon {
            visible: root.item.checked === true || root.item.checked === "mixed"
            x: root.panel.inset - 2; height: parent.firstLine
            name: root.item.checked === "mixed" ? "remove" : "check"; size: root.panel.iconSize; weight: 600; color: root.ink
        }
        SIcon {
            visible: !!root.item.icon && !root.item.image
            x: root.panel.inset + root.cell.stateW; width: root.panel.iconSize; height: parent.firstLine
            name: root.item.icon ?? ""; size: root.panel.iconSize; filled: root.item.filled === true
            color: root.lit ? root.ink : root.item.iconColor ?? root.ink
        }
        Image {
            visible: !!root.item.image
            x: root.panel.inset + root.cell.stateW; y: (parent.firstLine - height) / 2
            width: root.panel.iconSize; height: width
            sourceSize: Qt.size(width * Screen.devicePixelRatio, height * Screen.devicePixelRatio)
            source: root.item.image ?? ""; asynchronous: true; fillMode: Image.PreserveAspectFit
        }
        Rectangle {
            visible: root.item.color !== undefined && !root.item.icon && !root.item.image
            x: root.panel.inset + root.cell.stateW + (root.panel.iconSize - width) / 2; y: (parent.firstLine - height) / 2
            width: Math.round(root.panel.iconSize * 0.75); height: width; radius: width / 2
            color: root.item.color ?? "transparent"; border.width: 1; border.color: Theme.controlBorder
        }
        SText {
            id: title
            x: root.cell.textX; height: parent.firstLine; verticalAlignment: Text.AlignVCenter
            width: Math.max(0, tail.x - x - 4)
            text: String(root.item.text ?? ""); color: root.ink; elide: Text.ElideMiddle
        }
        SText {
            visible: text !== ""
            x: root.cell.textX; y: parent.firstLine - Math.round(3 * root.panel.k); width: title.width
            text: String(root.item.subtitle ?? ""); style: "subheadline"; color: root.ink2; elide: Text.ElideRight
        }
        Row {
            id: tail
            x: parent.width - width - root.panel.inset; height: parent.firstLine; spacing: 8
            Rectangle {
                visible: root.item.badge !== undefined
                anchors.verticalCenter: parent.verticalCenter
                width: Math.max(height, badge.implicitWidth + 12); height: badge.implicitHeight + 3; radius: height / 2
                color: root.lit ? Qt.alpha(root.ink, 0.22) : Theme.fill
                SText { id: badge; anchors.centerIn: parent; text: String(root.item.badge ?? ""); style: "subheadline"; emphasized: true; color: root.ink2 }
            }
            SText { visible: text !== ""; height: parent.height; verticalAlignment: Text.AlignVCenter; text: root.item.shortcut ? root.panel.shortcutText(root.item.shortcut) : ""; color: root.ink2 }
            SIcon { visible: !!root.item.items; height: parent.height; name: "chevron_right"; size: root.panel.iconSize; color: root.ink2; rightPadding: -4 }
        }
    }
    Column { // An icon of a palette
        visible: root.icons
        anchors.centerIn: parent
        spacing: 3
        opacity: root.usable ? 1 : Theme.disabledOpacity
        SIcon {
            visible: !!root.item.icon
            anchors.horizontalCenter: parent.horizontalCenter
            name: root.item.icon ?? ""; size: Math.round(root.panel.iconSize * 1.12); filled: root.item.checked === true
            color: root.lit ? root.ink : root.item.iconColor ?? root.ink
        }
        Rectangle {
            visible: root.item.color !== undefined && !root.item.icon
            anchors.horizontalCenter: parent.horizontalCenter
            width: root.panel.iconSize; height: width; radius: width / 2
            color: root.item.color ?? "transparent"; border.width: 1; border.color: Theme.controlBorder
            SIcon { anchors.centerIn: parent; visible: root.item.checked === true; name: "check"; size: parent.width * 0.8; weight: 700; color: Theme.onColor(parent.color) }
        }
        SText { visible: root.cell.labels === true; width: root.width - 6; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; text: String(root.item.text ?? ""); style: "subheadline"; color: root.ink }
    }
}
