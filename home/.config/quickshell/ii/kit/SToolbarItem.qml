import QtQuick

/** ToolbarItem. Not visible itself: SToolbar draws it as a button, a menu, a search field or `custom`. */
QtObject {
    property string itemId: text || icon // ToolbarItem(id:), for customization
    property string icon
    property string text // The label. Shown under the icon, in the overflow menu, or instead of a missing icon
    property string help: text
    property string placement: "automatic" // automatic, navigation, principal, primaryAction, secondaryAction, confirmationAction, cancellationAction, destructiveAction, status, search
    property string group: "" // Items next to each other with the same group share one glass. ToolbarItemGroup
    property bool sharedBackground: true // .sharedBackgroundVisibility(.hidden): false
    property bool prominent: placement === "confirmationAction"
    property string intent: placement === "destructiveAction" ? "destructive" : menu ? "" : Theme.intentOf(icon, "") // Color of the press: destructive, change, create, info
    property bool toggled: false
    property bool enabled: true
    property bool hidden: false // .toolbarItemHidden
    property string badge: ""
    property color tint: Theme.accent
    property var menu: null // Items of SMenu: the button opens it
    property Component custom: null
    property string visibilityPriority: "automatic" // low, automatic, high: who goes to the overflow menu last
    property string customizationBehavior: "default" // default, reorderable (cannot be removed), disabled
    property bool shownByDefault: true // .defaultCustomization(.hidden): false
    property string spacer: "" // "", fixed, flexible
    property string searchText: ""
    property string searchPrompt: Theme.tr("Шукати")
    property bool searchMinimized: false // .searchToolbarBehavior(.minimize)
    signal triggered
}
