pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.kit

ContentPage {
    id: page
    forceWidth: true

    ContentSection {
        icon: "neurology"
        title: Translation.tr("AI assistant")

        SettingsChoice {
            // search: штучний інтелект чат gemini ollama local policy
            title: Translation.tr("Assistant in the left sidebar")
            note: Translation.tr("“Local only” uses models on this computer (Ollama). It does not send data to the internet.")
            currentValue: Config.options.policies.ai
            onSelected: newValue => Config.options.policies.ai = newValue
            options: [
                { displayName: Translation.tr("Off"), value: 0 },
                { displayName: Translation.tr("On"), value: 1 },
                { displayName: Translation.tr("Local only"), value: 2 }
            ]
        }
        ColumnLayout {
            Layout.fillWidth: true
            id: promptRow
            readonly property Reveal reveal: Reveal { row: promptRow; shown: Config.options.policies.ai !== 0 }
            spacing: 6
            ContentSubsection {
                // search: системний промпт характер стиль відповідей system prompt instructions
                title: Translation.tr("Instructions for the assistant")
                note: Translation.tr("The assistant gets them before each chat. {DISTRO}, {DATETIME} and {WINDOWCLASS} become the system, the time and the active app.")
            }
            STextEditor {
                id: promptArea
                Layout.fillWidth: true
                Layout.preferredHeight: 200
                Layout.leftMargin: 8
                Layout.rightMargin: 8
                title: Translation.tr("Instructions for the assistant")
                prompt: Translation.tr("For example: give short answers")
                readonly property string saved: Config.options.ai.systemPrompt
                property bool typed: false
                property string draft // While everything is being destroyed, `text` can already be empty
                onSavedChanged: if (!typed) text = saved
                onEdited: {
                    if (!activeFocus) return;
                    typed = true;
                    draft = text;
                }
                function commit(): void {
                    if (!typed) return;
                    typed = false;
                    Config.options.ai.systemPrompt = draft;
                }
                Component.onCompleted: text = saved
                Component.onDestruction: commit() // The page or the window closes while typing
                Connections { // The editor has an own onActiveFocusChanged
                    target: promptArea
                    function onActiveFocusChanged() { if (!promptArea.activeFocus) promptArea.commit(); }
                }
            }
        }
    }

    ContentSection {
        icon: "translate"
        title: Translation.tr("Translator")

        Process {
            running: true
            command: ["trans", "-list-languages", "-no-bidi"]
            stdout: StdioCollector {
                onStreamFinished: page.languages = text.split("\n").map(name => name.trim()).filter(name => name && name !== "Russian")
            }
        }
        SettingsPicker {
            // search: мова перекладу цільова translator target language
            title: Translation.tr("Translate to")
            enabled: page.languages.length > 0
            note: enabled ? "" : Translation.tr("Cannot find translate-shell")
            options: page.languageOptions(Translation.tr("System language"), currentValue)
            currentValue: Config.options.language.translator.targetLanguage
            onSelected: newValue => Config.options.language.translator.targetLanguage = newValue
        }
        SettingsPicker {
            // search: мова оригіналу вихідна translator source language
            title: Translation.tr("Translate from")
            enabled: page.languages.length > 0
            options: page.languageOptions(Translation.tr("Find automatically"), currentValue)
            currentValue: Config.options.language.translator.sourceLanguage
            onSelected: newValue => Config.options.language.translator.sourceLanguage = newValue
        }
    }
    property list<string> languages: []
    function languageOptions(automatic: string, current: string): list<var> {
        const first = ["Українська", "English", "Polski", "Deutsch"].filter(name => page.languages.includes(name));
        const names = [...first, ...page.languages.filter(name => !first.includes(name))];
        if (current !== "auto" && !names.includes(current)) names.unshift(current);
        return [{ displayName: automatic, value: "auto" }, ...names.map(name => ({ displayName: name, value: name }))];
    }

    ContentSection {
        icon: "music_cast"
        title: Translation.tr("Music recognition")

        SettingsSlider {
            // search: шазам пісня тривалість shazam songrec timeout слухати listen
            icon: "timer_off"
            label: Translation.tr("Maximum time to listen")
            from: 10
            to: 100
            stepSize: 2
            format: v => Translation.tr("%1 s").arg(Math.round(v))
            value: Config.options.musicRecognition.timeout
            onCommitted: newValue => Config.options.musicRecognition.timeout = newValue
        }
        SettingsSlider {
            // search: шазам пісня інтервал shazam songrec interval впізнати кожні recognize every
            icon: "av_timer"
            label: Translation.tr("Time between attempts")
            from: 2
            to: 10
            stepSize: 1
            format: v => Translation.tr("%1 s").arg(Math.round(v))
            value: Config.options.musicRecognition.interval
            onCommitted: newValue => Config.options.musicRecognition.interval = newValue
        }
    }

    ContentSection {
        icon: "image_search"
        title: Translation.tr("Images from the internet")

        SettingsChoice {
            // search: booru weeb anime картинки шпалери konachan
            title: Translation.tr("Anime images")
            note: Translation.tr("Adds a tab to the left sidebar for images from booru sites. It also adds buttons for random anime wallpapers. “Hidden” removes the buttons and the tab name. You can still swipe to the tab.")
            currentValue: Config.options.policies.weeb
            onSelected: newValue => Config.options.policies.weeb = newValue
            options: [
                { displayName: Translation.tr("Off"), value: 0 },
                { displayName: Translation.tr("Hidden"), value: 2 },
                { displayName: Translation.tr("On"), value: 1 }
            ]
        }
        SettingsField {
            // search: юзер агент user agent браузер networking
            title: Translation.tr("User agent")
            wide: true
            hint: Translation.tr("The name that the shell gives when it downloads images and website icons. Some sites do not accept unknown apps.")
            value: Config.options.networking.userAgent
            check: text => /[\r\n]/.test(text) ? Translation.tr("Enter only one line") : ""
            onEdited: newValue => Config.options.networking.userAgent = newValue
        }
    }
}
