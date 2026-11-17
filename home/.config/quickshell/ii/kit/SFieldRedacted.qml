import QtQuick
import QtQuick.Effects

/** .redacted(reason: .placeholder): bars in the size of the real content, so that nothing moves when it arrives */
Item {
    id: root
    default property alias content: holder.data
    property bool isRedacted: true
    property bool shimmer: true
    property var bars: []
    implicitWidth: holder.childrenRect.width
    implicitHeight: holder.childrenRect.height
    Accessible.name: isRedacted ? Theme.tr("Завантаження") : ""
    Accessible.role: Accessible.Grouping
    onIsRedactedChanged: measure()
    onWidthChanged: Qt.callLater(measure)
    onHeightChanged: Qt.callLater(measure)
    Component.onCompleted: Qt.callLater(measure)
    function measure(): void {
        const found = [];
        const walk = item => {
            for (const c of item.children) {
                if (!c.visible || c.width < 1 || c.height < 1) continue;
                const p = c.mapToItem(holder, 0, 0);
                if (c.lineCount !== undefined) {
                    const h = c.contentHeight / c.lineCount;
                    for (let i = 0; i < c.lineCount; i++) found.push({ x: p.x, y: p.y + i * h + h * 0.16, w: c.contentWidth * (c.lineCount > 1 && i === c.lineCount - 1 ? 0.6 : 1), h: h * 0.68, r: 4 });
                } else if (c.children.length && c.radius === undefined) walk(c); // A plate is one shape with what is on it
                else found.push({ x: p.x, y: p.y, w: c.width, h: c.height, r: c.radius ?? 6 });
            }
        };
        if (isRedacted) { walk(holder); bars = found; }
    }
    Item {
        id: holder
        width: parent.width
        height: childrenRect.height
        enabled: !root.isRedacted
        opacity: root.isRedacted ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: Theme.duration(260) } }
    }
    Item {
        id: shapes
        anchors.fill: parent
        visible: opacity > 0
        opacity: root.isRedacted ? 1 : 0
        layer.enabled: visible && shine.visible
        Behavior on opacity { NumberAnimation { duration: Theme.duration(200) } }
        Repeater { model: root.bars; Rectangle { required property var modelData; x: modelData.x; y: modelData.y; width: modelData.w; height: modelData.h; radius: Math.min(modelData.r, height / 2); color: Theme.fill } }
    }
    Item {
        id: band
        anchors.fill: parent
        visible: false
        layer.enabled: shine.visible
        clip: true
        Rectangle {
            id: light
            property real phase: 0
            width: Math.max(90, parent.width * 0.45); height: parent.height
            x: -width + phase * (parent.width + width)
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: "transparent" }
                GradientStop { position: 0.5; color: Theme.fillPressed }
                GradientStop { position: 1; color: "transparent" }
            }
            SSeen { id: eye; item: root; active: shine.visible }
            NumberAnimation on phase { running: shine.visible && eye.seen; loops: Animation.Infinite; from: 0; to: 1; duration: 1500 * Theme.slow }
        }
    }
    MultiEffect {
        id: shine
        anchors.fill: parent
        visible: root.isRedacted && root.shimmer && root.visible && !Theme.reduceMotion && root.width > 0
        source: band
        maskEnabled: true
        maskSource: bright
        autoPaddingEnabled: false
    }
    Item { // The mask needs full opacity
        id: bright
        anchors.fill: parent
        visible: false
        layer.enabled: shine.visible
        Repeater { model: root.bars; Rectangle { required property var modelData; x: modelData.x; y: modelData.y; width: modelData.w; height: modelData.h; radius: Math.min(modelData.r, height / 2) } }
    }
}
