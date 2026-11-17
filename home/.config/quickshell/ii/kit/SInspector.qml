import QtQuick

/** .inspector(isPresented:): a column at the trailing side. The content gives it place; in a narrow view it comes over the content as a sheet from below. */
FocusScope {
    id: root
    property bool isPresented: true
    property Component inspector: null
    default property alias content: main.data
    property var columnWidth: ({ min: 150, ideal: 190, max: 300 }) // .inspectorColumnWidth
    property real inspectorWidth: columnWidth.ideal
    property real compactBelow: 420
    property real topInset: 0
    property color background: Theme.groupedBg
    readonly property bool compact: width > 0 && width < compactBelow
    readonly property real taken: compact ? 0 : inspectorWidth * slide.value // How much the toolbar and the content lose
    readonly property alias inspectorItem: loader.item
    clip: true
    onIsPresentedChanged: slide.go(isPresented ? 1 : 0)
    Component.onCompleted: slide.jump(isPresented ? 1 : 0)
    SNavSpring { id: slide; response: 0.4; dampingFraction: 0.86 }
    Item { id: main; width: parent.width - root.taken; height: parent.height }
    Rectangle { anchors.fill: parent; color: Theme.scrim; visible: root.compact && slide.value > 0.001; opacity: slide.value; MouseArea { anchors.fill: parent; cursorShape: Qt.ArrowCursor; onClicked: root.isPresented = false; onWheel: e => e.accepted = true } }
    Rectangle {
        id: panel
        visible: slide.value > 0.001
        enabled: root.isPresented
        opacity: slide.fade
        x: root.compact ? 8 : parent.width - root.taken
        y: root.compact ? parent.height - (height - 20) * slide.value : 0
        width: root.compact ? parent.width - 16 : root.inspectorWidth
        height: root.compact ? parent.height * 0.62 + 20 : parent.height
        radius: root.compact ? Theme.radius.sheet : 0
        color: root.compact ? Theme.raisedBg : root.background
        Accessible.role: Accessible.Pane
        Accessible.name: Theme.tr("Інспектор")
        Rectangle { visible: !root.compact; width: 1; height: parent.height; color: Theme.separator }
        Loader { id: loader; anchors.fill: parent; anchors.topMargin: root.compact ? 8 : root.topInset; anchors.bottomMargin: root.compact ? 20 : 0; sourceComponent: root.inspector }
        MouseArea {
            id: edge
            property real grab
            visible: !root.compact
            x: -4; width: 9; height: parent.height
            hoverEnabled: true
            preventStealing: true
            cursorShape: Qt.SplitHCursor
            onPressed: e => { glide.hold(); grab = mapToItem(root, e.x, 0).x + root.inspectorWidth; }
            onPositionChanged: e => {
                if (!pressed) return;
                const want = grab - mapToItem(root, e.x, 0).x;
                root.isPresented = want > root.columnWidth.min * 0.55;
                if (root.isPresented) root.inspectorWidth = Math.max(root.columnWidth.min, Math.min(root.columnWidth.max, want));
            }
            onDoubleClicked: { glide.jump(root.inspectorWidth); glide.target = root.columnWidth.ideal; }
            SSpringValue { id: glide; duration: 0.35; onValueChanged: if (running) root.inspectorWidth = value; onSettled: root.inspectorWidth = value }
            Rectangle { anchors.centerIn: parent; width: 3; height: 36; radius: 2; color: Theme.label3; opacity: edge.pressed ? 1 : edge.containsMouse ? 0.7 : 0; Behavior on opacity { NumberAnimation { duration: Theme.duration(140) } } }
        }
    }
}
