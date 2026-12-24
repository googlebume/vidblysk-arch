import qs.kit
import QtQuick

/**
 * Base of what is inside a desktop widget. WidgetFrame.qml makes it, sets the first group and reads the second. See docs/WIDGETS.md.
 * The root fills the widget without its margins. Text not smaller than `smallText`, less important text in `secondary`.
 */
Item {
    // Given
    property string itemId
    property string size: "small" // small, medium, large. While it is stretched the nearest one, of a free size the largest that goes into it
    property var options: ({}) // All that DesktopWidgets.optionsOf(type) names, checked. To change one: DesktopWidgets.setOptions(itemId, { … })
    property real outerRadius: 0 // Of the widget, for Theme.concentric(outerRadius, margin)
    property real margin: 0
    property Item backdrop: null // For parts of liquid glass: the background of the widget, without one the wallpaper. null: nothing to bend
    property bool plated: true // false: the user wants no backgrounds. Then a decoration behind the content goes, too
    property bool sample: false // On the panel of the gallery
    property bool readOnly: false // It is only looked at and takes no clicks: leave out what is there only to be pressed

    // Told
    property bool loading: false // No data yet: gray bars instead of what is inside, so give it texts of the usual length
    property bool clickable: false // Then the widget is a button, and `clicked` comes
    property bool edgeToEdge: false // It goes over the margins and cuts itself to `outerRadius`
    property bool fluid: false // It lays itself out at any width and height, without scaling. A must for a kind with `free`
    property bool bare: false // Without the background, right on the wallpaper
    property Item picture: null // A photo or a cover inside: without a background light and dark may change places, and it must stay
    property string summary // For a screen reader, after the name of the kind
    property point clickedAt // Where, in own coordinates, for a widget with several parts
    signal clicked
    property var presses: [] // Buttons that work even when `readOnly`: [{ item, action }], see WidgetBoard.press
    property list<Item> menuSpots: [] // The WidgetMenuSpot inside, they put themselves here
    signal menuAsked(Item spot) // Its button was pressed for long
    /** The one at a point of this item, or null */
    function menuSpotAt(at: point): Item { return Array.from(menuSpots).find(spot => spot?.visible && spot.contains(mapToItem(spot, at))) ?? null; }
    property list<Item> vivid: [] // The WidgetVivid inside, they put themselves here

    readonly property real smallText: Math.max(11, Theme.textSize("subheadline"))
    readonly property color secondary: Theme.increaseContrast ? Theme.label2 : Qt.alpha(Theme.label, Theme.dark ? 0.88 : 0.8) // 4.5 : 1 over any wallpaper, label2 is too weak
}
