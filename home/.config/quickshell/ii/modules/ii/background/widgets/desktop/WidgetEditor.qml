pragma ComponentBehavior: Bound
import qs.services
import qs.kit
import qs.modules.common
import QtQuick

/** What lies over the widgets in the edit mode: the gallery, the two buttons, the options of a widget and a sample under the pointer. */
Item {
    id: root
    required property WidgetLayer desktop
    readonly property bool shown: desktop.editing
    readonly property WidgetBoard board: desktop.board
    readonly property var screen: desktop.screen
    readonly property var dock: Config.options.dock
    // The Dock comes out on an empty workspace also when it is not pinned
    readonly property real floor: board.readOnly ? Math.min(height, ...Object.values(board.zones[screen.name] ?? {}).filter(area => area.y > height / 2).map(area => area.y)) - 16 // Above the bar with the password
        : height - 16 - (dock.enable ? dock.height + 6 + Appearance.sizes.hyprlandGapsOut : 0)
        - (Config.options.bar.bottom && !Config.options.bar.vertical ? Appearance.sizes.barHeight : 0)
    signal gone

    opacity: shown ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: Theme.duration(200) } }
    enabled: shown
    property bool ready: false
    Component.onCompleted: {
        ready = true;
        desktop.forceActiveFocus();
    }
    readonly property bool over: ready && !shown && opacity === 0 && !(gallery.item?.onScreen ?? false) && !(options.item?.onScreen ?? false)
    onOverChanged: if (over) Qt.callLater(gone)
    onShownChanged: if (!shown) drop(false)

    // Something that had the focus is gone: the keys stay here
    readonly property Item focused: Window.activeFocusItem
    onFocusedChanged: if (shown && Window.active && (!focused || focused === Window.contentItem)) Qt.callLater(() => { if (shown && !Window.activeFocusItem?.parent) desktop.forceActiveFocus(); })

    // ---- The gallery

    Loader {
        id: gallery
        readonly property bool wanted: root.shown && DesktopEdit.gallery && root.desktop.held === null // Out of the way of a widget
        onWantedChanged: update()
        Component.onCompleted: update()
        function update(): void {
            if (wanted && !item) setSource(Qt.resolvedUrl("WidgetGallery.qml"), { board: root.board, screen: root.screen, wallpaper: root.desktop.backdrop, floor: buttons.y - 12 });
            if (item) item.isPresented = wanted;
        }
        onLoaded: {
            item.wallpaper = Qt.binding(() => root.desktop.backdrop);
            item.blur = Qt.binding(() => root.desktop.sharedBlur);
            item.floor = Qt.binding(() => buttons.y - 12);
            item.isPresented = wanted;
        }
        Connections {
            target: gallery.item
            function onIsPresentedChanged(): void { if (gallery.wanted && !gallery.item.isPresented) DesktopEdit.gallery = false; } // Its own button
            function onClosed(): void { if (!gallery.wanted && !DesktopEdit.gallery) gallery.source = ""; }
            function onKeyed(event): void { root.desktop.handleKey(event); }
            function onAdded(type: string, size: string, options: var, from: rect): void {
                const id = root.put(type, size, null, options);
                if (id !== "") root.desktop.frameOf(id)?.arrive(from.x, from.y);
            }
            function onPulled(type: string, size: string, options: var, scale: real, grip: point, at: point): void {
                root.carried = ghost.createObject(root.Window.contentItem, { type, size, options, from: scale, grip, at }) as WidgetGhost;
            }
            function onMoved(at: point): void { if (root.carried) root.carried.at = at; }
            function onReleased(): void { root.drop(true); }
        }
        Binding { // Its places are under it: once the sample has left the panel, the panel gives way
            target: gallery.item
            property: "opacity"
            value: root.carried?.out ? 0.12 : 1
        }
    }
    function put(type: string, size: string, place: var, options: var): string {
        const id = root.board.add(type, size, screen, place, options);
        if (id !== "" && root.board.saved.hidden) root.board.saved.hidden = false;
        return id;
    }

    // ---- A sample under the pointer

    property WidgetGhost carried: null
    component WidgetGhost: WidgetSample {
        id: sample
        required property real from
        required property point grip
        required property point at
        property bool out: false
        readonly property rect panel: gallery.item ? Qt.rect(gallery.item.card.x, gallery.item.card.y, gallery.item.card.width, gallery.item.card.height) : Qt.rect(0, 0, 0, 0)
        onAtChanged: if (at.x < panel.x || at.y < panel.y || at.x > panel.right || at.y > panel.bottom) out = true
        readonly property var landing: out ? root.board.landing(root.screen, extent, x, y, "") : null
        readonly property var target: landing ? { size: extent, place: landing } : null
        board: root.board
        screen: root.screen
        backdrop: root.desktop.backdrop
        blur: root.desktop.sharedBlur
        floats: true
        z: 100000
        x: at.x - grip.x * width
        y: at.y - grip.y * height
        property real grown: 0
        Behavior on grown { SSpring { response: 0.3; dampingFraction: 0.8; epsilon: 0.001 } }
        Component.onCompleted: grown = 1
        transform: Scale {
            origin.x: sample.grip.x * sample.width
            origin.y: sample.grip.y * sample.height
            xScale: sample.from + (1 - sample.from) * sample.grown
            yScale: xScale
        }
    }
    Component { id: ghost; WidgetGhost {} }
    function drop(keep: bool): void {
        const sample = carried;
        if (!sample) return;
        carried = null;
        if (keep && sample.landing) {
            const id = put(sample.type, sample.size, sample.landing, sample.options);
            if (id !== "") desktop.frameOf(id)?.arrive(sample.x, sample.y);
        }
        sample.destroy();
    }

    // ---- The options

    Loader {
        id: options
        readonly property string wanted: root.shown ? DesktopEdit.configuring : ""
        property string shownId: ""
        onWantedChanged: update()
        Component.onCompleted: update()
        function update(): void {
            if (wanted === shownId) return;
            if (item) return item.dismiss(); // The next one opens when this is closed
            const frame = root.desktop.frameOf(wanted);
            shownId = frame ? wanted : "";
            if (frame) setSource(Qt.resolvedUrl("WidgetOptions.qml"), { frame, board: root.board });
            else DesktopEdit.configuring = "";
        }
        onLoaded: item.present()
        Connections {
            target: options.item
            function onDismissed(): void { if (DesktopEdit.configuring === options.shownId) DesktopEdit.configuring = ""; }
            function onClosed(): void {
                options.source = "";
                options.shownId = "";
                options.update();
            }
        }
    }

    // ---- The buttons

    Row {
        id: buttons
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.floor - Theme.metrics("large").height // Not its own height: the gallery needs the place before that is known
        spacing: 12
        SButton {
            text: Translation.tr("Add")
            icon: "add"
            buttonStyle: "glass"
            controlSize: "large"
            backdrop: root.desktop.backdrop
            Accessible.checkable: true
            Accessible.checked: DesktopEdit.gallery
            onTriggered: DesktopEdit.gallery = !DesktopEdit.gallery
        }
        SButton {
            text: Translation.tr("Done")
            buttonStyle: "glassProminent"
            controlSize: "large"
            backdrop: root.desktop.backdrop
            onTriggered: DesktopEdit.finish(true)
        }
    }

    Rectangle {
        visible: DesktopEdit.gallery && root.desktop.ids.length === 0 && !root.carried
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.round(parent.height * 0.3)
        width: hint.implicitWidth + 40
        height: hint.implicitHeight + 24
        radius: height / 2
        color: Theme.raisedBg
        border { width: 1; color: Theme.separator }
        SText { id: hint; anchors.centerIn: parent; text: root.board.readOnly ? Translation.tr("Drag a widget to the lock screen") : Translation.tr("Drag a widget to the desktop"); style: "title3" }
    }
}
