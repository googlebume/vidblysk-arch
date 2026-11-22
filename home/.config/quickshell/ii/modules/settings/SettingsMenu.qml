import QtQuick
import QtQuick.Layouts
import qs.modules.common.widgets
import qs.kit

/**
 * SPopUpButton whose menu exists only while it is open: a closed SPopUpButton takes 1.3 MB, and a page has up to ten of them.
 * Shows `current` and only reports what the user picks.
 */
SControl {
    id: root
    property var choices: [] // [{ displayName, value, icon? }]
    property int current: -1
    property string placeholder
    property string title // Accessible name of the choice
    readonly property real naturalWidth: 260 // See ContentSubsection
    readonly property var chosen: choices[current] ?? null
    readonly property bool isOpen: menu.item?.isOpen ?? false
    signal picked(int index)

    Layout.preferredWidth: naturalWidth
    Layout.fillWidth: true
    implicitWidth: naturalWidth
    implicitHeight: m.height
    role: Accessible.ComboBox
    label: title === "" ? words.text : `${title}: ${words.text}`
    plate: plate
    onPressed: {
        menu.active = true;
        menu.item.press(root, "over");
    }
    onClicked: if (!menu.active) open() // From a screen reader
    Keys.onUpPressed: open()
    Keys.onDownPressed: open()
    function open(): void {
        menu.active = true;
        menu.item.open(root, "over");
    }

    Loader {
        id: menu
        active: false
        sourceComponent: SMenu {
            readonly property bool gone: !isOpen && !surface.visible
            property bool used: false
            opaque: true // It lies over its own window, which Hyprland does not blur
            label: root.title
            minimumWidth: root.width
            sourceInset: root.m.padding
            items: root.choices.map((choice, index) => ({ text: choice.displayName ?? "", icon: choice.icon ?? "", checked: index === root.current, index: index }))
            onOpened: used = true
            onGoneChanged: if (gone && used) Qt.callLater(root.forget)
            onChosen: item => { if (item.index !== root.current) root.picked(item.index); }
        }
    }
    function forget(): void { if (menu.item?.gone) menu.active = false; }

    SMenuPlate {
        id: plate
        anchors.fill: parent
        radius: Math.min(root.m.radius, height / 2)
        down: root.down || root.isOpen
        hovered: root.hovered
        focusShown: root.focusVisible
    }
    MaterialSymbol {
        id: glyph
        visible: text !== ""
        x: root.m.padding
        anchors.verticalCenter: parent.verticalCenter
        text: root.chosen?.icon ?? ""
        iconSize: root.m.icon
        color: plate.ink
    }
    SText {
        id: words
        x: root.m.padding + (glyph.visible ? root.m.icon + root.m.gap : 0)
        width: mark.x - x - 4
        anchors.verticalCenter: parent.verticalCenter
        text: root.chosen?.displayName ?? root.placeholder
        elide: Text.ElideRight
        font.pixelSize: root.m.font
        font.weight: 500
        color: root.chosen ? plate.ink : Theme.label2
    }
    MaterialSymbol {
        id: mark
        anchors { right: parent.right; rightMargin: root.m.padding - 5; verticalCenter: parent.verticalCenter }
        text: "unfold_more"
        iconSize: root.m.icon
        color: Qt.alpha(plate.ink, plate.ink.a * 0.8)
    }
}
