import QtQuick
import QtQuick.Effects

/**
 * A window drawn inside a page: frame, window buttons, title bar, resize by the edges with limits. The content fills the whole window and
 * goes under the bar: keep `topInset` free or give it to SScrollView.safeAreaTop. With `toolbar` the title belongs to the toolbar.
 */
FocusScope {
    id: root
    property string title
    property string subtitle // .navigationSubtitle
    property string proxyIcon // .navigationDocument: the document of the window
    property bool documentEdited: false
    property bool active: true
    property string windowStyle: "automatic" // automatic, hiddenTitleBar, plain, utility
    property SToolbar toolbar: null
    default property alias content: body.data
    property bool resizable: true // .windowResizability(.contentSize) turns it off
    property bool movable: false
    property bool canClose: true // .windowDismissBehavior
    property bool canMinimize: true
    property bool canZoom: resizable
    property real minimumWidth: 220
    property real minimumHeight: 120
    property real maximumWidth: parent?.width ?? 2000
    property real maximumHeight: 1200
    property real defaultWidth: 600 // .defaultSize
    property real defaultHeight: 360
    property color background: Theme.contentBg // .containerBackground(for: .window)
    property real wantedWidth: defaultWidth // What the person has set. The page can still be narrower
    property real wantedHeight: defaultHeight
    property bool zoomed: false
    readonly property bool utility: windowStyle === "utility"
    readonly property bool barless: windowStyle === "plain"
    readonly property real barHeight: barless ? 0 : toolbar ? toolbar.height : utility ? 24 : Math.max(32, Math.round(Theme.textSize("body") * 1.6 + 10))
    readonly property real topInset: windowStyle === "hiddenTitleBar" && !toolbar ? 0 : barHeight
    readonly property real buttonsEnd: barless ? 0 : buttons.x + buttons.width + 14 // Where the toolbar may begin
    readonly property real radius: utility ? 12 : toolbar ? Theme.radius.window + 6 : Theme.radius.window - 2
    property real barInset: 0 // The toolbar begins here if it is further: after a sidebar
    readonly property alias scene: scene // For glass over the content
    signal closeRequested
    signal minimizeRequested
    signal activated

    width: Math.min(maximumWidth, zoomed ? 100000 : Math.max(minimumWidth, wantedWidth))
    height: Math.min(maximumHeight, zoomed ? maximumHeight : Math.max(minimumHeight, wantedHeight))
    function zoom(): void { zooming.restart(); zoomed = !zoomed; }
    Timer { id: zooming; interval: 800 * Theme.slow } // Only the green button moves the edges, everything else is at once
    Behavior on width { enabled: zooming.running && !Theme.reduceMotion; SSpring { response: 0.38; dampingFraction: 0.9 } }
    Behavior on height { enabled: zooming.running && !Theme.reduceMotion; SSpring { response: 0.38; dampingFraction: 0.9 } }
    Accessible.role: Accessible.Window
    Accessible.name: title

    SShadow {
        anchors.fill: parent
        visible: !root.barless
        radius: root.radius
        blur: root.active ? 34 : 18
        offset.y: root.active ? 12 : 5
        color: Theme.shadow
        opacity: root.active ? 0.8 : 0.5
        Behavior on blur { NumberAnimation { duration: Theme.duration(160) } }
    }
    TapHandler { onPressedChanged: if (pressed) root.activated() }
    Item {
        id: clipped
        anchors.fill: parent
        layer.enabled: true
        layer.effect: MultiEffect { maskEnabled: true; maskSource: shape; maskThresholdMin: 0.5; maskSpreadAtMin: 1 }
        Item {
            id: scene // With the background: glass over an empty place would be gray
            anchors.fill: parent
            Rectangle { anchors.fill: parent; color: root.background; visible: !root.barless }
            MouseArea { // Moves the window. Lies under everything, so controls of the bar win
                anchors { left: parent.left; right: parent.right; top: parent.top }
                height: root.barHeight
                enabled: root.movable
                preventStealing: true
                property point grab
                onPressed: e => grab = Qt.point(e.x, e.y)
                onPositionChanged: e => {
                    const area = root.parent;
                    root.x = Math.max(60 - root.width, Math.min(area.width - 60, root.x + e.x - grab.x));
                    root.y = Math.max(0, Math.min(area.height - root.barHeight, root.y + e.y - grab.y));
                }
                onDoubleClicked: if (root.canZoom) root.zoom()
            }
            Item { id: body; anchors.fill: parent }
        }
        Item {
            id: bar
            visible: root.toolbar === null && !root.barless
            width: parent.width; height: root.barHeight
            opacity: root.active ? 1 : 0.55
            Rectangle { anchors.fill: parent; visible: root.utility; color: Theme.fill2; Rectangle { width: parent.width; height: 1; anchors.bottom: parent.bottom; color: Theme.separator } }
            Row {
                visible: root.windowStyle !== "hiddenTitleBar"
                readonly property real room: Math.max(0, bar.width - root.buttonsEnd * 2)
                anchors.centerIn: parent
                spacing: 5
                SIcon { id: proxy; visible: root.proxyIcon !== ""; name: root.proxyIcon; size: 15; filled: true; color: Theme.accent; anchors.verticalCenter: parent.verticalCenter }
                SText { text: root.title; emphasized: true; style: root.utility ? "subheadline" : "body"; elide: Text.ElideMiddle; width: Math.min(implicitWidth, parent.room); anchors.verticalCenter: parent.verticalCenter }
                SText { visible: root.documentEdited && bar.width > 330; text: Theme.tr("— змінено"); level: "secondary"; anchors.verticalCenter: parent.verticalCenter }
            }
        }
        Item { id: barHolder; width: parent.width; height: root.barHeight }
        SWindowButtons {
            id: buttons
            visible: !root.barless
            size: root.utility ? 11 : 14
            x: root.toolbar ? 19 : root.utility ? 9 : 12
            y: root.toolbar ? Math.round((root.toolbar.rowHeight - height) / 2) : Math.round((root.barHeight - height) / 2)
            active: root.active; edited: root.documentEdited
            canClose: root.canClose; canMinimize: root.canMinimize && !root.utility; canZoom: root.canZoom && !root.utility
            onClose: root.closeRequested()
            onMinimize: root.minimizeRequested()
            onZoom: root.zoom()
        }
    }
    onToolbarChanged: place()
    Component.onCompleted: place()
    function place(): void {
        if (!toolbar) return;
        toolbar.parent = barHolder;
        toolbar.width = Qt.binding(() => barHolder.width);
        toolbar.leadingInset = Qt.binding(() => Math.max(root.buttonsEnd, root.barInset));
        toolbar.active = Qt.binding(() => root.active);
        if (toolbar.backdrop === null) toolbar.backdrop = scene;
    }
    Item { id: shape; anchors.fill: parent; visible: false; layer.enabled: true; Rectangle { anchors.fill: parent; radius: root.radius; antialiasing: true } }
    Rectangle { // The hairline of the frame
        anchors.fill: parent
        visible: !root.barless
        radius: root.radius
        color: "transparent"
        border.width: 1
        border.color: Theme.increaseContrast ? Theme.controlBorder : Theme.separator
    }
    Item {
        id: sizer
        property bool sizing: false
        anchors.fill: parent
        visible: root.resizable
        component Grip: MouseArea {
            property bool h: false
            property bool v: false
            property point grab
            preventStealing: true
            hoverEnabled: true
            cursorShape: h && v ? Qt.SizeFDiagCursor : h ? Qt.SizeHorCursor : Qt.SizeVerCursor
            onPressed: e => { root.activated(); const p = mapToItem(root.parent, e.x, e.y); sizer.sizing = true; grab = Qt.point(p.x - root.width, p.y - root.height); root.wantedWidth = root.width; root.wantedHeight = root.height; zooming.stop(); root.zoomed = false; }
            onPositionChanged: e => {
                if (!pressed) return;
                const p = mapToItem(root.parent, e.x, e.y);
                if (h) root.wantedWidth = Math.max(root.minimumWidth, Math.min(root.maximumWidth, p.x - grab.x));
                if (v) root.wantedHeight = Math.max(root.minimumHeight, Math.min(root.maximumHeight, p.y - grab.y));
            }
            onReleased: sizer.sizing = false
            onCanceled: sizer.sizing = false
        }
        Grip { h: true; width: 8; x: parent.width - 4; y: 20; height: parent.height - 40 }
        Grip { v: true; height: 8; y: parent.height - 4; x: 20; width: parent.width - 40 }
        Grip { h: true; v: true; width: 20; height: 20; x: parent.width - 14; y: parent.height - 14 }
    }
}
