pragma ComponentBehavior: Bound
import qs
import qs.services
import qs.kit
import qs.modules.common
import qs.modules.common.functions
import QtQuick
import Quickshell

/** Buttons of the right sidebar and a few more. They get as big as the widget lets them. A sample only draws them: some of the models start processes. */
WidgetContent {
    id: root
    readonly property var chosen: kept.laid
    WidgetRows { id: kept; wanted: root.options.items ?? []; shown: root.shown; cells: () => `${root.grid.columns} ${root.grid.rows} ${root.tiles}` }
    readonly property string shape: options.shape ?? "circles"
    readonly property bool switches: shape === "switches" && width >= 104 * Theme.textScale // In a very narrow widget there is only room for buttons
    readonly property bool tiles: shape === "tiles" && width >= 104 * Theme.textScale || switches // In rows
    fluid: true
    readonly property bool named: tiles || (options.names ?? false)
    // Without names the same 8 px to every neighbour: so near a pressed one flows into all of them, see `reach` of SLiquidBridge. With names into none
    readonly property real gap: tiles || !named ? 8 : Math.round(10 * Theme.textScale)
    readonly property real nameHeight: named && !tiles ? Math.round(smallText * 1.4) : 0
    readonly property var grid: { // { columns, rows, side }: with the biggest buttons
        const count = Math.max(1, chosen.length);
        if (tiles) {
            const most = Math.max(1, Math.floor((height + gap) / (Math.round((switches ? 30 : 38) * Theme.textScale) + gap)));
            const columns = (width - gap) / 2 < 110 * Theme.textScale || (switches && count <= most) ? 1 : 2;
            return { columns, rows: Math.min(most, Math.ceil(count / columns)), side: 0 };
        }
        const least = Math.round(28 * Theme.textScale), fit = (all, one) => Math.max(1, Math.floor((all + gap) / (one + gap))); // Smaller ones are hard to hit: the rest is left out
        const across = fit(width, least), down = fit(height, least + nameHeight);
        let best = { columns: 1, rows: 1, side: 0 };
        for (let columns = 1; columns <= Math.min(count, across); columns++) {
            const rows = Math.min(down, Math.ceil(count / columns));
            if (columns * rows < Math.min(count, across * down)) continue;
            const side = Math.min((width - gap * (columns - 1)) / columns, (height - gap * (rows - 1)) / rows - nameHeight);
            if (side > best.side + 0.5) best = { columns, rows, side };
        }
        best.side = Math.floor(Math.min(best.side, 76 * Theme.textScale));
        return best;
    }
    readonly property var shown: chosen.slice(0, grid.columns * grid.rows)
    readonly property real cellWidth: named ? (width - gap * (grid.columns - 1)) / grid.columns : grid.side
    readonly property real cellHeight: tiles ? Math.min(Math.round((switches ? 44 : 52) * Theme.textScale), (height - gap * (grid.rows - 1)) / grid.rows) : grid.side + nameHeight
    readonly property real above: (height - cellHeight * grid.rows - gap * (grid.rows - 1)) / 2

    summary: DesktopWidgets.namesOf("actions", "items", shown)

    readonly property var tones: ({ network: Theme.blue, bluetooth: Theme.blue, audio: Theme.pink, mic: Theme.orange, notifications: Theme.purple, nightLight: Theme.orange,
        darkMode: Theme.indigo, idleInhibitor: Theme.brown, powerProfile: Theme.yellow, gameMode: Theme.green, easyEffects: Theme.teal, musicRecognition: Theme.pink })
    function toneOf(kind: string): color { return options.color === "mono" ? Theme.label : options.color === "own" ? tones[kind] ?? Theme.accent : Theme.accent; }

    // Those that are not switches
    readonly property var commands: ({
        lock: () => Session.lock(),
        session: () => GlobalStates.sessionOpen = true,
        settings: () => Quickshell.execDetached([`${Directories.scriptPath}/settings.sh`]),
        wallpaper: () => GlobalStates.wallpaperSelectorOpen = true,
        search: () => GlobalStates.overviewOpen = true
    })

    // Those with modes or devices to choose from, see WidgetMenuContent. The rest keep the menu of the widget under a right click
    readonly property var choosing: ["network", "bluetooth", "audio", "mic", "nightLight", "darkMode", "idleInhibitor", "powerProfile", "musicRecognition", "screenSnip", "session"]

    SText {
        visible: kept.model.count === 0
        anchors.centerIn: parent
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        text: Translation.tr("Nothing is chosen to show")
        color: root.secondary
    }
    Repeater {
        model: kept.model
        SControl {
            id: act
            required property string kind
            required property int place
            required property bool gone
            readonly property int line: Math.floor(place / root.grid.columns)
            readonly property int inLine: line === root.grid.rows - 1 ? root.shown.length - line * root.grid.columns : root.grid.columns
            readonly property var command: root.commands[kind] ?? null
            property QtObject toggle: null // A QuickToggleModel, apart: some of them start processes
            readonly property string icon: toggle?.icon ?? DesktopWidgets.types.actions.options[0].choices.find(c => c.value === kind)?.icon ?? ""
            readonly property string name: DesktopWidgets.namesOf("actions", "items", [kind])
            readonly property bool lit: root.sample ? switches && place % 2 === 0 : enabled && (toggle?.toggled ?? false)
            readonly property bool switches: command === null && !["screenSnip", "colorPicker"].includes(kind)
            readonly property string status: !switches ? "" : !enabled && !root.sample ? Translation.tr("Not available") : toggle?.statusText || (lit ? Translation.tr("On") : Translation.tr("Off"))
            readonly property color tone: root.toneOf(kind)
            readonly property color base: lit ? tone : Theme.fill
            readonly property color ink: lit ? Theme.onColor(tone) : Theme.label
            WidgetSpot {
                id: spot
                rows: kept
                kind: act.kind
                gone: act.gone
                readonly property real side: root.tiles ? root.cellWidth : root.grid.side
                target: Qt.rect(root.tiles ? act.place % root.grid.columns * (root.cellWidth + root.gap) // The last line of buttons stands in the middle
                    : (root.width - act.inLine * root.cellWidth - (act.inLine - 1) * root.gap) / 2 + act.place % root.grid.columns * (root.cellWidth + root.gap) + (root.cellWidth - side) / 2,
                    root.above + act.line * (root.cellHeight + root.gap), side, root.tiles ? root.cellHeight : root.grid.side)
            }
            x: spot.x
            y: spot.y
            width: spot.width
            height: spot.height
            scale: spot.grown
            opacity: Math.max(0, Math.min(1, spot.presence)) * (root.sample || enabled ? 1 : Theme.disabledOpacity)
            readonly property bool toggles: root.switches && switches && kind !== "powerProfile" // The three power modes are not on and off
            function go(): void { command ? command() : toggle.mainAction(); }
            enabled: root.sample || command !== null || (toggle?.available ?? false)
            role: switches ? Accessible.CheckBox : Accessible.Button
            label: name
            Accessible.description: status
            Accessible.checkable: switches
            Accessible.checked: lit
            focusable: !toggles // The switch takes it
            cursorShape: toggles ? Qt.ArrowCursor : Qt.PointingHandCursor
            onClicked: if (!quick.held) toggles ? change.click() : go()
            WidgetMenuSpot { id: quick; anchors.fill: parent; widget: root; kind: root.choosing.includes(act.kind) ? act.kind : ""; control: act }

            Component.onCompleted: {
                if (command || root.sample) return;
                const file = ({ powerProfile: "PowerProfiles", notifications: "Notification" })[kind] ?? kind[0].toUpperCase() + kind.slice(1);
                const made = Qt.createComponent(Qt.resolvedUrl(`../../../../common/models/quickToggles/${file}Toggle.qml`));
                if (made.status === Component.Ready) toggle = made.createObject(act);
                else console.warn(made.errorString());
            }

            plate: Rectangle {
                parent: act
                anchors.fill: parent
                radius: root.shape === "squares" ? Math.min(width * 0.28, Theme.concentric(root.outerRadius, root.margin) + 8) : Math.min(width, height) / 2
                visible: !act.toggles
                readonly property color base: root.switches ? Theme.fill2 : root.tiles ? Theme.fill : act.base
                color: act.down ? Theme.mix(base, Theme.label, 0.2) : act.hovered ? Theme.mix(base, Theme.label, 0.08) : base
                Behavior on color { enabled: !act.down; SFade {} }
                border { width: Theme.increaseContrast ? 1 : 0; color: Theme.controlBorder }
                SGlassRim { strength: Theme.dark ? 0.3 : 0.5 }
                SFocusRing { shown: act.focusVisible }
            }
            Rectangle { // On a tile only the circle is lit
                id: badge
                visible: root.tiles && !root.switches
                x: root.switches ? 0 : 5
                width: root.switches ? Math.round(24 * Theme.textScale) : parent.height - 10
                height: width
                anchors.verticalCenter: parent.verticalCenter
                radius: width / 2
                color: act.base
                Behavior on color { SFade {} }
            }
            WidgetVivid { // White on its color stays white
                readonly property Item lamp: root.tiles ? badge : act
                widget: root
                wanted: act.lit && !root.switches
                x: root.tiles ? badge.x : 0
                y: root.tiles ? badge.y : 0
                width: lamp.width
                height: lamp.height
                radius: root.tiles ? badge.radius : act.plate.radius
            }
            SIcon {
                x: root.tiles ? badge.x + (badge.width - width) / 2 : (parent.width - width) / 2
                anchors.verticalCenter: parent.verticalCenter
                name: act.icon
                size: Math.round((root.tiles || root.grid.side < 52 ? 20 : 28) * Math.max(1, Theme.textScale)) // Two sizes and not any: each is another copy of the big font in memory
                filled: true
                renderType: Text.NativeRendering
                color: root.switches ? Theme.label : act.ink
            }
            Loader {
                id: change
                active: act.toggles
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                function click(): void { item?.clicked(); }
                sourceComponent: SToggle {
                    id: knob
                    toggleStyle: "switch"
                    label: act.name
                    isOn: act.lit
                    tint: root.toneOf(act.kind)
                    design: root.options.glass ? "glass" : "plain"
                    backdrop: root.backdrop
                    controlSize: root.cellWidth < 200 * Theme.textScale ? "mini" : root.options.glass ? "small" : "regular"
                    opacity: 1 // The whole row is dim already
                    onToggled: {
                        act.go();
                        proof.restart();
                    }
                    WidgetVivid { widget: root; anchors.fill: parent; anchors.margins: -2 }
                    Rectangle { visible: !root.plated && !root.options.glass; z: -1; anchors.centerIn: parent; width: parent.width; height: parent.height; radius: height / 2; color: Theme.raisedBg } // The track is see-through and would be lost on a bright picture
                    Timer { id: proof; interval: 1500; onTriggered: Theme.write(knob, "isOn", act.lit) } // It may have failed, or still be on its way: then the real state comes later by itself
                }
            }
            Loader {
                readonly property real begin: badge.x + badge.width + (root.switches ? 6 : 8)
                readonly property real room: root.tiles ? act.width - begin - (change.item ? change.width + 6 : 12) : root.cellWidth + root.gap / 2
                active: root.named && (!root.tiles || room >= 36 * Theme.textScale)
                x: root.tiles ? begin : (act.width - room) / 2
                y: root.tiles ? (parent.height - height) / 2 : parent.height + 1
                width: room
                sourceComponent: Column {
                    SText {
                        width: parent.width
                        text: act.name
                        font.pixelSize: root.tiles ? Theme.textSize("body") : root.smallText
                        emphasized: root.tiles
                        fontSizeMode: Text.HorizontalFit
                        minimumPixelSize: root.tiles ? root.smallText : 10
                        elide: Text.ElideRight
                        horizontalAlignment: root.tiles ? Text.AlignLeft : Text.AlignHCenter
                    }
                    SText { visible: root.tiles && !root.switches && act.status !== "" && act.height > 34 * Theme.textScale; width: parent.width; text: act.status; font.pixelSize: root.smallText; color: root.secondary; elide: Text.ElideRight }
                }
            }
        }
    }
}
