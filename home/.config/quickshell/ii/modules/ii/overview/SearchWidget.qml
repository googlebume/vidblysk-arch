pragma ComponentBehavior: Bound
import qs
import qs.kit
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import QtQuick
import Quickshell
import Qt.labs.synchronizer

/** Search field with its results under it. The focus stays in the field, Up and Down move the highlight, Enter runs it. */
Item {
    id: root
    readonly property int typingDebounceInterval: 200
    readonly property int typingResultLimit: 15 // Should be enough to cover the whole view

    property string searchingText: LauncherSearch.query
    property bool arrived: false // The field is in its place. Letters typed earlier are seen in it, their results open then: a drop on its way must not change its size
    readonly property bool showResults: searchingText != "" && (arrived || !flow.on)
    property bool springs: false // Turned on before `arrived`, so the first results open softly too
    function checkArrived(): void { springs = flow.on && (arrived || flow.contentOpacity === 1); if (flow.contentOpacity === 1) arrived = true; }
    Connections {
        target: GlobalStates
        function onOverviewOpenChanged(): void { if (!GlobalStates.overviewOpen) return; root.arrived = false; root.checkArrived(); }
    }
    Connections {
        target: root.flow
        function onContentOpacityChanged(): void { if (GlobalStates.overviewOpen) root.checkArrived(); }
        function onHeldChanged(): void { if (!root.flow.held) root.arrived = root.springs = false; }
    }
    implicitWidth: panel.width + Appearance.sizes.elevationMargin * 2
    implicitHeight: panel.implicitHeight + 8 + Appearance.sizes.elevationMargin * 2

    readonly property int longestList: 600
    readonly property real fieldHeight: searchBar.height + 8 + Appearance.sizes.elevationMargin * 2 // Without results
    readonly property real tallest: fieldHeight + longestList + 8 // With the longest list of results

    function focusFirstItem(): void { appResults.currentIndex = 0; }
    function focusSearchInput(): void { searchBar.forceFocus(); }
    function disableExpandAnimation(): void { searchBar.animateWidth = false; }
    function cancelSearch(): void {
        searchBar.searchInput.selectAll();
        LauncherSearch.query = "";
        searchBar.animateWidth = true;
    }
    function setSearchingText(text: string): void {
        searchBar.searchInput.text = text;
        LauncherSearch.query = text;
    }
    function complete(): void { // The name of the highlighted result goes to the field
        const name = appResults.currentItem?.entry?.name ?? LauncherSearch.results[0]?.name;
        if (name === undefined) return;
        setSearchingText(name);
        focusSearchInput();
    }
    function move(by: int): void {
        appResults.currentIndex = Math.max(0, Math.min(appResults.count - 1, appResults.currentIndex + by));
    }
    function handleKey(event: var): void {
        if (searchingText === "" || appResults.count === 0) return;
        const step = ({ [Qt.Key_Down]: 1, [Qt.Key_Up]: -1, [Qt.Key_PageDown]: 6, [Qt.Key_PageUp]: -6 })[event.key];
        if (step !== undefined) move(step);
        else if (event.key === Qt.Key_Tab) complete();
        else if (event.key === Qt.Key_Delete && event.modifiers === Qt.ShiftModifier) appResults.currentItem?.remove();
        else return;
        event.accepted = true;
    }

    Keys.onPressed: event => { // Typing goes to the field, also when a button has the focus
        const input = searchBar.searchInput.input;
        if (input.activeFocus) return;
        if (event.key === Qt.Key_Backspace) {
            focusSearchInput();
            if (event.modifiers & Qt.ControlModifier) input.text = input.text.replace(/\s*\S+\s*$/, "");
            else input.remove(Math.max(0, input.length - 1), input.length);
        } else if (event.text.length === 1 && event.text > " " && event.key !== Qt.Key_Delete && !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))) {
            const old = LauncherSearch.query === ""; // The query of the last time is there, selected: a letter replaces it
            focusSearchInput();
            if (old) input.remove(0, input.length);
            input.insert(input.length, event.text);
        } else return handleKey(event);
        event.accepted = true;
    }

    readonly property alias flow: flow
    StyledRectangularShadow { target: panel; visible: !flow.on }
    PanelFlow {
        id: flow
        target: panel
        kind: "search"
        rides: true
        shown: GlobalStates.overviewOpen
        color: Appearance.glass.search.color
        edge: "top"
        gap: panel.y
    }
    Rectangle {
        id: panel
        anchors { top: parent.top; topMargin: Appearance.sizes.elevationMargin; horizontalCenter: parent.horizontalCenter }
        width: searchBar.implicitWidth
        property real listHeight: root.showResults ? results.height + 1 : 0
        implicitHeight: searchBar.height + (root.showResults ? listHeight : 0) // Without a query the list is gone at once, the grid takes its place
        clip: true
        radius: searchBar.height / 2 // A capsule until there are results
        color: flow.on ? "transparent" : Appearance.glass.search.color
        layer.enabled: flow.moving && flow.contentOpacity < 1 // Not while the results open: a texture of a new size in every frame
        layer.smooth: true
        opacity: flow.contentOpacity
        transform: flow.contentTransform
        border { width: flow.on ? 0 : 1; color: Appearance.colors.colLayer0Border }
        GlassRim {}
        Behavior on listHeight { enabled: GlobalStates.overviewOpen && (flow.on ? root.springs : root.showResults); SSpring { response: 0.35; epsilon: 0.5 } }

        SearchBar {
            id: searchBar
            width: parent.width
            height: implicitHeight
            focus: GlobalStates.overviewOpen
            onKeyPressed: event => root.handleKey(event)
            onAccepted: appResults.currentItem?.run()
            Synchronizer on searchingText {
                property alias source: root.searchingText
            }
        }
        Rectangle { visible: root.showResults; y: searchBar.height; width: parent.width; height: 1; color: Theme.separator }
        Item {
            id: results
            y: searchBar.height + 1
            width: parent.width
            height: appResults.count > 0 ? appResults.height + 6 : 150 // The rows do not reach the round corners
            visible: root.showResults
            SContentUnavailable { // After the last search has ended
                anchors.fill: parent
                visible: appResults.count === 0 && !debounceTimer.running
                icon: "search_off"
                title: Translation.tr("No results")
            }
            ListView {
                id: appResults
                width: parent.width
                height: Math.min(root.longestList, contentHeight + topMargin + bottomMargin)
                clip: true
                topMargin: 10
                bottomMargin: 10
                spacing: 2
                highlightMoveDuration: Theme.duration(100)
                highlightFollowsCurrentItem: true
                Accessible.role: Accessible.List

                // Clipboard entries have a type each (their number), so no headers there
                section.property: root.searchingText.startsWith(Config.options.search.prefix.clipboard) ? "" : "modelData.type"
                section.delegate: SText {
                    required property string section
                    leftPadding: 20
                    topPadding: 6
                    bottomPadding: 4
                    text: section
                    style: "subheadline"
                    emphasized: true
                    level: "secondary"
                }

                Connections {
                    target: root
                    function onSearchingTextChanged() { if (appResults.count > 0) appResults.currentIndex = 0; }
                }
                Timer {
                    id: debounceTimer
                    interval: root.typingDebounceInterval
                    onTriggered: resultModel.values = LauncherSearch.results ?? []
                }
                Connections {
                    target: LauncherSearch
                    function onResultsChanged() {
                        resultModel.values = LauncherSearch.results.slice(0, root.typingResultLimit);
                        root.focusFirstItem();
                        debounceTimer.restart();
                    }
                }
                model: ScriptModel {
                    id: resultModel
                    objectProp: "key"
                }
                delegate: SearchItem {
                    required property var modelData
                    width: ListView.view.width
                    entry: modelData
                    current: ListView.isCurrentItem
                    outerRadius: panel.radius
                    showType: appResults.section.property === ""
                    query: {
                        const prefix = Config.options.search.prefix;
                        return StringUtils.cleanOnePrefix(root.searchingText, [prefix.action, prefix.app, prefix.clipboard, prefix.emojis, prefix.math, prefix.shellCommand, prefix.webSearch]);
                    }
                }
            }
        }
    }
}
