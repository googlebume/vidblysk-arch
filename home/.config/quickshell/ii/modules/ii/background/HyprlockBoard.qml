pragma ComponentBehavior: Bound
import qs.services
import qs.modules.common
import qs.modules.ii.background.widgets.desktop
import QtQuick
import QtQuick.Window

/**
 * The widgets of one screen as pictures for hyprlock, see HyprlockPictures.qml. In the window of the wallpaper, but nothing of it is seen there: also not in the moment after the password.
 * A picture is taken when the window has drawn a frame, at most once a second. While the monitor is off there are no frames.
 */
Item {
    id: root
    required property var screen
    width: 0
    height: 0
    clip: true

    readonly property var pictures: HyprlockPictures.picturesOn(screen)
    Item { // At the place it has on the screen: the widgets look at what is under them
        width: root.screen.width
        height: root.screen.height
        Item {
            id: ground
            anchors.fill: parent
            Rectangle { anchors.fill: parent; color: HyprlockPictures.ground.color }
            Image { // Blurred by save.sh. Not asynchronous: this all may be gone before it has come
                anchors.fill: parent
                source: HyprlockPictures.ground.picture
                fillMode: Image.PreserveAspectCrop
                asynchronous: false
                cache: false
            }
            Rectangle { anchors.fill: parent; color: HyprlockPictures.ground.dim }
        }
        WidgetLayer {
            id: layer
            anchors.fill: parent
            board: LockWidgets
            screen: root.screen
            backdrop: ground
            layout: HyprlockPictures.placesOn(root.screen)
            shown: true
        }
        Repeater {
            id: cells
            model: root.pictures.length
            ShaderEffectSource { // With the shadow, which is outside of the widget
                required property int index
                readonly property var picture: root.pictures[index] ?? null
                readonly property real dpr: HyprlockPictures.scaleOf(root.screen)
                width: (picture?.width ?? 0) / dpr
                height: (picture?.height ?? 0) / dpr
                sourceRect: Qt.rect(-HyprlockPictures.pad, -HyprlockPictures.pad, width, height)
            }
        }
    }

    property bool taking: false
    property bool dirty: false
    property double last: 0
    Connections {
        target: root.Window.window
        function onAfterAnimating(): void { if (!root.taking && !own.running) root.ask(); }
    }
    function ask(): void {
        if (dirty) return;
        dirty = true;
        next.interval = Math.max(50, 1000 - (Date.now() - last));
        next.start();
    }
    Timer { id: next; onTriggered: root.take() }
    Timer { id: own; interval: 60 } // The frame of the taking itself
    Timer { running: true; interval: 60000; repeat: true; onTriggered: root.ask() } // For a change in that very moment
    Timer { id: first; running: true; interval: 350 } // They come in with an animation
    function take(): void {
        dirty = false;
        if (first.running) return ask();
        const ready = [];
        let fresh = false;
        for (let i = 0; i < cells.count; i++) {
            const cell = cells.itemAt(i), frame = cell?.picture ? layer.frameOf(cell.picture.id) : null;
            if (!frame) continue;
            if (cell.sourceItem !== frame) {
                cell.sourceItem = frame;
                fresh = true;
            }
            if (!frame.content?.loading) ready.push(cell);
        }
        if (fresh) return ask(); // They are drawn with the next frame
        if (ready.length === 0) return;
        last = Date.now();
        taking = true;
        const files = [];
        let left = ready.length;
        const done = () => {
            if (--left > 0) return;
            taking = false;
            own.start();
            if (files.length > 0) HyprlockPictures.put(files);
        };
        for (const cell of ready) {
            const file = cell.picture.file;
            if (!cell.grabToImage(result => {
                if (result.saveToFile(`${HyprlockPictures.dir}/.new-${file}`)) files.push(file);
                done();
            }, Qt.size(Math.round(cell.width), Math.round(cell.height)))) done(); // In px of the window, it counts its scale in itself
        }
    }
}
