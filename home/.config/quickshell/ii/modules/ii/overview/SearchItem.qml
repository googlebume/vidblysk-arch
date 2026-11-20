pragma ComponentBehavior: Bound
import qs
import qs.kit
import qs.services
import qs.modules.common
import qs.modules.common.models
import qs.modules.common.widgets
import qs.modules.common.functions
import QtQuick
import Quickshell
import Quickshell.Widgets

/** One result: icon, name with the found letters, what Enter does, other actions. The list has the keyboard, see SearchWidget. */
SControl {
    id: root
    property LauncherSearchResult entry
    property string query
    property bool current: false // Under the keyboard
    property bool entryShown: entry?.shown ?? true
    property string itemType: entry?.type ?? Translation.tr("App")
    property string itemName: entry?.name ?? ""
    property var iconType: entry?.iconType
    property string iconName: entry?.iconName ?? ""
    property var itemExecute: entry?.execute
    readonly property bool monospace: entry?.fontType === LauncherSearchResult.FontType.Monospace
    property string itemClickActionName: entry?.verb ?? Translation.tr("Open")
    property string cliphistRawString: entry?.rawValue ?? ""
    property bool blurImage: entry?.blurImage ?? false
    property int horizontalMargin: 10
    property real outerRadius: 0
    property bool showType: true // Off when the list has section headers
    readonly property color ink: current ? Theme.accentInk : Theme.label
    readonly property color ink2: current ? Qt.alpha(Theme.accentInk, 0.8) : Theme.label2

    visible: entryShown
    implicitHeight: Math.max(36, content.implicitHeight) + 12
    focusable: false
    cursorShape: Qt.PointingHandCursor
    role: Accessible.ListItem
    label: itemName
    Accessible.selected: current
    onClicked: run()

    function run(): void {
        GlobalStates.overviewOpen = false;
        itemExecute?.();
    }
    function remove(): void { entry?.actions?.find(action => action.name === Translation.tr("Delete"))?.execute(); }

    // Note that this highlighting is independent from the search
    // It's close, but does not accurately represent how the fuzzy algorithm works
    function highlightContent(content, query) {
        if (!query || query.length === 0 || content == query || monospace)
            return StringUtils.escapeHtml(content);

        let contentLower = content.toLowerCase();
        let queryLower = query.toLowerCase();

        let result = "";
        let lastIndex = 0;
        let qIndex = 0;

        for (let i = 0; i < content.length && qIndex < query.length; i++) {
            if (contentLower[i] === queryLower[qIndex]) {
                // Add non-highlighted part (escaped)
                if (i > lastIndex)
                    result += StringUtils.escapeHtml(content.slice(lastIndex, i));
                // Add highlighted character (escaped)
                result += "<b>" + StringUtils.escapeHtml(content[i]) + "</b>";
                lastIndex = i + 1;
                qIndex++;
            }
        }
        // Add the rest of the string (escaped)
        if (lastIndex < content.length)
            result += StringUtils.escapeHtml(content.slice(lastIndex));

        return result;
    }
    property string displayContent: highlightContent(root.itemName, root.query)

    property list<string> urls: {
        if (!root.itemName) return [];
        // Regular expression to match URLs
        const urlRegex = /https?:\/\/[^\s<>"{}|\\^`[\]]+/gi;
        const matches = root.itemName?.match(urlRegex)
            ?.filter(url => !url.includes("…")) // Elided = invalid
        return matches ? matches : [];
    }

    plate: Rectangle {
        parent: root
        anchors { fill: parent; leftMargin: root.horizontalMargin; rightMargin: root.horizontalMargin }
        radius: Math.min(height / 2, Theme.concentric(root.outerRadius, root.horizontalMargin))
        color: root.current ? (root.down ? Theme.mix(Theme.accent, "#000000", 0.15) : Theme.accent) : root.down ? Theme.fillPressed : root.hovered ? Theme.fill : Qt.alpha(Theme.fill, 0)
        Behavior on color { enabled: !root.down; SFade {} }
    }

    Loader {
        id: glyph
        x: root.horizontalMargin * 2
        width: sourceComponent ? 36 : 0
        height: 36
        anchors.verticalCenter: parent.verticalCenter
        sourceComponent: ({
            [LauncherSearchResult.IconType.Material]: symbol,
            [LauncherSearchResult.IconType.Text]: letters,
            [LauncherSearchResult.IconType.System]: picture,
        })[root.iconType] ?? null
    }
    Component { id: symbol; Item { SIcon { anchors.centerIn: parent; name: root.iconName; size: 28; color: root.ink } } }
    Component { id: letters; Item { SText { anchors.centerIn: parent; text: root.iconName; style: "title2"; color: root.ink } } }
    Component { id: picture; Item { IconImage { anchors.centerIn: parent; implicitSize: 34; source: Quickshell.iconPath(root.iconName, "image-missing") } } }

    Column {
        id: content
        x: glyph.x + (glyph.width > 0 ? glyph.width + 10 : 0)
        width: (verb.visible ? verb.x : actions.x) - x - 10
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2
        SText {
            visible: root.showType && root.itemType && root.itemType !== Translation.tr("App")
            style: "subheadline"
            color: root.ink2
            text: root.itemType
        }
        Row {
            width: parent.width
            spacing: 6
            Loader { // This one is in the clipboard now
                id: copied
                active: root.cliphistRawString !== "" && root.itemName === Quickshell.clipboardText
                visible: active
                anchors.verticalCenter: parent.verticalCenter
                sourceComponent: SIcon { name: "check_circle"; filled: true; size: 18; color: root.current ? root.ink : Theme.accent }
            }
            Row {
                id: icons
                spacing: 4
                visible: links.count > 0
                anchors.verticalCenter: parent.verticalCenter
                Repeater {
                    id: links
                    model: root.query === root.itemName ? [] : root.urls
                    Favicon {
                        required property var modelData
                        size: 16
                        url: modelData
                    }
                }
            }
            SText {
                width: parent.width - (copied.visible ? copied.width + 6 : 0) - (icons.visible ? icons.width + 6 : 0)
                textFormat: Text.StyledText // RichText also works, but StyledText ensures elide work
                font.pixelSize: Theme.textSize("title3")
                font.family: root.monospace ? Theme.monoFamily : Theme.fontFamily
                color: root.ink
                elide: Text.ElideRight
                maximumLineCount: 1
                text: root.current ? StringUtils.escapeHtml(root.itemName) : root.displayContent
            }
        }
        Loader {
            active: root.cliphistRawString !== "" && Cliphist.entryIsImage(root.cliphistRawString)
            visible: active
            sourceComponent: CliphistImage {
                entry: root.cliphistRawString
                maxWidth: content.width
                maxHeight: 140
                blur: root.blurImage
            }
        }
    }
    SText {
        id: verb
        visible: root.current || root.hovered
        anchors { right: actions.left; rightMargin: actions.width > 0 ? 8 : 0; verticalCenter: parent.verticalCenter }
        color: root.ink2
        text: root.itemClickActionName
    }
    Row {
        id: actions
        anchors { right: parent.right; rightMargin: root.horizontalMargin + 8; verticalCenter: parent.verticalCenter }
        spacing: 2
        Repeater {
            model: (root.entry?.actions ?? []).slice(0, 4)
            SControl {
                id: action
                required property var modelData
                width: 32
                height: 32
                focusable: false
                label: modelData.name
                intent: Theme.intentOf(modelData.iconName, "")
                readonly property bool told: down && tells
                onClicked: modelData.execute()
                plate: Rectangle {
                    parent: action
                    anchors.fill: parent
                    radius: height / 2
                    color: action.told ? root.current ? action.pressColor : action.pressFill("transparent") // On the accent only a full color can be seen
                        : Qt.alpha(root.ink, action.down ? 0.3 : action.hovered ? 0.18 : 0)
                    Behavior on color { enabled: !action.down; SFade {} }
                }
                Loader {
                    anchors.centerIn: parent
                    sourceComponent: action.modelData.iconType === LauncherSearchResult.IconType.System && action.modelData.iconName ? own : drawn
                }
                Component { id: drawn; SIcon { name: action.modelData.iconName || "video_settings"; size: 20; color: action.told && root.current ? Theme.onColor(action.pressColor) : root.ink } }
                Component { id: own; IconImage { implicitSize: 20; source: Quickshell.iconPath(action.modelData.iconName) } }
                Loader { active: root.hovered || root.current; sourceComponent: SHelpTag { target: action; text: action.label } } // Not in every row of a long list
            }
        }
    }
}
