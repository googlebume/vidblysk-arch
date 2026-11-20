pragma Singleton

import qs.modules.common
import qs.modules.common.functions
import QtQuick
import Quickshell
import Quickshell.Io

/**
 * - Eases fuzzy searching for applications by name
 * - Guesses icon name for window class name
 * - Knows which apps the user installed and puts them first
 */
Singleton {
    id: root
    property bool sloppySearch: Config.options?.search.sloppy ?? false
    property var substitutions: ({
        "code-url-handler": "visual-studio-code",
        "Code": "visual-studio-code",
        "gnome-tweaks": "org.gnome.tweaks",
        "pavucontrol-qt": "pavucontrol",
        "wps": "wps-office2019-kprometheus",
        "wpsoffice": "wps-office2019-kprometheus",
        "footclient": "foot",
    })
    property var regexSubstitutions: [
        {
            "regex": /^steam_app_(\d+)$/,
            "replace": "steam_icon_$1"
        },
        {
            "regex": /Minecraft.*/,
            "replace": "minecraft"
        },
        {
            "regex": /.*polkit.*/,
            "replace": "system-lock-screen"
        },
        {
            "regex": /gcr.prompter/,
            "replace": "system-lock-screen"
        }
    ]

    // Deduped list to fix double icons
    // Any new file in the home folder makes Quickshell scan the apps again, and it reports every entry it takes out and
    // puts back. So this follows once after a scan, not each time: use it instead of DesktopEntries.applications in bindings
    property list<DesktopEntry> list: []
    function updateList(): void {
        const byId = new Map();
        for (const app of DesktopEntries.applications.values)
            if (!byId.has(app.id)) byId.set(app.id, app);
        const next = [...byId.values()];
        // An app with an entry in the home folder and in the system one gets a new object at every scan and the old one dies,
        // so the list has to follow. But the apps are the same, and asking pacman about all of them is not cheap
        const text = next.map(app => [app.id, app.name, app.icon, ...app.categories].join("\t")).join("\n");
        if (text === listText && next.every((app, i) => app === root.list[i])) return;
        root.list = next;
        if (text === listText) return;
        listText = text;
        userAppsDelay.restart();
    }
    property string listText: ""
    Connections {
        target: DesktopEntries.applications
        function onValuesChanged() { Qt.callLater(root.updateList); }
    }
    
    // Groups of the apps the user installed by id, 0 comes first. The rest came with the system
    property var userApps: ({})
    // The user's apps first, alphabetical within a group
    readonly property var sorted: {
        const group = app => root.userApps[app.id] ?? 9;
        return Array.from(root.list).sort((a, b) => group(a) - group(b) || a.name.localeCompare(b.name));
    }

    Component.onCompleted: updateList()

    // Installing a package changes the list several times in a row
    Timer {
        id: userAppsDelay
        interval: 500
        onTriggered: {
            if (userAppsProc.running) restart();
            else userAppsProc.running = true;
            const names = [...new Set(root.list.map(root.iconOf).filter(name => !name.startsWith("/")))];
            const command = ["python3", "-B", FileUtils.trimFileProtocol(`${Directories.scriptPath}/icon_files.py`), `${root.iconFileSize}`, ...names];
            if (JSON.stringify(command) !== JSON.stringify([...iconFilesProc.command])) iconFilesProc.exec(command); // A scan mostly finds the same apps
        }
    }

    Process {
        id: userAppsProc
        command: ["python3", "-B", FileUtils.trimFileProtocol(`${Directories.scriptPath}/user_apps.py`)]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.userApps = JSON.parse(text);
                } catch (e) {
                    console.warn("[AppSearch] Could not tell the user's apps apart:", e);
                }
            }
        }
    }

    // Files of the app icons by name, null until they are known. An icon of the theme stays in memory with its whole parsed
    // SVG, 92 of them took 13 MB more than the same icons from files. And files can be read in another thread
    property var iconFiles: null
    readonly property int iconFileSize: 96 * Math.max(1, ...Quickshell.screens.map(screen => screen.devicePixelRatio)) // The biggest in LaunchpadApp.qml
    function iconOf(entry: DesktopEntry): string {
        return guessIcon(entry.icon || entry.id);
    }
    Process {
        id: iconFilesProc
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.iconFiles = JSON.parse(text);
                } catch (e) {
                    console.warn("[AppSearch] No icon files:", e);
                    root.iconFiles = {};
                }
            }
        }
    }

    readonly property var preppedNames: list.map(a => ({
        name: Fuzzy.prepare(`${a.name} `),
        entry: a
    }))

    readonly property var preppedIcons: list.map(a => ({
        name: Fuzzy.prepare(`${a.icon} `),
        entry: a
    }))

    function fuzzyQuery(search: string): var { // Idk why list<DesktopEntry> doesn't work
        const fuzzy = Fuzzy.go(search, preppedNames, {
            all: true,
            key: "name"
        }).map(r => r.obj.entry);
        if (!root.sloppySearch) return fuzzy;
        // The id too: "gimp" is GNU Image Manipulation Program. Then abbreviations
        const words = Levendist.search(root.list, search, app => `${app.name} ${getReverseDomainNameAppName(app.id)}`);
        return [...new Set([...words, ...fuzzy])];
    }

    function iconExists(iconName) {
        if (!iconName || iconName.length == 0) return false;
        return (Quickshell.iconPath(iconName, true).length > 0) 
            && !iconName.includes("image-missing");
    }

    function getReverseDomainNameAppName(str) {
        return str.split('.').slice(-1)[0]
    }

    function getKebabNormalizedAppName(str) {
        return str.toLowerCase().replace(/\s+/g, "-");
    }

    function getUndescoreToKebabAppName(str) {
        return str.toLowerCase().replace(/_/g, "-");
    }

    function guessIcon(str) {
        if (!str || str.length == 0) return "image-missing";

        // Quickshell's desktop entry lookup
        const entry = DesktopEntries.byId(str);
        if (entry) return entry.icon;

        // Normal substitutions
        if (substitutions[str]) return substitutions[str];
        if (substitutions[str.toLowerCase()]) return substitutions[str.toLowerCase()];

        // Regex substitutions
        for (let i = 0; i < regexSubstitutions.length; i++) {
            const substitution = regexSubstitutions[i];
            const replacedName = str.replace(
                substitution.regex,
                substitution.replace,
            );
            if (replacedName != str) return replacedName;
        }

        // Icon exists -> return as is
        if (iconExists(str)) return str;


        // Simple guesses
        const lowercased = str.toLowerCase();
        if (iconExists(lowercased)) return lowercased;

        const reverseDomainNameAppName = getReverseDomainNameAppName(str);
        if (iconExists(reverseDomainNameAppName)) return reverseDomainNameAppName;

        const lowercasedDomainNameAppName = reverseDomainNameAppName.toLowerCase();
        if (iconExists(lowercasedDomainNameAppName)) return lowercasedDomainNameAppName;

        const kebabNormalizedGuess = getKebabNormalizedAppName(str);
        if (iconExists(kebabNormalizedGuess)) return kebabNormalizedGuess;

        const undescoreToKebabGuess = getUndescoreToKebabAppName(str);
        if (iconExists(undescoreToKebabGuess)) return undescoreToKebabGuess;

        // Search in desktop entries
        const iconSearchResults = Fuzzy.go(str, preppedIcons, {
            all: true,
            key: "name"
        }).map(r => {
            return r.obj.entry
        });
        if (iconSearchResults.length > 0) {
            const guess = iconSearchResults[0].icon
            if (iconExists(guess)) return guess;
        }

        const nameSearchResults = root.fuzzyQuery(str);
        if (nameSearchResults.length > 0) {
            const guess = nameSearchResults[0].icon
            if (iconExists(guess)) return guess;
        }

        // Quickshell's desktop entry lookup
        const heuristicEntry = DesktopEntries.heuristicLookup(str);
        if (heuristicEntry) return heuristicEntry.icon;

        // Give up
        return "application-x-executable";
    }
}
