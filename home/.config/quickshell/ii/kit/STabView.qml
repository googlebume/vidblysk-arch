import QtQuick

/**
 * TabView(selection:) with STab children. tabViewStyle: automatic, tabBarOnly: a capsule over the content; grouped: a box, the capsule sits on its edge;
 * sidebarAdaptable: a sidebar with sections that can become the capsule; page: pages side by side with dots, follows the finger.
 */
FocusScope {
    id: root
    SKeep { id: kept; of: root; name: "selection"; root.selection: kept.next }
    default property alias tabs: holder.data
    property var selection
    property string tabViewStyle: "automatic"
    property string indexDisplayMode: "automatic" // Dots of page: automatic (more than one page), always, never
    property string indexBackground: "automatic"
    property string adaptablePlacement: "sidebar" // sidebar, tabBar: .defaultAdaptableTabBarPlacement
    property bool searchable: false
    property Component sidebarHeader: null
    property Component sidebarFooter: null
    property Component sidebarBottomBar: null
    property Component bottomAccessory: null // .tabViewBottomAccessory
    property real topInset: 0
    property real compactBelow: 440
    property color background: Theme.contentBg // Under tabs that do not fill their place: glass needs something to show
    property var tabOrder: [] // TabViewCustomization: values in the order of the person
    property var hiddenTabs: []
    signal picked(var value)
    readonly property var list: {
        const all = Array.from(holder.children).filter(c => c instanceof STab && !c.hidden && !hiddenTabs.includes(c.value));
        const place = t => { const i = tabOrder.indexOf(t.value); return i < 0 ? 1000 : i; };
        return all.map((t, i) => ({ t, i })).sort((a, b) => (a.t.tabRole === "search") - (b.t.tabRole === "search") || place(a.t) - place(b.t) || a.i - b.i).map(e => e.t);
    }
    readonly property int current: list.findIndex(t => t.value === selection)
    readonly property bool paged: tabViewStyle === "page"
    readonly property bool sided: tabViewStyle === "sidebarAdaptable" && adaptablePlacement === "sidebar" && width >= compactBelow
    readonly property bool barred: !paged && !sided
    readonly property bool grouped: tabViewStyle === "grouped"
    readonly property var data_: list.map(t => ({ title: t.title, icon: t.icon, badge: t.badge, value: t.value, enabled: t.enabled }))
    readonly property real barSpace: barred ? topInset + bar.height + (grouped ? 0 : 20) : topInset // Free room the content keeps under the bar
    function select(value: var): void { if (value === selection) return; const inside = list[current]?.activeFocus; kept.take(value, () => { if (inside) list[current]?.forceActiveFocus(); picked(value); }); }
    function step(by: int): void { // Control+Tab goes round
        const n = list.length;
        for (let i = 1; i <= n; i++) { const t = list[(current + by * i + n * i) % n]; if (t.enabled) return select(t.value); }
    }
    Accessible.role: Accessible.Pane
    Component.onCompleted: { if (selection === undefined && list.length) selection = list[0].value; slide.jump(Math.max(0, current)); }
    onCurrentChanged: { if (paged && current >= 0 && !swipe.active) slide.go(current); if (!paged) { slide.jump(Math.max(0, current)); if (ready.done && current >= 0) { change.restart(); if (!Theme.reduceMotion && was !== current) { nudge.track(current > was ? 22 : -22); nudge.animateTo(0, 0); } } was = Math.max(0, current); } }
    Timer { id: ready; property bool done: false; interval: 80; running: true; onTriggered: done = true }
    Keys.onPressed: e => {
        if (e.key === Qt.Key_Tab && e.modifiers & Qt.ControlModifier) step(1);
        else if (e.key === Qt.Key_Backtab && e.modifiers & Qt.ControlModifier) step(-1);
        else if (paged && e.key === Qt.Key_Right) select(list[Math.min(list.length - 1, current + 1)].value);
        else if (paged && e.key === Qt.Key_Left) select(list[Math.max(0, current - 1)].value);
        else return;
        e.accepted = true;
    }
    // A pane comes a little from the side where its tab stands, and only the new one is seen
    NumberAnimation { id: change; target: holder; property: "opacity"; from: 0.35; to: 1; duration: Theme.duration(140) }
    SSpringValue { id: nudge; response: 0.34; dampingFraction: 0.8 }
    property int was: 0
    SNavSpring { id: slide; response: 0.4; onSettled: root.settle() }
    function settle(): void {}

    Rectangle { // The box of .grouped, the bar sits on its upper edge
        visible: root.grouped
        y: root.topInset + bar.height / 2
        width: parent.width; height: parent.height - y
        radius: Theme.radius.card
        color: Theme.fill2
        border.width: 1; border.color: Theme.separator
    }
    Item {
        id: holder
        x: root.sided ? side.width + 16 : 0
        y: root.grouped ? bar.y + bar.height : 0
        width: parent.width - x; height: parent.height - y - (accessory.item ? accessory.height + 12 : 0)
        clip: root.paged
        Rectangle { anchors.fill: parent; z: -2; visible: !root.grouped; color: root.background }
        MouseArea { anchors.fill: parent; z: -1; acceptedButtons: Qt.NoButton; enabled: root.paged; onWheel: e => swipe.take(e) }
    }
    Repeater { // Places the tabs: the content of a tab stays alive when it is not seen
        model: root.list
        Item {
            id: placer
            required property var modelData
            required property int index
            readonly property real position: index - slide.value
            Binding { target: placer.modelData; property: "width"; value: holder.width }
            Binding { target: placer.modelData; property: "height"; value: holder.height }
            Binding { target: placer.modelData; property: "x"; value: root.paged ? placer.position * holder.width : nudge.value }
            Binding { target: placer.modelData; property: "visible"; value: root.paged ? Math.abs(placer.position) < 0.999 : placer.index === root.current }
            Binding { target: placer.modelData; property: "opacity"; value: root.paged ? slide.fade : 1 }
        }
    }
    SNavSwipe {
        id: swipe
        parent: holder
        property real from
        property int start
        anywhere: true; both: true
        enabled: root.paged && root.list.length > 1
        onBegan: { from = slide.value; start = root.current; slide.hold(); }
        onMoved: dx => {
            const to = from - dx / Math.max(1, holder.width), low = 0, high = root.list.length - 1;
            slide.jump(to < low ? (to - low) * 0.3 : to > high ? high + (to - high) * 0.3 : to);
        }
        onEnded: (dx, velocity) => {
            const speed = -velocity / Math.max(1, holder.width), to = Math.max(0, start - 1, Math.min(start + 1, root.list.length - 1, Math.round(slide.value + speed * 0.2)));
            slide.velocity = speed;
            if (root.list[to].enabled && to !== start) root.select(root.list[to].value); else slide.go(start, speed);
        }
    }
    Rectangle { visible: root.grouped; anchors.fill: bar; radius: height / 2; color: Theme.groupedBg } // The edge of the box must not show through
    STabBar {
        id: bar
        visible: root.barred
        anchors.horizontalCenter: root.horizontalCenter
        y: root.topInset + (root.grouped ? 0 : 10)
        maximumWidth: root.width - (root.tabViewStyle === "sidebarAdaptable" ? 96 : 24)
        tabs: root.data_; selection: root.selection
        iconsVisible: !root.grouped
        backdrop: root.grouped ? null : holder
        onPicked: value => root.select(value)
    }
    SButton { // sidebarAdaptable: from the bar to the sidebar and back
        visible: root.tabViewStyle === "sidebarAdaptable" && root.width >= root.compactBelow
        x: root.sided ? side.x + side.width - width - 8 : 10; y: root.topInset + 9
        z: 3
        icon: "dock_to_right"; label: root.sided ? Theme.tr("Показати вкладки зверху") : Theme.tr("Показати бокову панель")
        buttonStyle: root.sided ? "borderless" : "glass"; borderShape: "circle"; backdrop: root.sided ? null : holder
        width: 32; height: 32
        onTriggered: root.adaptablePlacement = root.sided ? "tabBar" : "sidebar"
        Behavior on x { enabled: ready.done && !Theme.reduceMotion; SSpring { response: 0.38 } }
    }
    Item {
        id: side
        property real shown: root.sided ? 1 : 0
        x: 8 - (width + 16) * (1 - shown); y: 8 + root.topInset
        width: 190; height: parent.height - y - 8
        visible: shown > 0.001
        Behavior on shown { enabled: ready.done; SSpring { response: 0.38; dampingFraction: 0.92; epsilon: 0.001 } }
        SGlass { anchors.fill: parent; radius: Theme.radius.window - 2; shadow: false }
        SSidebar {
            anchors.fill: parent
            topInset: 40
            searchable: root.searchable
            header: root.sidebarHeader; footer: root.sidebarFooter; bottomBar: root.sidebarBottomBar
            selection: root.selection
            sections: {
                const out = [];
                for (const t of root.data_.map((d, i) => Object.assign({ text: d.title, section: root.list[i].section }, d))) {
                    let s = out.find(o => o.title === t.section);
                    if (!s) out.push(s = { title: t.section, items: [] });
                    s.items.push(t);
                }
                return out;
            }
            onChosen: value => root.select(value)
        }
    }
    SPageControl {
        anchors { horizontalCenter: holder.horizontalCenter; bottom: holder.bottom; bottomMargin: 10 }
        visible: root.paged && root.indexDisplayMode !== "never" && (root.indexDisplayMode === "always" || root.list.length > 1)
        count: root.list.length; currentPage: Math.max(0, root.current); progress: slide.value
        backgroundStyle: root.indexBackground
        backdrop: holder
        onPicked: page => root.select(root.list[page].value)
    }
    Loader { id: accessory; anchors { bottom: parent.bottom; bottomMargin: 10; horizontalCenter: holder.horizontalCenter } width: Math.min(holder.width - 24, 420); sourceComponent: root.bottomAccessory }
}
