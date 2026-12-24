pragma ComponentBehavior: Bound
import qs.services
import qs.kit
import qs.modules.common
import QtQuick

/** The panel "Widgets": a live sample of each kind in the chosen size. A click puts it on the first free place, a drag where it is let go. */
SPanel {
    id: root
    required property WidgetBoard board
    required property var screen
    property Item wallpaper: null
    property WallpaperBlur blur: null // Shared with the widgets on the desktop
    property real floor: screen.height // The lower edge of the panel
    property string size: "small"
    property string type: "" // Only this one, "": all
    readonly property var types: Object.keys(root.board.types).filter(type => root.board.types[type].available ?? true)
    onTypesChanged: if (type !== "" && !types.includes(type)) type = ""
    onTypeChanged: {
        strip.horizontal.scrollTo(strip.horizontal.minimum, false);
        change.restart();
    }
    NumberAnimation { id: change; target: tiles; property: "opacity"; from: 0; to: 1; duration: Theme.duration(160) }
    Connections {
        target: DesktopEdit
        function onGalleryChanged(): void { if (DesktopEdit.gallery) root.type = ""; } // Opened again before it was gone
    }
    readonly property var kinds: types.reduce((all, type) => { // { type, name, options }
        const kind = root.board.types[type], choice = kind.options.find(option => option.key === kind.variants);
        const shown = (choice?.choices ?? []).filter(c => c.sample ?? true), instead = board.readOnly ? shown.map(c => c.instead) : [];
        return all.concat(choice ? choice.choices.filter(c => (shown.includes(c) || instead.includes(c.value)) && !(board.readOnly && c.instead)).map(c => ({ type, name: c.name, options: { [choice.key]: c.value } })) : [{ type, name: kind.name, options: null }]);
    }, [])
    readonly property real sampleHeight: Math.min(screen.height * 0.3, root.board.boxOf(screen, "small", { column: 0, row: 0 }).height) // The small ones are in their real size
    /** The pointer has left the sample with it: a point of the sample, 0…1, and one of the window */
    signal pulled(string type, string size, var options, real scale, point grip, point at)
    signal moved(point at)
    signal released
    signal keyed(var event)
    closesOnEscape: false
    Keys.onPressed: event => keyed(event)
    signal added(string type, string size, var options, rect from)

    function sizeFor(type: string): string { // The chosen one, or the largest that is not larger
        const all = ["small", "medium", "large"], own = root.board.types[type].sizes;
        for (let i = all.indexOf(size); i >= 0; i--) if (own.includes(all[i])) return all[i];
        return own[0];
    }

    title: Translation.tr("Widgets")
    panelWidth: Math.min(screen.width - 48, Math.round(1100 * Theme.textScale)) // Not by the samples: their size changes, and the panel stays where it is
    // By numbers and not by the content: the place of the panel is taken from it before the rows have their size
    readonly property real wordsHeight: Math.ceil((Theme.textSize("body") + Theme.textSize("subheadline") * (board.readOnly ? 2 : 1)) * 1.3)
    readonly property real tileHeight: sampleHeight + 8 + wordsHeight + 4
    panelHeight: Math.max(30, Theme.textSize("subheadline") * 1.3 + 12) + padding * 2 + Theme.metrics("regular").height + body.spacing + tileHeight + 12
    position: Qt.point(Math.round((screen.width - panelWidth) / 2), Math.round(floor - panelHeight))
    // The panel can only show Theme.backdrop, and that is for all windows. Alone it would be see-through over the widgets
    Component.onCompleted: {
        const glass = Array.from(card.children).find(item => item instanceof SGlass);
        if (glass) {
            glass.opaque = true;
            glass.backdrop = Qt.binding(() => root.wallpaper);
        }
    }

    Column {
        id: body
        width: parent.width
        spacing: 6
        Item {
            width: parent.width
            height: sizes.height
            SScrollView { // On a narrow screen with large text the symbols do not all fit
                id: filter
                anchors { left: parent.left; right: sizes.left; rightMargin: 16 }
                height: parent.height
                axes: "horizontal"
                scrollIndicators: "hidden"
                activeFocusOnTab: false
                Row {
                    spacing: 10
                    SPicker {
                        id: chooser
                        text: Translation.tr("Widget type")
                        labelsHidden: true
                        pickerStyle: "palette"
                        focusOnPress: false
                        options: [{ text: Translation.tr("All"), icon: "widgets", tag: "" }].concat(root.types.map(type => ({ text: root.board.types[type].name, icon: root.board.types[type].icon, tag: type })))
                        selection: root.type
                        onPicked: tag => root.type = tag
                    }
                    SText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: chooser.items[chooser.currentIndex]?.text ?? ""
                        emphasized: true
                        color: root.ink
                        Accessible.ignored: true
                    }
                }
            }
            SPicker {
                id: sizes
                anchors.right: parent.right
                text: Translation.tr("Size")
                labelsHidden: true
                pickerStyle: "segmented"
                focusOnPress: false
                options: ["small", "medium", "large"].map(tag => ({ text: root.board.sizeNames[tag], tag }))
                selection: root.size
                onPicked: tag => root.size = tag
            }
        }
        SScrollView {
            id: strip
            x: -6 // Room for the ring of the focus, which is cut off here
            width: parent.width + 12
            height: root.tileHeight + 12
            contentMargins: ({ leading: 6, trailing: 6 })
            axes: "horizontal"
            label: root.title
            Row {
                id: tiles
                y: 6
                x: Math.max(0, (body.width - width) / 2)
                spacing: 14
                Repeater {
                    model: root.kinds
                    Tile {}
                }
            }
            MouseArea { // A wheel with fine steps, too, goes along the only way there is
                anchors.fill: parent
                parent: strip
                z: 1
                acceptedButtons: Qt.NoButton
                cursorShape: undefined
                onWheel: event => {
                    const along = by => Qt.point(Math.abs(by.x) > Math.abs(by.y) ? by.x : by.y, 0);
                    strip.wheel({ pixelDelta: along(event.pixelDelta), angleDelta: along(event.angleDelta), phase: event.phase, modifiers: 0, x: event.x, y: event.y });
                }
            }
        }
    }

    component Tile: SControl {
        id: tile
        required property var modelData
        readonly property string size: root.sizeFor(modelData.type)
        readonly property string name: modelData.name
        visible: root.type === "" || root.type === modelData.type // Not made anew: going back to all would stutter
        readonly property bool room: root.board.freePlace(root.screen, sample.extent) !== null
        readonly property real shrink: root.sampleHeight / sample.height
        property bool carrying: false
        width: Math.max(Math.round(sample.width * shrink), Math.round(110 * Theme.textScale))
        height: root.tileHeight
        enabled: room
        preventStealing: true
        cursorShape: carrying ? Qt.ClosedHandCursor : Qt.PointingHandCursor
        label: [modelData.options ? root.board.types[modelData.type].name : "", name, caption.text].filter(t => t).join(", ")
        Accessible.description: [root.board.types[modelData.type].note, root.board.readOnly && root.board.types[modelData.type].personal ? Translation.tr("Visible without the password") : ""].filter(t => t).join(". ")

        onFocusVisibleChanged: if (focusVisible) strip.scrollTo(tile, undefined, true)

        property point start
        onPressed: {
            start = pressPoint;
            carrying = false;
        }
        onPressPointChanged: {
            const at = mapToItem(null, pressPoint.x, pressPoint.y);
            if (carrying) return root.moved(at);
            if (!mouseDown || Math.hypot(pressPoint.x - start.x, pressPoint.y - start.y) < Application.styleHints.startDragDistance) return;
            const from = mapToItem(stage, start.x, start.y);
            carrying = true;
            root.pulled(modelData.type, size, modelData.options, shrink, Qt.point(from.x / stage.width, from.y / stage.height), at);
        }
        property bool mouseDown: false
        onDownChanged: if (down && !keyDown) mouseDown = true
        onReleased: {
            mouseDown = false;
            if (!carrying) return;
            root.released();
            Qt.callLater(() => carrying = false); // After `clicked`
        }
        onClicked: {
            if (carrying) return;
            const corner = stage.mapToItem(null, 0, 0);
            root.added(modelData.type, size, modelData.options, Qt.rect(corner.x, corner.y, stage.width, stage.height));
        }

        Item {
            id: stage
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.round(sample.width * tile.shrink)
            height: root.sampleHeight
            visible: tile.x + tiles.x + tile.width > strip.contentOffsetX && tile.x + tiles.x < strip.contentOffsetX + strip.width // Each may blur its piece of the wallpaper
            opacity: tile.carrying ? 0.3 : 1
            scale: tile.down && !tile.carrying && !Theme.reduceMotion ? 0.96 : 1
            Behavior on scale { SSpring { response: 0.3; dampingFraction: 0.6; epsilon: 0.001 } }
            WidgetSample {
                id: sample
                board: root.board
                screen: root.screen
                type: tile.modelData.type
                options: tile.modelData.options
                backdrop: root.wallpaper
                blur: root.blur
                size: tile.size
                scale: tile.shrink
                transformOrigin: Item.TopLeft
            }
            SFocusRing { shown: tile.focusVisible; targetRadius: Theme.radius.sheet * tile.shrink }
        }
        Column {
            anchors { top: stage.bottom; topMargin: 8 }
            width: parent.width
            SText { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: tile.name; emphasized: true; elide: Text.ElideRight; Accessible.ignored: true }
            SText {
                id: caption
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: !tile.room ? Translation.tr("No room") : root.board.sizeNames[tile.size]
                style: "subheadline"
                color: root.ink2
                elide: Text.ElideRight
                Accessible.ignored: true
            }
            SText {
                width: parent.width
                visible: root.board.readOnly && (root.board.types[tile.modelData.type].personal ?? false)
                horizontalAlignment: Text.AlignHCenter
                text: Translation.tr("Visible without the password")
                style: "subheadline"
                color: root.ink2
                elide: Text.ElideRight
                Accessible.ignored: true
            }
        }
    }
}
