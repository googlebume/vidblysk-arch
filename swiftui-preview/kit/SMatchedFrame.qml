import QtQuick

/**
 * .matchedGeometryEffect(id:in:properties:anchor:) for one view that goes from place to place, such as the pill of a selection.
 * It takes the frame of `source` and flies there when `source` changes. properties: frame, position, size.
 */
Item {
    id: root
    property Item source: null
    property string properties: "frame"
    property real response: 0.35
    property real dampingFraction: 0.85
    visible: source !== null
    x: ax.value; y: ay.value; width: aw.value; height: ah.value

    property bool ready: false
    function follow(): void {
        if (!source || !parent) return;
        const r = source.mapToItem(parent, 0, 0, source.width, source.height);
        const place = [[ax, r.x], [ay, r.y]], size = [[aw, r.width], [ah, r.height]];
        const all = properties === "position" ? place : properties === "size" ? size : place.concat(size);
        for (const [spring, to] of all) if (ready) spring.target = to; else spring.jump(to);
        ready = true;
    }
    onSourceChanged: Qt.callLater(follow)
    Component.onCompleted: Qt.callLater(follow)
    Connections {
        target: root.source
        function onXChanged() { Qt.callLater(root.follow); }
        function onYChanged() { Qt.callLater(root.follow); }
        function onWidthChanged() { Qt.callLater(root.follow); }
        function onHeightChanged() { Qt.callLater(root.follow); }
    }
    SSpringValue { id: ax; response: root.response; dampingFraction: root.dampingFraction }
    SSpringValue { id: ay; response: root.response; dampingFraction: root.dampingFraction }
    SSpringValue { id: aw; response: root.response; dampingFraction: root.dampingFraction }
    SSpringValue { id: ah; response: root.response; dampingFraction: root.dampingFraction }
}
