import QtQuick

/** The three window buttons. The symbols show on all of them when the pointer is over any, like on macOS. */
Row {
    id: root
    property bool active: true
    property bool edited: false // A dot in the close button: there are changes that are not saved
    property bool canClose: true
    property bool canMinimize: true
    property bool canZoom: true
    property real size: 14
    property var buttons: ["close", "minimize", "zoom"] // Only these
    property bool focusable: false // Tab comes to them
    signal close
    signal minimize
    signal zoom
    spacing: 9
    HoverHandler { id: over }
    Repeater {
        model: [{ name: "close", icon: "close", label: Theme.tr("Закрити вікно"), tone: "red" }, { name: "minimize", icon: "remove", label: Theme.tr("Згорнути вікно"), tone: "yellow" }, { name: "zoom", icon: "unfold_more", label: Theme.tr("Розгорнути вікно"), tone: "green" }].filter(b => root.buttons.includes(b.name))
        SControl {
            id: button
            required property var modelData
            readonly property bool lit: enabled && (root.active || over.hovered)
            width: root.size; height: root.size
            focusable: root.focusable
            focusOnPress: false
            reach: root.spacing / 2 // Half way to the next one
            opacity: 1
            label: modelData.label
            plate: face
            readonly property bool liquidApart: true // Red into yellow into green would only look dirty
            enabled: modelData.name === "close" ? root.canClose : modelData.name === "minimize" ? root.canMinimize : root.canZoom
            onClicked: modelData.name === "close" ? root.close() : modelData.name === "minimize" ? root.minimize() : root.zoom()
            Rectangle {
                id: face
                anchors.fill: parent
                radius: width / 2
                color: button.lit ? Theme.mix(Theme.system(button.modelData.tone), "#000000", button.down && !Theme.liquidGlass ? 0.25 : 0) : Theme.mix(Theme.windowBg, Theme.label, 0.2)
                border.width: 1
                border.color: Qt.rgba(0, 0, 0, 0.14)
                Behavior on color { SFade {} }
                SFocusRing { shown: button.focusVisible; targetRadius: parent.radius }
            }
            Rectangle { // Not saved
                anchors.centerIn: parent
                width: 5; height: 5; radius: 3
                visible: root.edited && button.modelData.name === "close" && !over.hovered && !button.down
                color: root.active ? Qt.rgba(0, 0, 0, 0.6) : Theme.label2
            }
            SIcon {
                anchors.centerIn: parent
                visible: (over.hovered || button.down) && button.enabled
                name: button.modelData.icon
                size: root.size - 3
                weight: 700
                rotation: button.modelData.name === "zoom" ? 45 : 0
                color: Qt.rgba(0, 0, 0, 0.62)
            }
        }
    }
}
