pragma Singleton
pragma ComponentBehavior: Bound
import qs.modules.common
import QtQuick
import Quickshell
import "../modules/common/functions/desktopGrid.js" as Grid

/** The widgets of the desktop. The list, the places and the changes: WidgetBoard.qml. The kinds: WidgetKinds.qml. */
WidgetBoard {
    id: root
    target: "desktopWidgets"
    saved: Config.options.background.desktop
    insetsOf: screen => {
        const bar = Config.options.bar, dock = Config.options.dock, sizes = Appearance.sizes;
        const insets = { left: 0, top: 0, right: 0, bottom: 0 };
        // From the options and not from Hyprland: it answers late, and the widgets would jump at each start and each time the bar hides
        if (bar.screenList.length === 0 || bar.screenList.includes(screen.name)) {
            if (bar.vertical) insets[bar.bottom ? "right" : "left"] = sizes.verticalBarWidth;
            else insets[bar.bottom ? "bottom" : "top"] = sizes.barHeight;
        }
        if (dock.enable && dock.pinnedOnStartup) insets.bottom += dock.height + 6 + sizes.hyprlandGapsOut; // As in Dock.qml
        return insets;
    }

    readonly property bool shipped: Config.ready && Quickshell.screens.length > 0 && Array.from(saved.items).some(entry => entry?.screen === "")
    onShippedChanged: if (shipped) Qt.callLater(adoptShipped)
    /** Widgets that come with the installation name no screen, as it is not known there: they go to the first one.
     *  `right` keeps the distance to the right edge, as another screen has another number of columns */
    function adoptShipped(): void {
        const screen = Quickshell.screens[0], items = Array.from(saved.items);
        if (!screen || !items.some(entry => entry?.screen === "")) return;
        const columns = gridOf(screen).columns;
        write(items.map(entry => {
            if (entry?.screen !== "") return entry;
            const next = Object.assign(JSON.parse(JSON.stringify(entry)), { screen: screen.name });
            if (Number.isFinite(next.right)) next.column = Math.max(0, columns - next.right);
            delete next.right;
            return next;
        }));
    }

    /** The weather used to be a widget of its own with a free place. Its switch is on only until this has run */
    function adoptOldWeather(): void {
        const old = Config.options.background.widgets.weather, screen = Quickshell.screens[0];
        if (!old.enable || !screen) return;
        const grid = gridOf(screen);
        const place = Grid.nearest(grid, "small", Grid.placeAt(grid, old.x, old.y), takenOn(screen, ""));
        if (add("weather", "small", screen, place, null) !== "") old.enable = false; // Without room it waits for the next start
    }

    /** So did the clock. Now that one is only on the lock screen. `area`: where it is on the desktop */
    function adoptOldClock(area: rect): void {
        const old = Config.options.background.widgets.clock, cookie = old.style === "cookie";
        if (!old.enable || old.showOnlyWhenLocked || area.width < 1) return;
        let did = false;
        for (const screen of Quickshell.screens) {
            const grid = gridOf(screen);
            for (const size of cookie ? ["large", "small"] : ["medium", "small"]) {
                const box = Grid.box(grid, size, { column: 0, row: 0 });
                const at = Grid.nearest(grid, size, Grid.placeAt(grid, area.x + (area.width - box.width) / 2, area.y + (area.height - box.height) / 2), takenOn(screen, ""));
                if (!at || add("clock", size, screen, at, { face: cookie ? "cookie" : "plain" }) === "") continue;
                did = true;
                break;
            }
        }
        if (!did) return; // Without room it waits for the next start
        old.showOnlyWhenLocked = true;
        steps = [];
    }
}
