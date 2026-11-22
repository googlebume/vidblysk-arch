pragma Singleton
pragma ComponentBehavior: Bound
import Quickshell
import qs.services

Singleton {
    id: root
    
    signal requestCenter(string identifier)

    readonly property list<var> availableWidgets: [
        { identifier: "crosshair", materialSymbol: "point_scan", title: Translation.tr("Crosshair") },
        { identifier: "fpsLimiter", materialSymbol: "animation", title: Translation.tr("FPS limit") },
        { identifier: "floatingImage", materialSymbol: "imagesmode", title: Translation.tr("Image on top") },
        { identifier: "recorder", materialSymbol: "screen_record", title: Translation.tr("Screen recording") },
        { identifier: "resources", materialSymbol: "browse_activity", title: Translation.tr("System load") },
        { identifier: "notes", materialSymbol: "note_stack", title: Translation.tr("Notes") },
        { identifier: "volumeMixer", materialSymbol: "volume_up", title: Translation.tr("Volume mixer") },
    ]
    
    readonly property bool hasPinnedWidgets: root.pinnedWidgetIdentifiers.length > 0

    property list<string> pinnedWidgetIdentifiers: []
    property list<var> clickableWidgets: []

    function pin(identifier: string, pin = true) {
        if (pin) {
            if (!root.pinnedWidgetIdentifiers.includes(identifier)) {
                root.pinnedWidgetIdentifiers.push(identifier)
            }
        } else if (root.pinnedWidgetIdentifiers.includes(identifier)) {
            root.pinnedWidgetIdentifiers = root.pinnedWidgetIdentifiers.filter(id => id !== identifier)
        }
    }

    function registerClickableWidget(widget: var, clickable = true) {
        if (clickable) {
            if (!root.clickableWidgets.includes(widget)) {
                root.clickableWidgets.push(widget)
            }
        } else if (root.clickableWidgets.includes(widget)) {
            root.clickableWidgets = root.clickableWidgets.filter(w => w !== widget)
        }
    }
}
