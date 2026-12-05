pragma ComponentBehavior: Bound
import qs
import qs.services
import qs.kit
import qs.modules.common
import qs.modules.ii.bar as Bar
import QtQuick
import Quickshell

/** The widgets of one screen. Lies in the window of the wallpaper, so their glass can show it. */
Item {
    id: root
    required property var screen
    required property Item backdrop
    readonly property var places: DesktopWidgets.placesOn(screen)

    // Gone at once when the screen locks: notes and tasks are nobody's business there.
    visible: opacity > 0
    opacity: 1
    states: State {
        when: GlobalStates.screenLocked
        PropertyChanges { root.opacity: 0 }
    }
    transitions: Transition {
        to: ""
        NumberAnimation { property: "opacity"; duration: Theme.duration(300) }
    }

    // Those in the list and those on their way out, with the places they had
    property var seen: []
    property var leaving: []
    property var seats: ({})
    onPlacesChanged: seats = Object.assign({}, seats, places)
    onIdsChanged: look("")
    Component.onCompleted: look("")
    function look(done: string): void {
        leaving = seen.filter(id => !ids.includes(id) && id !== done && frameOf(id) !== null);
        seen = [...ids, ...leaving];
    }

    readonly property WidgetFrame held: { // Dragged or stretched
        for (let i = 0; i < frames.count; i++) if ((frames.itemAt(i) as WidgetFrame)?.busy) return frames.itemAt(i);
        return null;
    }
    // { size, place }. A sample on its way from the gallery counts too
    readonly property var target: held?.target ?? editor.item?.carried?.target ?? null
    Loader { // Where it will land
        active: root.target !== null
        sourceComponent: Rectangle {
            property var last: root.target
            readonly property var target: root.target ?? last
            readonly property rect box: DesktopWidgets.boxOf(root.screen, target.size, target.place)
            x: box.x
            y: box.y
            width: box.width
            height: box.height
            radius: Theme.radius.sheet
            color: Qt.alpha("#808080", Theme.increaseContrast ? 0.75 : 0.45) // Seen over a bright and over a dark picture
            Behavior on x { SSpring { response: 0.25 } }
            Behavior on y { SSpring { response: 0.25 } }
        }
    }
    readonly property WallpaperBlur sharedBlur: blur.item as WallpaperBlur
    Loader {
        id: blur
        active: root.backdrop !== null && !Theme.reduceTransparency && !Theme.increaseContrast && (!DesktopWidgets.saved.hidden || root.editing)
            && general >= DesktopWidgets.sharedBlur
            && (root.editing && DesktopWidgets.lookOf(null).style === "material" || DesktopWidgets.on(root.screen.name).some(entry => { const look = DesktopWidgets.lookOf(entry); return look.style === "material" && look.blur === general && !["cookie", "plain"].includes(entry.options?.face); }))
        readonly property real general: DesktopWidgets.lookOf({ options: { style: "material" } }).blur
        sourceComponent: WallpaperBlur { backdrop: root.backdrop; level: blur.general }
    }
    Repeater {
        id: frames
        model: ScriptModel { values: DesktopWidgets.saved.hidden && !root.editing ? [] : root.seen }
        WidgetFrame {
            id: one
            screen: root.screen
            backdrop: root.backdrop
            blur: root.sharedBlur
            place: root.places[modelData] ?? (DesktopWidgets.known[modelData]?.screen === root.screen.name ? undefined : root.seats[modelData])
            leaving: root.leaving.includes(modelData)
            onFaded: root.look(modelData)
            Connections {
                target: one.content
                function onMenuAsked(spot: Item) { if (!root.editing) choice.open(spot as WidgetMenuSpot); }
            }
        }
    }

    // ---- The edit mode, see DesktopEdit.qml

    readonly property bool editing: DesktopWidgets.editedScreen === screen.name
    readonly property var ids: { // While it is edited in the order they are read: Tab goes from one to the next
        const ids = DesktopWidgets.on(screen.name).map(entry => entry.id), at = id => (places[id]?.row ?? 99) * 100 + (places[id]?.column ?? 0);
        return editing ? ids.sort((a, b) => at(a) - at(b)) : ids;
    }
    function frameOf(id: string): WidgetFrame {
        for (let i = 0; i < frames.count; i++) if ((frames.itemAt(i) as WidgetFrame)?.modelData === id) return frames.itemAt(i);
        return null;
    }
    onEditingChanged: if (editing) editor.setSource(Qt.resolvedUrl("WidgetEditor.qml"), { desktop: root })
    Loader {
        id: editor
        anchors.fill: parent
        z: 3
        Connections {
            target: editor.item
            function onGone(): void { if (!root.editing) editor.source = ""; }
        }
    }
    Keys.onPressed: event => handleKey(event)
    function handleKey(event: var): void {
        if (!editing) return;
        event.accepted = true;
        if (event.matches(StandardKey.Undo)) DesktopWidgets.undo();
        else if (event.key !== Qt.Key_Escape) event.accepted = false;
        else if (held) {
            const frame = held; // Not held any more after the first of them
            frame.endDrag(false);
            frame.endStretch(false);
        } else if (editor.item?.carried) editor.item.drop(false);
        else DesktopEdit.finish(true);
    }

    MouseArea { // Below the widgets. They take only the left button, so the right one comes here from everywhere
        z: -1
        anchors.fill: parent
        acceptedButtons: root.editing ? Qt.LeftButton | Qt.RightButton : Qt.RightButton
        onPressed: event => {
            if (event.button === Qt.LeftButton) {
                root.forceActiveFocus();
                return event.accepted = false; // The old clock may be below, see DesktopWidgets.adoptOldClock
            }
            if (GlobalStates.screenLocked) return event.accepted = false;
            const frame = Array.from({ length: frames.count }, (_, i) => frames.itemAt(i)).find(f => f?.visible && !f.leaving && f.contains(mapToItem(f, event.x, event.y)));
            const spot = root.editing ? null : frame?.content?.menuSpotAt(mapToItem(frame.content, event.x, event.y)) as WidgetMenuSpot ?? null;
            if (spot) return choice.open(spot); // A button with something to choose from
            menu.label = frame ? DesktopWidgets.types[frame.type].name : Translation.tr("Desktop");
            menu.items = frame ? menuOf(frame.modelData, frame.type, DesktopWidgets.sizeOf(frame.entry)) : [
                { text: Translation.tr("Add a widget…"), icon: "add", action: () => DesktopEdit.start(root.screen.name, "") },
                { text: Translation.tr("Change the wallpaper…"), icon: "wallpaper", action: () => GlobalStates.wallpaperSelectorOpen = true },
                { text: Translation.tr("Desktop settings…"), icon: "settings", action: () => Quickshell.execDetached([`${Directories.scriptPath}/settings.sh`, "widgets"]) }
            ];
            menu.openAt(this, event.x, event.y);
        }
        function menuOf(id: string, type: string, size: string): var {
            const sizes = DesktopWidgets.types[type].sizes.map(s => ({
                text: DesktopWidgets.sizeNames[s], checked: s === size, enabled: s === size || DesktopWidgets.fits(id, s),
                subtitle: s === size || DesktopWidgets.fits(id, s) ? "" : Translation.tr("No room"), action: () => DesktopWidgets.resize(id, s)
            }));
            return [
                { section: Translation.tr("Size"), items: sizes }, "-",
                { text: Translation.tr("Change the widget…"), icon: "tune", action: () => DesktopEdit.start(root.screen.name, id) },
                { text: Translation.tr("Remove"), icon: "remove_circle", role: "destructive", action: () => DesktopWidgets.remove(id) }
            ];
        }
    }
    WidgetMenu { id: choice }
    Bar.MenuWindow { id: menu; onClosed: DesktopEdit.takeKeys() }
}
