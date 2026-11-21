pragma ComponentBehavior: Bound
import qs.kit
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import qs.modules.ii.sidebarLeft.anime
import QtQuick
import Quickshell

/** Pictures from image boards. Pull the end of the list to get the next page. */
FocusScope {
    id: root
    property real padding: 4
    property real cardRadius: Theme.radius.card
    property var inputField: tagInputField
    readonly property var responses: Booru.responses
    property string previewDownloadPath: Directories.booruPreviews
    property string downloadPath: Directories.booruDownloads
    property string nsfwPath: Directories.booruDownloadsNsfw
    property string commandPrefix: "/"
    property real scrollOnNewResponse: 100
    property int tagSuggestionDelay: 210
    property var suggestionQuery: ""
    property var suggestionList: []

    property bool pullLoading: false
    property int pullLoadingGap: 80
    readonly property real pullProgress: booruResponseListView.dragging ? Math.max(0, Math.min(1, booruResponseListView.verticalOvershoot / pullLoadingGap)) : 0

    Connections {
        target: Booru
        function onTagSuggestion(query, suggestions) {
            root.suggestionQuery = query;
            root.suggestionList = suggestions;
        }
        function onRunningRequestsChanged() {
            if (Booru.runningRequests === 0) {
                root.pullLoading = false;
            }
        }
    }

    property var allCommands: [
        {
            name: "mode",
            description: Translation.tr("Select the image source"),
            execute: (args) => {
                Booru.setProvider(args[0]);
            }
        },
        {
            name: "clear",
            description: Translation.tr("Clear the list of images"),
            execute: () => {
                Booru.clearResponses();
            }
        },
        {
            name: "next",
            description: Translation.tr("Show the next page of results"),
            execute: () => {
                if (root.responses.length > 0) {
                    const lastResponse = root.responses[root.responses.length - 1];
                    root.handleInput(`${lastResponse.tags.join(" ")} ${parseInt(lastResponse.page) + 1}`);
                } else {
                    root.handleInput("");
                }
            }
        },
        {
            name: "safe",
            description: Translation.tr("Hide adult content"),
            execute: () => {
                Persistent.states.booru.allowNsfw = false;
            }
        },
        {
            name: "lewd",
            description: Translation.tr("Show adult content"),
            execute: () => {
                Persistent.states.booru.allowNsfw = true;
            }
        },
    ]

    function handleInput(inputText) {
        if (inputText.startsWith(root.commandPrefix)) {
            // Handle special commands
            const command = inputText.split(" ")[0].substring(1);
            const args = inputText.split(" ").slice(1);
            const commandObj = root.allCommands.find(cmd => cmd.name === `${command}`);
            if (commandObj) {
                commandObj.execute(args);
            } else {
                Booru.addSystemMessage(Translation.tr("Unknown command: ") + command);
            }
        }
        else if (inputText.trim() == "+") {
            root.handleInput(`${root.commandPrefix}next`);
        }
        else {
            // Create tag list
            const tagList = inputText.split(/\s+/).filter(tag => tag.length > 0);
            let pageIndex = 1;
            for (let i = 0; i < tagList.length; ++i) { // Detect page number
                if (/^\d+$/.test(tagList[i])) {
                    pageIndex = parseInt(tagList[i], 10);
                    tagList.splice(i, 1);
                    break;
                }
            }
            Booru.makeRequest(tagList, Persistent.states.booru.allowNsfw, Config.options.sidebar.booru.limit, pageIndex);
        }
    }

    function scroll(by: real): void {
        booruResponseListView.contentY = Math.max(0, Math.min(Math.max(0, booruResponseListView.contentHeight - booruResponseListView.height), booruResponseListView.contentY + by));
    }
    Keys.onPressed: event => {
        if (event.modifiers === Qt.NoModifier && (event.key === Qt.Key_PageUp || event.key === Qt.Key_PageDown)) {
            scroll(booruResponseListView.height / 2 * (event.key === Qt.Key_PageUp ? -1 : 1));
            event.accepted = true;
        } else if (event.modifiers === (Qt.ControlModifier | Qt.ShiftModifier) && event.key === Qt.Key_O) {
            Booru.clearResponses();
            event.accepted = true;
        } else if (!(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier)) && event.text > " " && event.text !== "\x7f") {
            tagInputField.focusText(event.text); // Typing anywhere goes to the field
            event.accepted = true;
        }
    }

    Timer {
        id: searchTimer
        interval: root.tagSuggestionDelay
        onTriggered: Booru.triggerTagSearch(tagInputField.text.trim().split(/\s+/).pop())
    }
    function suggest(text: string): void {
        searchTimer.stop();
        if (text.length === 0) {
            suggestionQuery = "";
            suggestionList = [];
        } else if (text.startsWith(`${commandPrefix}mode`)) {
            suggestionQuery = text.split(" ")[1] ?? "";
            const alone = text.trim().split(" ").length === 1;
            suggestionList = Fuzzy.strings(suggestionQuery, Booru.providerList, Config.options.search.sloppy).map(provider => ({
                name: `${alone ? commandPrefix + "mode " : ""}${provider}`,
                displayName: Booru.providers[provider].name,
                description: Booru.providers[provider].description,
            }));
        } else if (text.startsWith(commandPrefix)) {
            suggestionQuery = text;
            const typed = text.substring(1);
            let commands = allCommands.filter(cmd => cmd.name.startsWith(typed));
            if (commands.length === 0 && Config.options.search.sloppy) commands = Levendist.search(allCommands, typed, cmd => cmd.name);
            suggestionList = commands.map(cmd => ({ name: `${commandPrefix}${cmd.name}`, description: cmd.description }));
        } else searchTimer.restart();
    }

    Item {
        anchors { fill: parent; margins: root.padding; bottomMargin: tagInputField.height + root.padding * 2 }
        clip: true

        ScrollEdgeFade {
            z: 1
            transparency: Appearance.glass.leftSidebar.transparency
            target: booruResponseListView
            vertical: true
        }
        StyledListView {
            id: booruResponseListView
            anchors.fill: parent
            spacing: 10
            touchpadScrollFactor: Config.options.interactions.scrolling.touchpadScrollFactor * 1.4
            mouseScrollFactor: Config.options.interactions.scrolling.mouseScrollFactor * 1.4

            property int lastResponseLength: 0
            Connections {
                target: root
                function onResponsesChanged() {
                    const last = booruResponseListView.lastResponseLength;
                    if (root.responses.length > last && last > 0 && root.responses[last].provider !== "system")
                        booruResponseListView.contentY += root.scrollOnNewResponse;
                    booruResponseListView.lastResponseLength = root.responses.length;
                }
            }
            model: ScriptModel { values: root.responses }
            delegate: BooruResponse {
                required property var modelData
                responseData: modelData
                radius: root.cardRadius
                tagInputField: root.inputField
                previewDownloadPath: root.previewDownloadPath
                downloadPath: root.downloadPath
                nsfwPath: root.nsfwPath
            }
            onDragEnded: { // Pull to load more
                if (verticalOvershoot <= root.pullLoadingGap) return;
                root.pullLoading = true;
                root.handleInput(`${root.commandPrefix}next`);
            }
        }
        SContentUnavailable {
            anchors.fill: parent
            visible: root.responses.length === 0 && Booru.runningRequests === 0
            icon: "bookmark_heart"
            title: Translation.tr("Anime images")
        }
        ScrollToBottomButton {
            z: 3
            target: booruResponseListView
        }
        Rectangle { // Comes with the pulled end of the list and stays while it loads
            z: 4
            readonly property bool loading: root.pullLoading || Booru.runningRequests > 0
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height - height - 20 - (loading ? 0 : root.pullProgress * 20)
            width: 36
            height: 36
            radius: height / 2
            color: Theme.raisedBg
            border { width: 1; color: Theme.separator }
            opacity: loading ? 1 : root.pullProgress
            visible: opacity > 0
            scale: loading || Theme.reduceMotion ? 1 : 0.5 + root.pullProgress / 2
            Behavior on scale { SSpring { response: 0.3; epsilon: 0.001 } }
            SSpinner { anchors.centerIn: parent; visible: parent.loading; running: visible }
            SIcon { anchors.centerIn: parent; visible: !parent.loading; name: "arrow_upward"; color: root.pullProgress >= 1 ? Theme.accent : Theme.label2 }
        }
    }

    CommandInput {
        id: tagInputField
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: root.padding }
        focus: true
        radius: root.cardRadius
        prompt: Translation.tr('Enter tags. Enter “%1” for commands.').arg(root.commandPrefix)
        suggestions: root.suggestionList
        onTextChanged: root.suggest(text)
        onAccepted: text => root.handleInput(text)
        tools: [
            SPopUpButton {
                opaque: true // It opens over the panel itself
                controlSize: "small"
                height: 24
                buttonStyle: "borderless"
                hugs: true
                title: Translation.tr("Source")
                options: Booru.providerList.map(id => ({ text: Booru.providers[id].name, value: id }))
                selection: Booru.currentProvider
                onActivated: value => Booru.setProvider(value)
                SHelpTag {
                    text: Translation.tr("Source: %1\nTo change it, enter %2mode SOURCE").arg(Booru.providers[Booru.currentProvider].url).arg(root.commandPrefix)
                }
            },
            SToggle {
                anchors.verticalCenter: parent.verticalCenter
                controlSize: "small"
                enabled: Booru.currentProvider !== "zerochan"
                text: Translation.tr("Adult content")
                isOn: Persistent.states.booru.allowNsfw && Booru.currentProvider !== "zerochan"
                onToggled: on => {
                    Persistent.states.booru.allowNsfw = on;
                    isOn = Qt.binding(() => Persistent.states.booru.allowNsfw && Booru.currentProvider !== "zerochan");
                }
            }
        ]
        shortcuts: [
            { text: `${root.commandPrefix}mode`, action: () => tagInputField.setText(`${root.commandPrefix}mode `) },
            { text: `${root.commandPrefix}clear`, intent: "destructive", action: () => { root.handleInput(`${root.commandPrefix}clear`); tagInputField.text = ""; } },
        ]
    }
}
