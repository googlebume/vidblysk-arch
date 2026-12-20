pragma ComponentBehavior: Bound
import qs.kit
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import qs.modules.ii.sidebarLeft.aiChat
import qs.modules.ii.sidebarLeft.translator
import QtQuick
import Quickshell
import Quickshell.Io

/**
 * Translator widget with the `trans` commandline tool.
 */
FocusScope {
    id: root
    property real cardRadius: Theme.radius.card

    // Sizes
    property real padding: 4

    // Widgets
    property var inputField: inputCanvas.inputTextArea

    // Widget variables
    property string translatedText: ""
    property list<string> languages: []

    // Options
    property string targetLanguage: Config.options.language.translator.targetLanguage
    property string sourceLanguage: Config.options.language.translator.sourceLanguage

    Timer {
        id: translateTimer
        interval: Config.options.sidebar.translator.delay
        repeat: false
        onTriggered: () => {
            if (root.inputField.text.trim().length > 0) {
                translateProc.running = false;
                translateProc.buffer = ""; // Clear the buffer
                translateProc.running = true; // Restart the process
            } else {
                root.translatedText = "";
            }
        }
    }

    Process {
        id: translateProc
        command: ["bash", "-c", `trans -brief -no-bidi`
            + ` -source '${StringUtils.shellSingleQuoteEscape(root.sourceLanguage)}'`
            + ` -target '${StringUtils.shellSingleQuoteEscape(root.targetLanguage)}'`
            + ` '${StringUtils.shellSingleQuoteEscape(root.inputField.text.trim())}'`]
        property string buffer: ""
        stdout: SplitParser {
            onRead: data => {
                translateProc.buffer += data + "\n";
            }
        }
        onExited: (exitCode, exitStatus) => {
            // With -brief mode, we get output with no metadata
            root.translatedText = translateProc.buffer.trim();
        }
    }

    Process {
        id: getLanguagesProc
        command: ["trans", "-list-languages", "-no-bidi"]
        property list<string> bufferList: ["auto"]
        running: true
        stdout: SplitParser {
            onRead: data => {
                getLanguagesProc.bufferList.push(data.trim());
            }
        }
        onExited: (exitCode, exitStatus) => {
            // Ensure "auto" is always the first language
            let langs = getLanguagesProc.bufferList
                .filter(lang => lang.trim().length > 0 && lang !== "auto" && lang !== "Russian")
                .sort((a, b) => a.localeCompare(b));
            langs.unshift("auto");
            root.languages = langs;
            getLanguagesProc.bufferList = []; // Clear the buffer
        }
    }

    component Action: SButton {
        width: 28
        height: 28
        buttonStyle: "borderless"
        borderShape: "circle"
        SHelpTag { text: parent?.label ?? "" }
    }

    component LanguagePicker: SComboBox { // Letters find the language, there are more than a hundred
        id: picker
        required property string language
        signal picked(string language)
        x: 4 // Room for the focus ring
        width: 190
        title: Translation.tr("Select a language")
        text: language
        options: [...root.languages]
        ownValues: false
        onSubmitted: finish()
        onChosen: finish()
        onActiveFocusChanged: activeFocus ? Qt.callLater(input.selectAll) : finish()
        function finish(): void { // Only a language from the list
            if (selection >= 0 && text !== language) {
                picked(text);
                translateTimer.restart();
            }
            text = Qt.binding(() => language);
        }
    }

    StyledFlickable {
        anchors { left: parent.left; right: parent.right; top: parent.top; bottom: source.top; margins: root.padding; bottomMargin: 10 }
        contentHeight: result.height
        clip: true
        Column {
            id: result
            width: parent.width
            spacing: 8
            LanguagePicker {
                language: root.targetLanguage
                onPicked: language => {
                    root.targetLanguage = language;
                    Config.options.language.translator.targetLanguage = language;
                }
            }
            TextCanvas {
                id: outputCanvas
                width: parent.width
                radius: root.cardRadius
                isInput: false
                placeholderText: Translation.tr("The translation appears here")
                text: root.translatedText.trim().length > 0 ? root.translatedText : ""
                CopyControlButton { width: 28; height: 28; controlSize: "regular"; value: outputCanvas.displayedText }
                Action {
                    icon: "travel_explore"
                    label: Translation.tr("Search the web")
                    enabled: outputCanvas.displayedText.trim().length > 0
                    onTriggered: Qt.openUrlExternally(Config.options.search.engineBaseUrl + outputCanvas.displayedText + Config.options.search.excludedSites.map(site => ` -site:${site}`).join(""))
                }
            }
        }
    }
    Column {
        id: source
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: root.padding }
        spacing: 8
        LanguagePicker {
            language: root.sourceLanguage
            onPicked: language => {
                root.sourceLanguage = language;
                Config.options.language.translator.sourceLanguage = language;
            }
        }
        TextCanvas {
            id: inputCanvas
            width: parent.width
            height: implicitHeight
            radius: root.cardRadius
            focus: true
            isInput: true
            placeholderText: Translation.tr("Enter the text to translate")
            onInputTextChanged: translateTimer.restart()
            Action { icon: "content_paste"; label: Translation.tr("Paste"); onTriggered: root.inputField.text = Quickshell.clipboardText }
            Action { icon: "close"; intent: "destructive"; label: Translation.tr("Clear"); enabled: inputCanvas.displayedText.length > 0; onTriggered: root.inputField.text = "" }
        }
    }
}
