pragma ComponentBehavior: Bound
import qs.kit
import qs.services
import qs.modules.common
import QtQuick
import QtQuick.Controls

FocusScope {
    id: root
    required property var scopeRoot
    property int sidebarPadding: 10
    property real outerRadius: Appearance.rounding.screenRounding - Appearance.sizes.hyprlandGapsOut + 1
    anchors.fill: parent
    focus: true
    property bool aiChatEnabled: Config.options.policies.ai !== 0
    property bool translatorEnabled: Config.options.sidebar.translator.enable
    property bool animeEnabled: Config.options.policies.weeb !== 0
    property bool animeCloset: Config.options.policies.weeb === 2
    readonly property var pageList: [ // The closet one has a page, but no tab
        ...(aiChatEnabled ? [{ icon: "neurology", name: Translation.tr("Assistant"), page: aiChat }] : []),
        ...(translatorEnabled ? [{ icon: "translate", name: Translation.tr("Translator"), page: translator }] : []),
        ...(!aiChatEnabled && !translatorEnabled && (animeCloset || !animeEnabled) ? [{ name: "", page: placeholder }] : []),
        ...(animeEnabled ? [{ icon: "bookmark_heart", name: animeCloset ? "" : Translation.tr("Anime"), page: anime }] : []),
    ]
    property var tabButtonList: pageList.filter(page => page.name !== "")
    property int tabCount: swipeView.count

    function focusActiveItem(): void { swipeView.currentItem?.item?.forceActiveFocus(); }
    function step(by: int): void { swipeView.currentIndex = Math.max(0, Math.min(tabCount - 1, swipeView.currentIndex + by)); }

    Keys.onPressed: event => {
        const by = event.key === Qt.Key_PageDown ? 1 : event.key === Qt.Key_PageUp ? -1 : 0;
        if (!by || event.modifiers !== Qt.ControlModifier) return;
        step(by);
        event.accepted = true;
    }

    STabBar {
        id: tabBar
        visible: root.tabButtonList.length > 0
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.sidebarPadding
        maximumWidth: parent.width - root.sidebarPadding * 2
        label: Translation.tr("Tabs")
        tabs: root.tabButtonList.map((tab, i) => ({ title: tab.name, icon: tab.icon, value: i }))
        selection: swipeView.currentIndex
        onPicked: value => {
            swipeView.currentIndex = value;
            if (!focusVisible) Qt.callLater(root.focusActiveItem); // With the keyboard the focus stays on the tabs
        }
        WheelHandler {
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: event => root.step(-Math.sign(event.angleDelta.y))
        }
    }
    SwipeView {
        id: swipeView
        anchors { fill: parent; margins: root.sidebarPadding; topMargin: tabBar.visible ? tabBar.height + root.sidebarPadding * 2 : root.sidebarPadding }
        spacing: 10
        clip: true
        focus: true
        activeFocusOnTab: false
        onCurrentIndexChanged: if (activeFocus) Qt.callLater(root.focusActiveItem)
        Repeater {
            model: root.pageList
            Loader { // Built when it comes into view for the first time
                id: page
                required property var modelData
                property bool wanted: false
                readonly property bool near: SwipeView.isCurrentItem || swipeView.contentItem.moving
                onNearChanged: if (near) wanted = true
                Component.onCompleted: if (near) wanted = true
                active: wanted
                focus: SwipeView.isCurrentItem
                enabled: SwipeView.isCurrentItem // Tab does not go to the hidden page
                sourceComponent: modelData.page
            }
        }
    }

    readonly property real cardRadius: Math.max(Theme.radius.small, Theme.concentric(outerRadius, sidebarPadding))
    Component { id: aiChat; AiChat { cardRadius: root.cardRadius } }
    Component { id: translator; Translator { cardRadius: root.cardRadius } }
    Component { id: anime; Anime { cardRadius: root.cardRadius } }
    Component {
        id: placeholder
        Item { SText { anchors.centerIn: parent; level: "secondary"; text: root.animeCloset ? Translation.tr("The sidebar is empty") : Translation.tr("Turn on its tabs in the settings") } }
    }
}
