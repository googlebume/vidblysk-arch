pragma ComponentBehavior: Bound
import QtQuick
import qs.services
import qs.modules.common
import qs.modules.common.widgets

ContentPage {
    id: page
    forceWidth: true
    readonly property var search: Config.options.search

    ContentSection {
        icon: "manage_search"
        title: Translation.tr("Everywhere")

        SettingsOption {
            // search: алгоритм нечіткий fuzzy levenshtein typos sloppy розкладка layout прощати одруки forgive typos
            icon: "spellcheck"
            label: Translation.tr("Find words with errors")
            note: Translation.tr("For all searches of the shell: apps, settings, clipboard, emoji and wallpapers. It also finds words that you type in the wrong layout. For example, “ізщешан” finds Spotify.")
            value: page.search.sloppy
            onEdited: newValue => page.search.sloppy = newValue
        }
    }

    ContentSection {
        icon: "search"
        title: Translation.tr("App search")

        SettingsOption {
            // search: команди дії калькулятор термінал actions suggestions
            icon: "bolt"
            label: Translation.tr("Show actions without a symbol")
            note: Translation.tr("Calculations, terminal commands and web search appear below the apps")
            value: page.search.prefix.showDefaultActionsWithoutPrefix
            onEdited: newValue => page.search.prefix.showDefaultActionsWithoutPrefix = newValue
        }
    }

    ContentSection {
        icon: "travel_explore"
        title: Translation.tr("Web search")

        SettingsPicker {
            // search: гугл веб сайт search engine web
            id: engine
            property bool own: false // Chosen, but its address is not typed in yet
            readonly property var known: [
                { displayName: "Google", value: "https://www.google.com/search?q=" },
                { displayName: "DuckDuckGo", value: "https://duckduckgo.com/?q=" },
                { displayName: "Bing", value: "https://www.bing.com/search?q=" },
                { displayName: "Brave Search", value: "https://search.brave.com/search?q=" },
                { displayName: "Startpage", value: "https://www.startpage.com/do/search?q=" },
                { displayName: "Ecosia", value: "https://www.ecosia.org/search?q=" },
                { displayName: "Kagi", value: "https://kagi.com/search?q=" }
            ]
            title: Translation.tr("Search engine")
            options: [...known, { displayName: Translation.tr("Other…"), value: "own" }]
            currentValue: !own && known.some(option => option.value === page.search.engineBaseUrl) ? page.search.engineBaseUrl : "own"
            onSelected: newValue => {
                own = newValue === "own";
                if (!own) page.search.engineBaseUrl = newValue;
            }
        }
        SettingsField {
            // search: url посилання власна custom
            shown: engine.currentValue === "own"
            title: Translation.tr("Search address")
            wide: true
            prompt: "https://example.com/search?q="
            hint: Translation.tr("The address of the results page. The shell adds the query at the end.")
            value: page.search.engineBaseUrl
            check: text => /^https?:\/\/[^\s\/]+\S*$/.test(text) ? "" : Translation.tr("The address must start with https:// and must not contain spaces")
            onEdited: newValue => page.search.engineBaseUrl = newValue
        }
        SettingsField {
            // search: виключити заблокувати quora facebook exclude block
            title: Translation.tr("Hide websites")
            wide: true
            prompt: "quora.com, facebook.com"
            hint: Translation.tr("Results from these sites do not appear. Put commas between the addresses.")
            value: page.search.excludedSites.join(", ")
            readonly property var parse: text => text.split(/[\s,;]+/).map(site => site.replace(/^https?:\/\//, "").replace(/\/.*$/, "")).filter(site => site)
            check: text => parse(text).every(site => /^[^\s"'&#?]+\.[^\s"'&#?]+$/.test(site)) ? "" : Translation.tr("Enter the addresses with commas between them, for example quora.com")
            onEdited: newValue => page.search.excludedSites = parse(newValue)
        }
    }

    component PrefixField: SettingsField {
        required property string key
        value: page.search.prefix[key]
        // The search cuts exactly one character off when it switches between modes
        check: text => {
            if (!/^[^\s\d]$/.test(text) || text.toLowerCase() !== text.toUpperCase()) return Translation.tr("Enter one symbol. Do not use a letter or a digit.");
            const others = ["app", "clipboard", "emojis", "math", "shellCommand", "webSearch", "action"].filter(other => other !== key);
            return others.some(other => page.search.prefix[other] === text) ? Translation.tr("A different search uses this symbol") : "";
        }
        onEdited: newValue => page.search.prefix[key] = newValue
    }
    ContentSection {
        icon: "keyboard_command_key"
        title: Translation.tr("Symbol at the start of a query")

        PrefixField {
            // search: префікс prefix apps
            title: Translation.tr("Apps only")
            key: "app"
        }
        PrefixField {
            // search: префікс буфер скопійоване prefix clipboard history
            title: Translation.tr("Clipboard history")
            key: "clipboard"
        }
        PrefixField {
            // search: префікс смайли смайлики prefix emoji
            title: Translation.tr("Emoji")
            key: "emojis"
        }
        PrefixField {
            // search: префікс калькулятор математика prefix calculator math
            title: Translation.tr("Calculation")
            key: "math"
        }
        PrefixField {
            // search: префікс google веб prefix web search
            title: Translation.tr("Web search")
            key: "webSearch"
        }
        PrefixField {
            // search: префікс термінал prefix shell command terminal
            title: Translation.tr("Terminal command")
            key: "shellCommand"
        }
        PrefixField {
            // search: префікс дії prefix action todo dark light
            title: Translation.tr("Shell action")
            hint: Translation.tr("For example, /dark turns on the dark theme and /todo adds a task")
            key: "action"
        }
    }
}
