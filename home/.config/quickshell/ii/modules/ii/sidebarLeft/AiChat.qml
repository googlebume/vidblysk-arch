pragma ComponentBehavior: Bound
import qs.kit
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import qs.modules.ii.sidebarLeft.aiChat
import QtQuick
import Quickshell
import Quickshell.Io

/** The chat with a language model. */
FocusScope {
    id: root
    property real padding: 4
    property real cardRadius: Theme.radius.card
    property var inputField: messageInputField
    property string commandPrefix: "/"
    property var suggestionQuery: ""
    property var suggestionList: []

    function scroll(by: real): void {
        const top = -messageListView.topMargin;
        messageListView.contentY = Math.max(top, Math.min(Math.max(top, messageListView.contentHeight - messageListView.height), messageListView.contentY + by));
    }
    Keys.onPressed: event => {
        if (event.modifiers === Qt.NoModifier && (event.key === Qt.Key_PageUp || event.key === Qt.Key_PageDown)) {
            scroll(messageListView.height / 2 * (event.key === Qt.Key_PageUp ? -1 : 1));
            event.accepted = true;
        } else if (event.modifiers === (Qt.ControlModifier | Qt.ShiftModifier) && event.key === Qt.Key_O) {
            Ai.clearMessages();
            event.accepted = true;
        } else if (!(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier)) && event.text > " " && event.text !== "\x7f") {
            messageInputField.focusText(event.text); // Typing anywhere goes to the field
            event.accepted = true;
        }
    }

    property var allCommands: [
        {
            name: "attach",
            description: Translation.tr("Attach a file. This works only with Gemini."),
            execute: args => {
                Ai.attachFile(args.join(" ").trim());
            }
        },
        {
            name: "model",
            description: Translation.tr("Select a model"),
            execute: args => {
                Ai.setModel(args[0]);
            }
        },
        {
            name: "tool",
            description: Translation.tr("Select a tool for the model"),
            execute: args => {
                // console.log(args)
                if (args.length == 0 || args[0] == "get") {
                    Ai.addMessage(Translation.tr("To select a tool, enter: %1tool TOOL_NAME").arg(root.commandPrefix), Ai.interfaceRole);
                } else {
                    const tool = args[0];
                    const switched = Ai.setTool(tool);
                    if (switched) {
                        Ai.addMessage(Translation.tr("Selected tool: %1").arg(tool), Ai.interfaceRole);
                    }
                }
            }
        },
        {
            name: "prompt",
            description: Translation.tr("Set the system prompt for the model"),
            execute: args => {
                if (args.length === 0 || args[0] === "get") {
                    Ai.printPrompt();
                    return;
                }
                Ai.loadPrompt(args.join(" ").trim());
            }
        },
        {
            name: "key",
            description: Translation.tr("Set the API key"),
            execute: args => {
                if (args[0] == "get") {
                    Ai.printApiKey();
                } else {
                    Ai.setApiKey(args[0]);
                }
            }
        },
        {
            name: "save",
            description: Translation.tr("Save chat"),
            execute: args => {
                const joinedArgs = args.join(" ");
                if (joinedArgs.trim().length == 0) {
                    Ai.addMessage(Translation.tr("To save the chat, enter: %1save CHAT_NAME").arg(root.commandPrefix), Ai.interfaceRole);
                    return;
                }
                Ai.saveChat(joinedArgs);
            }
        },
        {
            name: "load",
            description: Translation.tr("Open chat"),
            execute: args => {
                const joinedArgs = args.join(" ");
                if (joinedArgs.trim().length == 0) {
                    Ai.addMessage(Translation.tr("To open a chat, enter: %1load CHAT_NAME").arg(root.commandPrefix), Ai.interfaceRole);
                    return;
                }
                Ai.loadChat(joinedArgs);
            }
        },
        {
            name: "clear",
            description: Translation.tr("Delete the chat history"),
            execute: () => {
                Ai.clearMessages();
            }
        },
        {
            name: "temp",
            description: Translation.tr("Set the temperature (randomness) of the model. The range is 0 to 2 for Gemini and 0 to 1 for other models. The default is 0.5."),
            execute: args => {
                // console.log(args)
                if (args.length == 0 || args[0] == "get") {
                    Ai.printTemperature();
                } else {
                    const temp = parseFloat(args[0]);
                    Ai.setTemperature(temp);
                }
            }
        },
        {
            name: "test",
            description: Translation.tr("Test Markdown"),
            execute: () => {
                Ai.addMessage(`
<think>
A longer think block to test revealing animation
OwO wem ipsum dowo sit amet, consekituwet awipiscing ewit, sed do eiuwsmod tempow inwididunt ut wabowe et dowo mawa. Ut enim ad minim weniam, quis nostwud exeucitation uwuwamcow bowowis nisi ut awiquip ex ea commowo consequat. Duuis aute iwuwe dowo in wepwependewit in wowuptate velit esse ciwwum dowo eu fugiat nuwa pawiatuw. Excepteuw sint occaecat cupidatat non pwowoident, sunt in cuwpa qui officia desewunt mowit anim id est wabowum. Meouw! >w<
Mowe uwu wem ipsum!
</think>
## ✏️ Markdown test
### Formatting

- *Italic*, \`Monospace\`, **Bold**, [Link](https://example.com)
- Arch lincox icon <img src="${Quickshell.shellPath("assets/icons/arch-symbolic.svg")}" height="${Appearance.font.pixelSize.small}"/>

### Table

Quickshell vs AGS/Astal

|                          | Quickshell       | AGS/Astal         |
|--------------------------|------------------|-------------------|
| UI Toolkit               | Qt               | Gtk3/Gtk4         |
| Language                 | QML              | Js/Ts/Lua         |
| Reactivity               | Implied          | Needs declaration |
| Widget placement         | Mildly difficult | More intuitive    |
| Bluetooth & Wifi support | ❌               | ✅                |
| No-delay keybinds        | ✅               | ❌                |
| Development              | New APIs         | New syntax        |

### Code block

Just a hello world...

\`\`\`cpp
#include <bits/stdc++.h>
// This is intentionally very long to test scrolling
const std::string GREETING = \"UwU\";
int main(int argc, char* argv[]) {
    std::cout << GREETING;
}
\`\`\`

### LaTeX


Inline w/ dollar signs: $\\frac{1}{2} = \\frac{2}{4}$

Inline w/ double dollar signs: $$\\int_0^\\infty e^{-x^2} dx = \\frac{\\sqrt{\\pi}}{2}$$

Inline w/ backslash and square brackets \\[\\int_0^\\infty \\frac{1}{x^2} dx = \\infty\\]

Inline w/ backslash and round brackets \\(e^{i\\pi} + 1 = 0\\)
`, Ai.interfaceRole);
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
                Ai.addMessage(Translation.tr("Unknown command: ") + command, Ai.interfaceRole);
            }
        } else {
            Ai.sendUserMessage(inputText);
        }

        // Always scroll to bottom when user sends a message
        messageListView.positionViewAtEnd();
    }

    Process {
        id: decodeImageAndAttachProc
        property string imageDecodePath: Directories.cliphistDecode
        property string imageDecodeFileName: "image"
        property string imageDecodeFilePath: `${imageDecodePath}/${imageDecodeFileName}`
        function handleEntry(entry: string) {
            imageDecodeFileName = parseInt(entry.match(/^(\d+)\t/)[1]);
            decodeImageAndAttachProc.exec(["bash", "-c", `[ -f ${imageDecodeFilePath} ] || echo '${StringUtils.shellSingleQuoteEscape(entry)}' | ${Cliphist.cliphistBinary} decode > '${imageDecodeFilePath}'`]);
        }
        onExited: (exitCode, exitStatus) => {
            if (exitCode === 0) {
                Ai.attachFile(imageDecodeFilePath);
            } else {
                console.error("[AiChat] Failed to decode image in clipboard content");
            }
        }
    }

    function suggest(text: string): void {
        if (text.length === 0) {
            root.suggestionQuery = "";
            root.suggestionList = [];
            return;
        } else if (text.startsWith(`${root.commandPrefix}model`)) {
            root.suggestionQuery = text.split(" ")[1] ?? "";
            const modelResults = Fuzzy.strings(root.suggestionQuery, Ai.modelList, Config.options.search.sloppy);
            root.suggestionList = modelResults.map(model => {
                return {
                    name: `${text.trim().split(" ").length == 1 ? (root.commandPrefix + "model ") : ""}${model}`,
                    displayName: `${Ai.models[model].name}`,
                    description: `${Ai.models[model].description}`
                };
            });
        } else if (text.startsWith(`${root.commandPrefix}prompt`)) {
            root.suggestionQuery = text.split(" ")[1] ?? "";
            const promptFileResults = Fuzzy.strings(root.suggestionQuery, Ai.promptFiles, Config.options.search.sloppy);
            root.suggestionList = promptFileResults.map(file => {
                return {
                    name: `${text.trim().split(" ").length == 1 ? (root.commandPrefix + "prompt ") : ""}${file}`,
                    displayName: `${FileUtils.trimFileExt(FileUtils.fileNameForPath(file))}`,
                    description: Translation.tr("Use the prompt from %1").arg(file)
                };
            });
        } else if (text.startsWith(`${root.commandPrefix}save`)) {
            root.suggestionQuery = text.split(" ")[1] ?? "";
            const promptFileResults = Fuzzy.strings(root.suggestionQuery, Ai.savedChats, Config.options.search.sloppy);
            root.suggestionList = promptFileResults.map(file => {
                const chatName = FileUtils.trimFileExt(FileUtils.fileNameForPath(file)).trim();
                return {
                    name: `${text.trim().split(" ").length == 1 ? (root.commandPrefix + "save ") : ""}${chatName}`,
                    displayName: `${chatName}`,
                    description: Translation.tr("Save the chat to %1").arg(chatName)
                };
            });
        } else if (text.startsWith(`${root.commandPrefix}load`)) {
            root.suggestionQuery = text.split(" ")[1] ?? "";
            const promptFileResults = Fuzzy.strings(root.suggestionQuery, Ai.savedChats, Config.options.search.sloppy);
            root.suggestionList = promptFileResults.map(file => {
                const chatName = FileUtils.trimFileExt(FileUtils.fileNameForPath(file)).trim();
                return {
                    name: `${text.trim().split(" ").length == 1 ? (root.commandPrefix + "load ") : ""}${chatName}`,
                    displayName: `${chatName}`,
                    description: Translation.tr("Open the chat from %1").arg(file)
                };
            });
        } else if (text.startsWith(`${root.commandPrefix}tool`)) {
            root.suggestionQuery = text.split(" ")[1] ?? "";
            const toolResults = Fuzzy.strings(root.suggestionQuery, Ai.availableTools, Config.options.search.sloppy);
            root.suggestionList = toolResults.map(toolName => {
                return {
                    name: `${text.trim().split(" ").length == 1 ? (root.commandPrefix + "tool ") : ""}${toolName}`,
                    displayName: toolName,
                    description: Ai.toolDescriptions[toolName]
                };
            });
        } else if (text.startsWith(root.commandPrefix)) {
            root.suggestionQuery = text;
            const typedCommand = text.substring(1);
            let commands = root.allCommands.filter(cmd => cmd.name.startsWith(typedCommand));
            if (commands.length === 0 && Config.options.search.sloppy) commands = Levendist.search(root.allCommands, typedCommand, cmd => cmd.name);
            root.suggestionList = commands.map(cmd => {
                return {
                    name: `${root.commandPrefix}${cmd.name}`,
                    description: `${cmd.description}`
                };
            });
        }
    }

    component StatusItem: Item {
        id: status
        property string icon
        property string statusText
        property alias description: tag.text
        width: glyph.width + (words.text ? words.width + 2 : 0)
        height: 24
        SIcon { id: glyph; anchors.verticalCenter: parent.verticalCenter; name: status.icon; size: 16; color: Theme.label2 }
        SText { id: words; x: glyph.width + 2; anchors.verticalCenter: parent.verticalCenter; text: status.statusText; style: "subheadline"; level: "secondary"; font.features: ({ tnum: 1 }) }
        SHelpTag { id: tag }
        Accessible.role: Accessible.StaticText
        Accessible.name: description
    }

    Item {
        id: messages
        anchors { fill: parent; margins: root.padding; bottomMargin: messageInputField.height + root.padding * 2 }
        clip: true

        Rectangle {
            z: 2
            anchors.horizontalCenter: parent.horizontalCenter
            y: 4
            width: statusRow.width + 24
            height: 28
            radius: height / 2
            color: messageListView.atYBeginning ? Theme.fill2 : Theme.raisedBg // The text goes under it
            border { width: 1; color: Theme.separator }
            Behavior on color { SFade {} }
            Row {
                id: statusRow
                anchors.centerIn: parent
                spacing: 14
                StatusItem {
                    icon: Ai.currentModelHasApiKey ? "key" : "key_off"
                    description: Ai.currentModelHasApiKey ? Translation.tr("The API key is set.\nTo change it, enter /key YOUR_API_KEY") : Translation.tr("There is no API key.\nTo set it, enter /key YOUR_API_KEY")
                }
                StatusItem {
                    icon: "device_thermostat"
                    statusText: Ai.temperature.toFixed(1)
                    description: Translation.tr("Temperature.\nTo change it, enter /temp VALUE")
                }
                StatusItem {
                    visible: Ai.tokenCount.total > 0
                    icon: "token"
                    statusText: Ai.tokenCount.total
                    description: Translation.tr("Number of tokens\nInput: %1\nOutput: %2").arg(Ai.tokenCount.input).arg(Ai.tokenCount.output)
                }
            }
        }
        ScrollEdgeFade {
            z: 1
            transparency: Appearance.glass.leftSidebar.transparency
            target: messageListView
            vertical: true
        }
        StyledListView {
            id: messageListView
            anchors.fill: parent
            spacing: 10
            popin: false
            topMargin: 36
            touchpadScrollFactor: Config.options.interactions.scrolling.touchpadScrollFactor * 1.4
            mouseScrollFactor: Config.options.interactions.scrolling.mouseScrollFactor * 1.4
            add: null // Prevent function calls from being janky
            model: ScriptModel {
                values: Ai.messageIDs.filter(id => Ai.messageByID[id]?.visibleToUser ?? true)
            }
            delegate: AiMessage {
                required property var modelData
                required property int index
                messageIndex: index
                messageData: Ai.messageByID[modelData]
                messageInputField: root.inputField
                radius: root.cardRadius
            }
        }
        SContentUnavailable {
            anchors.fill: parent
            visible: Ai.messageIDs.length === 0
            icon: "neurology"
            title: Translation.tr("Chat with AI")
            description: Translation.tr("To use online models, enter /key.\nCtrl+O: make the sidebar wider\nCtrl+P: pin the sidebar\nCtrl+D: move the sidebar into a window")
        }
        ScrollToBottomButton {
            z: 3
            target: messageListView
        }
    }

    CommandInput {
        id: messageInputField
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: root.padding }
        focus: true
        radius: root.cardRadius
        maximumHeight: root.height * 3 / 5
        prompt: Translation.tr('Write a message. Enter “%1” for commands.').arg(root.commandPrefix)
        suggestions: root.suggestionList
        onTextChanged: root.suggest(text)
        onAccepted: text => root.handleInput(text)
        onKeyPressed: event => root.handleKey(event)
        attachment: AttachedFileIndicator {
            width: parent.width
            radius: Theme.concentric(root.cardRadius, 8)
            filePath: Ai.pendingFilePath
            onRemove: Ai.attachFile("")
        }
        tools: [
            SPopUpButton {
                opaque: true // It opens over the panel itself
                controlSize: "small"
                height: 24
                buttonStyle: "borderless"
                hugs: true
                width: Math.min(implicitWidth, parent.width - toolChoice.width - parent.spacing)
                title: Translation.tr("Model")
                options: Ai.modelList.map(id => ({ text: Ai.models[id].name, value: id }))
                selection: Ai.currentModelId
                placeholder: Ai.getModel()?.name ?? ""
                onActivated: value => Ai.setModel(value)
                SHelpTag { text: Translation.tr("Model: %1\nTo change it, enter %2model MODEL").arg(Ai.getModel()?.name ?? "").arg(root.commandPrefix) }
            },
            SPopUpButton {
                opaque: true // It opens over the panel itself
                id: toolChoice
                controlSize: "small"
                height: 24
                buttonStyle: "borderless"
                hugs: true
                title: Translation.tr("Tool")
                options: Ai.availableTools.map(tool => ({ text: Ai.toolNames[tool] ?? tool, subtitle: Ai.toolDescriptions[tool] ?? "", value: tool }))
                selection: Ai.currentTool
                onActivated: value => Ai.setTool(value)
                SHelpTag { text: Translation.tr("Tool: %1\nTo change it, enter %2tool TOOL").arg(Ai.currentTool).arg(root.commandPrefix) }
            }
        ]
        shortcuts: [
            { text: root.commandPrefix, action: () => messageInputField.setText(root.commandPrefix) },
            { text: `${root.commandPrefix}clear`, intent: "destructive", action: () => { root.handleInput(`${root.commandPrefix}clear`); messageInputField.text = ""; } },
        ]
    }

    function handleKey(event: var): void {
        if (event.key === Qt.Key_V && event.modifiers & Qt.ControlModifier) {
            if (event.modifiers & Qt.ShiftModifier) { // Always as plain text
                messageInputField.focusText(Quickshell.clipboardText);
                event.accepted = true;
                return;
            }
            const entry = Cliphist.entries[0] ?? "";
            const words = StringUtils.cleanCliphistEntry(entry);
            if (/^\d+\t\[\[.*binary data.*\d+x\d+.*\]\]$/.test(entry)) decodeImageAndAttachProc.handleEntry(entry);
            else if (words.startsWith("file://")) Ai.attachFile(decodeURIComponent(words));
            else return; // Text goes the usual way
            event.accepted = true;
        } else if (event.key === Qt.Key_Escape && Ai.pendingFilePath.length > 0) {
            Ai.attachFile("");
            event.accepted = true;
        }
    }
}
