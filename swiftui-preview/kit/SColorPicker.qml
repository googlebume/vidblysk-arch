import QtQuick
import QtQuick.Window
import "SColorMath.js" as C

/**
 * ColorPicker("Колір", selection:, supportsOpacity:). A color well that opens SColorPanel.
 * A color can be dragged from one well to another.
 */
Item {
    id: root
    property string title
    property color selection: Theme.blue
    property bool supportsOpacity: true
    property string controlSize: "regular"
    property var savedColors: []
    readonly property string hex: C.hex(selection)
    readonly property alias well: well
    readonly property alias popup: popup
    property alias opaque: popup.opaque // Of the popup, over a window of glass
    readonly property alias panel: panelLoader.item
    readonly property alias sampler: sampler
    signal edited(color value)
    signal savedColorsEdited(var colors)
    function put(c: color): void {
        const v = supportsOpacity ? c : Qt.alpha(c, 1);
        if (Qt.colorEqual(v, selection)) return;
        Theme.write(root, "selection", v);
        edited(v);
    }
    opacity: enabled || (parent && !parent.enabled) ? 1 : Theme.disabledOpacity
    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight
    Row {
        id: row
        spacing: 8
        SText { visible: root.title !== ""; height: well.height; verticalAlignment: Text.AlignVCenter; text: root.title; font.pixelSize: well.m.font }
        SControl {
            id: well
            readonly property real round: Math.min(m.radius, height / 2)
            controlSize: root.controlSize
            implicitHeight: m.height
            implicitWidth: Math.round(m.height * 1.75)
            role: Accessible.ButtonDropDown
            label: root.title || Theme.tr("Колір")
            Accessible.description: root.hex
            onClicked: { const keys = byKeyboard; popup.toggle(); if (keys && popup.shown) panel.start(); }
            plate: bed
            Rectangle {
                id: bed
                anchors.fill: parent
                radius: well.round
                color: popup.shown || drop.containsDrag ? Qt.alpha(Theme.accent, 0.35) : well.down ? Theme.fillPressed : well.hovered ? Theme.fillHover : Theme.fill
                border { width: popup.shown || drop.containsDrag ? 2 : 1; color: popup.shown || drop.containsDrag ? Theme.accent : Theme.controlBorder }
                SFocusRing { shown: well.focusVisible }
            }
            SColorChecker { anchors.fill: parent; anchors.margins: 4; radius: Theme.concentric(well.round, 4); visible: root.selection.a < 1 }
            Rectangle { anchors.fill: parent; anchors.margins: 4; radius: Theme.concentric(well.round, 4); color: root.selection; border { width: 1; color: Theme.controlBorder } }
            DragHandler {
                id: drag
                target: null
                onActiveChanged: if (active) popup.close(); else ghost.Drag.drop()
            }
            DropArea { id: drop; anchors.fill: parent; keys: ["swiftui/color"]; enabled: root.enabled && !drag.active; onDropped: event => root.put(event.source.color) }
        }
    }
    Rectangle { // The color under the pointer while it is dragged
        id: ghost
        parent: root.Window.contentItem
        visible: drag.active
        z: 9999
        width: 22; height: 22; radius: 6
        x: drag.centroid.scenePosition.x - 11
        y: drag.centroid.scenePosition.y - 11
        color: root.selection
        border { width: 2; color: Theme.knob }
        Drag.active: drag.active
        Drag.keys: ["swiftui/color"]
        Drag.hotSpot: Qt.point(11, 11)
    }
    SDatePopup {
        id: popup
        source: well
        Loader {
            id: panelLoader
            active: popup.visible || item !== null // Stays after the first opening and remembers the tab
            focus: true
            sourceComponent: SColorPanel {
                selection: root.selection
                supportsOpacity: root.supportsOpacity
                savedColors: root.savedColors
                onPicked: value => root.put(value)
                onSavedColorsEdited: colors => { root.savedColors = colors; root.savedColorsEdited(colors); }
                onEyedropperRequested: { popup.close(); sampler.start(); }
            }
        }
    }
    SColorSampler { id: sampler; onSampled: value => { root.put(Qt.alpha(value, root.selection.a)); popup.open(); } }
}
