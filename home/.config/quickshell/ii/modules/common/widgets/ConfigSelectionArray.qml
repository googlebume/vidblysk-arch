import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions

Item {
    id: root
    implicitWidth: { // All segments on one line; that of a Flow depends on its own width
        if (menu) return flow.implicitWidth;
        let sum = 0;
        for (let i = 0; i < repeater.count; i++) sum += (repeater.itemAt(i)?.implicitWidth ?? 0) + (i > 0 ? spacing : 0);
        return Math.ceil(sum);
    }
    implicitHeight: flow.implicitHeight
    Layout.fillWidth: true
    Layout.leftMargin: Appearance.apple ? 8 : 0
    Layout.rightMargin: Appearance.apple ? 8 : 0
    property alias spacing: flow.spacing
    property list<var> options: [
        {
            "displayName": "Option 1",
            "icon": "check",
            "value": 1
        },
        {
            "displayName": "Option 2",
            "icon": "close",
            "value": 2
        },
    ]
    property var currentValue: null
    readonly property bool menu: Appearance.apple && options.length > 7 // Too many for segments: Picker(.menu)

    // On one line: a track with a selected segment that flows and can be dragged
    readonly property bool flowing: Appearance.apple && !menu && flow.height <= Appearance.sizes.controlHeight + 1
    readonly property int currentIndex: options.findIndex(option => option.value == currentValue)
    readonly property int shownIndex: finger.index >= 0 ? finger.index : currentIndex

    signal selected(var newValue)
    function pick(index: int): void { // Choosing the current option again changes nothing
        if (index >= 0 && index !== currentIndex) root.selected(root.options[index].value);
    }

    Loader {
        active: root.flowing
        sourceComponent: Rectangle {
            width: flow.implicitWidth
            height: flow.implicitHeight
            radius: height / 2
            color: Appearance.colors.colFill
            LiquidSelection {
                readonly property Item segment: repeater.revision >= 0 && root.shownIndex >= 0 ? repeater.itemAt(root.shownIndex) : null
                target: segment ? Qt.rect(segment.x + 2, 2, segment.width - 4, segment.height - 4) : Qt.rect(0, 0, 0, 0)
                held: finger.active
                labels: flow
            }
        }
    }

    Flow {
        id: flow
        width: root.width
        spacing: 2

        Repeater {
            id: repeater
            property int revision: 0 // itemAt() doesn't tell bindings about new buttons, e.g. after a change of the language
            onItemAdded: Qt.callLater(() => repeater.revision++)
            model: root.menu ? [] : root.options
            delegate: SelectionGroupButton {
                id: paletteButton
                required property var modelData
                required property int index
                onXChanged: if (Appearance.apple) updateEdges() // Moved within the line, e.g. after a resize
                onYChanged: updateEdges()
                function updateEdges() {
                    if (index === 0) {
                        paletteButton.leftmost = true
                    } else {
                        var prev = flow.children[index - 1]
                        var thisIsOnNewLine = prev && prev.y !== paletteButton.y
                        paletteButton.leftmost = thisIsOnNewLine
                        prev.rightmost = thisIsOnNewLine
                    }
                }
                leftmost: index === 0
                rightmost: index === root.options.length - 1
                buttonIcon: modelData.icon || ""
                buttonText: modelData.displayName
                toggled: root.currentValue == modelData.value
                flowing: root.flowing
                Binding on colBackground { // Otherwise the label of a disabled selection is unreadable
                    when: !Appearance.apple && paletteButton.toggled && !paletteButton.enabled
                    value: Appearance.colors.colPrimary
                }
                onClicked: {
                    root.pick(index);
                }
            }
        }

        Loader {
            active: root.menu
            visible: active
            sourceComponent: StyledComboBox {
                width: Math.min(root.width > 0 ? root.width : 260, 260)
                textRole: "displayName"
                model: root.options
                currentIndex: root.options.findIndex(option => option.value == root.currentValue)
                onActivated: index => {
                    root.pick(index);
                    currentIndex = Qt.binding(() => root.options.findIndex(option => option.value == root.currentValue));
                }
            }
        }
    }

    Item { // Above the segments: watches the pointer without taking the press from them
        anchors.fill: parent
        visible: root.flowing
        PointHandler {
            id: finger
            property int index: -1
            function under(): int {
                for (let i = 0; i < repeater.count; i++) {
                    const segment = repeater.itemAt(i);
                    if (point.position.x < segment.x + segment.width + flow.spacing) return i;
                }
                return repeater.count - 1;
            }
            acceptedButtons: Qt.LeftButton
            enabled: root.enabled
            property int startIndex: -1
            onPointChanged: if (active) index = under();
            onActiveChanged: {
                if (active) {
                    startIndex = index = under();
                } else {
                    // A plain click is handled by the segment
                    if (index !== startIndex) root.pick(index);
                    index = -1;
                }
            }
        }
    }
}
