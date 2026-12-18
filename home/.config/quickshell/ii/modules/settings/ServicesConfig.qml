pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell.Io
import qs.services
import qs.modules.common
import qs.modules.common.widgets

ContentPage {
    id: page
    forceWidth: true

    ContentSection {
        icon: "neurology"
        title: Translation.tr("AI assistant")

        SettingsChoice {
            // search: штучний інтелект чат gemini ollama local policy
            title: Translation.tr("Assistant in the left sidebar")
            note: Translation.tr("“Local only” works just with models on this computer (Ollama) and sends nothing to the internet")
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
            enabled: Config.options.policies.ai !== 0
            spacing: 6
            ContentSubsection {
                // search: системний промпт характер стиль відповідей system prompt instructions
                title: Translation.tr("Instructions for the assistant")
                note: Translation.tr("It gets them before every conversation. {DISTRO}, {DATETIME} and {WINDOWCLASS} are replaced with the system, the time and the active app.")
            }
            ScrollView {
                Layout.fillWidth: true
                Layout.preferredHeight: 200
                implicitWidth: 200 // Otherwise it follows the text, which wraps to this width
                Layout.leftMargin: 8
                Layout.rightMargin: 8
                opacity: enabled ? 1 : 0.4
                MaterialTextArea {
                    id: promptArea
                    showLabel: false
                    placeholderText: Translation.tr("For example: keep answers short")
                    Accessible.name: Translation.tr("Instructions for the assistant")
                    readonly property string saved: Config.options.ai.systemPrompt
                    property bool edited: false
                    property string draft // While everything is being destroyed, `text` can already be empty
                    onSavedChanged: if (!edited) text = saved
                    onTextChanged: {
                        if (!activeFocus) return;
                        edited = true;
                        draft = text;
                    }
                    function commit() {
                        if (!edited) return;
                        edited = false;
                        Config.options.ai.systemPrompt = draft;
                    }
                    onActiveFocusChanged: if (!activeFocus) commit()
                    Component.onCompleted: text = saved
                    Component.onDestruction: commit() // The page or the window closes while typing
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
            note: enabled ? "" : Translation.tr("translate-shell is not installed")
            options: page.languageOptions(Translation.tr("System language"), currentValue)
            currentValue: Config.options.language.translator.targetLanguage
            onSelected: newValue => Config.options.language.translator.targetLanguage = newValue
        }
        SettingsPicker {
            // search: мова оригіналу вихідна translator source language
            title: Translation.tr("Translate from")
            enabled: page.languages.length > 0
            options: page.languageOptions(Translation.tr("Detect automatically"), currentValue)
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
            // search: шазам пісня тривалість shazam songrec timeout
            icon: "timer_off"
            label: Translation.tr("Listen for up to")
            from: 10
            to: 100
            stepSize: 2
            format: v => Translation.tr("%1 s").arg(Math.round(v))
            value: Config.options.musicRecognition.timeout
            onCommitted: newValue => Config.options.musicRecognition.timeout = newValue
        }
        SettingsSlider {
            // search: шазам пісня інтервал shazam songrec interval
            icon: "av_timer"
            label: Translation.tr("Try to recognize every")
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
            note: Translation.tr("A tab in the left sidebar that searches booru sites, and buttons for random anime wallpapers. “Hidden” removes the buttons and the tab name, but you can still swipe to the tab.")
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
            hint: Translation.tr("How the shell introduces itself when it downloads images and website icons. Some sites refuse unknown apps.")
            value: Config.options.networking.userAgent
            check: text => /[\r\n]/.test(text) ? Translation.tr("It must be a single line") : ""
            onEdited: newValue => Config.options.networking.userAgent = newValue
        }
    }
}
