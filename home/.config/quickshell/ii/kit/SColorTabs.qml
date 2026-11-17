import QtQuick

/** A small segmented control. One stop for Tab, arrows choose, a drag moves the thumb over the segments. */
SControl {
    id: root
    property var options: [] // Strings
    property int currentIndex: 0
    property real minimumSegment: 0
    signal picked(int index)

    readonly property real segment: Math.max(minimumSegment, widest.width + m.padding * 1.6)
    readonly property int under: Math.max(0, Math.min(options.length - 1, Math.floor(pressPoint.x / (width / options.length))))
    function choose(i: int): void { if (i >= 0 && i < options.length && i !== currentIndex) picked(i); } // The owner sets currentIndex: a write here would break its binding

    role: Accessible.PageTabList
    Accessible.description: options[currentIndex] ?? ""
    implicitWidth: segment * options.length
    implicitHeight: m.height
    onClicked: if (!byKeyboard) choose(under)
    Keys.onLeftPressed: { byKeyboard = true; choose(currentIndex - 1); }
    Keys.onRightPressed: { byKeyboard = true; choose(currentIndex + 1); }

    Item { id: widest; visible: false; width: childrenRect.width; Column { Repeater { model: root.options; SText { required property string modelData; text: modelData; font.pixelSize: root.m.font; emphasized: true } } } }
    Rectangle {
        id: plate
        anchors.fill: parent
        radius: Math.min(root.m.radius, height / 2)
        color: Theme.fill
        border { width: Theme.increaseContrast ? 1 : 0; color: Theme.controlBorder }
        SFocusRing { shown: root.focusVisible }
    }
    SLiquidSelection {
        readonly property int place: root.down && !root.byKeyboard ? root.under : root.currentIndex // Goes under the finger at once
        target: Qt.rect(root.width / root.options.length * place + 2, 2, root.width / root.options.length - 4, root.height - 4)
        held: root.down && !root.byKeyboard
        radius: Math.min(height / 2, Theme.concentric(plate.radius, 2) + swell)
        border.width: 0
        rim: false
    }
    Repeater {
        model: root.options
        SText {
            required property string modelData
            required property int index
            readonly property bool chosen: root.currentIndex === index
            x: root.width / root.options.length * index
            width: root.width / root.options.length
            height: root.height
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            text: modelData
            font.pixelSize: root.m.font
            font.weight: chosen ? 600 : 500
            color: Theme.label
        }
    }
}
