pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common
import qs.modules.common.functions

/**
 * Pages of the Settings window and the search over them.
 *
 * The search index is read from the page files, so a new setting is found without registering it anywhere. A row is found by
 * its `label`, `title` or `text` if that is a string in quotes or Translation.tr("…") alone on the line, by its `note` and
 * the names of its options, and by the words in a comment inside it:  // search: слова words
 * English and Ukrainian words find it in any language of the interface.
 */
Singleton {
    id: root
    signal opened(string page, string target, string section)
    function open(page: string, target: string, section: string): void {
        root.opened(page, target ?? "", section ?? "");
    }

    readonly property var pages: sources.map(page => Object.assign({}, page, {
        group: Translation.tr(page.group),
        name: Translation.tr(page.name),
        source: page.name
    }))
    readonly property list<var> sources: [ // Names and groups are keys of the translation
        // tile: icon color in the sidebar, see AppleDesign.accents. parts: files with rows that pages share, for the search
        { group: "Network", id: "wifi", name: "Wi‑Fi", icon: "wifi", tile: "blue", file: "WifiConfig", keywords: "вайфай інтернет мережа пароль роутер internet network" },
        { group: "Network", id: "bluetooth", name: "Bluetooth", icon: "bluetooth", tile: "blue", file: "BluetoothConfig", keywords: "блютуз навушники пристрої пара headphones" },
        { group: "Network", id: "vpn", name: "VPN", icon: "vpn_key", tile: "blue", file: "VpnConfig", keywords: "впн wireguard openvpn" },

        { group: "Devices", id: "sound", name: "Sound", icon: "volume_up", tile: "pink", file: "SoundConfig", keywords: "гучність динаміки навушники sound volume audio speaker" },
        { group: "Devices", id: "microphone", name: "Microphone", icon: "mic", tile: "orange", file: "MicrophoneConfig", keywords: "мікрофон вхід запис mic microphone input" },
        { group: "Devices", id: "camera", name: "Camera", icon: "photo_camera", tile: "graphite", file: "CameraConfig", keywords: "вебкамера webcam camera" },
        { group: "Devices", id: "display", name: "Display", icon: "desktop_windows", tile: "blue", file: "DisplayConfig", keywords: "монітор дисплей display monitor screen" },
        { group: "Devices", id: "mouse", name: "Mouse", icon: "mouse", tile: "graphite", file: "MouseConfig", keywords: "мишка курсор вказівник mouse pointer cursor" },
        { group: "Devices", id: "touchpad", name: "Touchpad", icon: "trackpad_input", tile: "graphite", file: "TouchpadConfig", keywords: "трекпад сенсорна панель touchpad trackpad жести" },
        { group: "Devices", id: "keyboard", name: "Keyboard", icon: "keyboard", tile: "graphite", file: "KeyboardConfig", keywords: "клавіші розкладка мова введення keyboard layout" },
        { group: "Devices", id: "power", name: "Power", icon: "battery_android_full", tile: "green", file: "PowerConfig", keywords: "батарея акумулятор сон енергія заряд battery power sleep" },

        { group: "Appearance", id: "design", name: "Design", icon: "palette", tile: "purple", file: "AppleDesignConfig", keywords: "тема вигляд колір appearance theme" },
        { group: "Appearance", id: "controls", name: "Controls", icon: "tune", tile: "pink", file: "ControlsConfig", keywords: "елементи кнопки повзунки кути пружини вигляд рух стиль компоненти controls buttons corners springs look feel style" },
        { group: "Appearance", id: "transparency", name: "Transparency", icon: "blur_on", tile: "blue", file: "TransparencyConfig", keywords: "скло розмиття прозорий transparency opacity glass blur" },
        { group: "Appearance", id: "motion", name: "Animations", icon: "animation", tile: "orange", file: "MotionConfig", keywords: "рух анімація швидкість animation motion speed" },
        { group: "Appearance", id: "wallpaper", name: "Wallpaper", icon: "wallpaper", tile: "green", file: "WallpaperConfig", keywords: "фон тло картинка wallpaper background" },
        { group: "Appearance", id: "widgets", name: "Widgets", icon: "widgets", tile: "yellow", file: "WidgetsConfig", parts: "WidgetsLook ClockDigits ClockHands ClockQuote", keywords: "годинник погода widgets clock weather" },

        { group: "Desktop", id: "menubar", name: "Menu bar", icon: "toolbar", tile: "blue", file: "BarConfig", keywords: "бар панель bar menubar" },
        { group: "Desktop", id: "dock", name: "Dock", icon: "call_to_action", tile: "blue", file: "DockConfig", keywords: "док панель програм dock" },
        { group: "Desktop", id: "sidebars", name: "Sidebars", icon: "side_navigation", tile: "graphite", file: "SidebarsConfig", keywords: "центр керування швидкі перемикачі sidebar control center" },
        { group: "Desktop", id: "windows", name: "Windows and workspaces", icon: "select_window", tile: "purple", file: "WindowsConfig", keywords: "відступи робочі столи простори огляд windows workspaces gaps overview" },
        { group: "Desktop", id: "notifications", name: "Notifications", icon: "notifications", tile: "red", file: "NotificationsConfig", keywords: "повідомлення notifications" },
        { group: "Desktop", id: "lock", name: "Lock screen", icon: "lock", tile: "graphite", file: "LockConfig", parts: "WidgetsLook ClockDigits ClockHands ClockQuote", keywords: "пароль безпека годинник віджети lock screen security clock widgets" },

        { group: "Apps", id: "programs", name: "Installed apps", icon: "deployed_code", tile: "green", file: "ProgramsConfig", keywords: "програми пакунки видалити оновити встановлені installed apps packages uninstall remove update flatpak pacman aur" },
        { group: "Apps", id: "apps", name: "Default apps", icon: "apps", tile: "blue", file: "AppsConfig", keywords: "браузер за замовчуванням default apps browser" },
        { group: "Apps", id: "search", name: "Search", icon: "search", tile: "graphite", file: "SearchConfig", keywords: "лаунчер запуск програм launcher search" },
        { group: "Apps", id: "screenshots", name: "Screen capture", icon: "screenshot_region", tile: "purple", file: "ScreenshotsConfig", keywords: "скріншот запис екрана screenshot recording" },
        { group: "Apps", id: "assistant", name: "AI and services", icon: "neurology", tile: "orange", file: "ServicesConfig", keywords: "штучний інтелект ші асистент сервіси ai gemini chat" },
        { group: "Apps", id: "github", name: "GitHub", icon: "switch_account", tile: "graphite", file: "GitHubConfig", keywords: "гітхаб акаунт git ssh" },

        { group: "System", id: "general", name: "Language & time", icon: "language", tile: "blue", file: "GeneralConfig", keywords: "загальні мова час годинник general language time" },
        { group: "System", id: "storage", name: "Storage", icon: "hard_drive", tile: "graphite", file: "StorageConfig", keywords: "сховище диск пам'ять місце очистити кеш докер storage disk space clean cache docker" },
        { group: "System", id: "advanced", name: "Advanced", icon: "construction", tile: "red", file: "AdvancedConfig", keywords: "розширені advanced" },
        { group: "System", id: "about", name: "About", icon: "info", tile: "graphite", file: "About", keywords: "версія оновлення диск пам'ять about system updates" }
    ]
    function component(page: var): string {
        return `modules/settings/${page.file}.qml`;
    }
    function indexOf(id: string): int {
        return root.pages.findIndex(page => page.id === id);
    }

    // Search

    property list<var> entries: [] // { page, section, label, icon, extra }: texts as in the source, extra is a list of them
    property var ukrainian: ({})
    FileView {
        path: Quickshell.shellPath("translations/uk_UA.json")
        onLoaded: root.ukrainian = JSON.parse(text())
    }
    function inAll(text: string): list<string> { // In every language that can be searched in
        return [...new Set([text, Translation.tr(text), (root.ukrainian[text] ?? text).replace(Translation.translationKeepSuffix, "")])].map(root.normalize);
    }
    readonly property var index: { // Prepared once per language, not for every typed letter
        const pages = {};
        const result = root.pages.map(page => {
            const item = { page: page, section: "", label: page.name, icon: page.icon, isPage: true };
            pages[page.id] = { page: page, around: [...inAll(page.source), normalize(page.keywords)].join(" ") };
            return { item: item, main: inAll(page.source), extra: normalize(page.keywords), around: "", bonus: 5 };
        });
        for (const entry of root.entries) {
            const place = pages[entry.page];
            result.push({
                item: { page: place.page, section: Translation.tr(entry.section), label: Translation.tr(entry.label), icon: entry.icon },
                main: inAll(entry.label),
                extra: entry.extra.map(text => inAll(text).join(" ")).join(" "),
                around: [...inAll(entry.section), place.around].join(" "),
                bonus: 0
            });
        }
        return result;
    }

    function normalize(text: string): string {
        return text.toLowerCase().replace(/[’ʼ'`]/g, "").replace(/ґ/g, "г").replace(/‑/g, "-").replace(/[«»"“”.,:;()…]/g, " ").replace(/\s+/g, " ").trim();
    }
    // The same keys in the other layout: "vbif" is "миша" typed in English
    readonly property var otherLayout: {
        const en = "qwertyuiop[]asdfghjkl;'zxcvbnm,.", uk = "йцукенгшщзхїфівапролджєячсмитьбю";
        const map = {};
        for (let i = 0; i < en.length; i++) {
            map[en[i]] = uk[i];
            map[uk[i]] = en[i];
        }
        return map;
    }

    function strings(line: string): list<string> { // Text in quotes, without the ${...} parts of templates
        const found = line.match(/"(?:[^"\\]|\\.)*"|`[^`]*`/g) ?? [];
        return found.map(s => root.unquote(s.slice(1, -1).replace(/\$\{[^}]*\}/g, " ")));
    }
    function unquote(text: string): string {
        return text.replace(/\\n/g, "\n").replace(/\\(.)/g, "$1");
    }
    function parsePage(page: var, source: string): list<var> {
        const plainText = ["StyledText", "SText", "SettingsNote", "StyledToolTip", "SHelpTag", "MaterialSymbol", "SContentUnavailable", "SSpinner", "SettingsWait", "Process", "KeyboardKey"];
        const result = [], stack = []; // Components we are inside of: { type, row }
        let section = "";
        const add = (label, icon) => {
            const row = { page: page.id, section: section, label: root.unquote(label), icon: icon, extra: [] };
            result.push(row);
            return row;
        };
        const nearestRow = () => {
            for (let i = stack.length - 1; i >= 0; i--) if (stack[i].row) return stack[i].row;
            return null;
        };
        for (const line of source.split("\n")) {
            const code = line.trim();
            const comment = code.match(/\/\/ search:\s*(.+)$/);
            if (comment) {
                const top = stack[stack.length - 1];
                if (top?.row) top.row.extra.push(comment[1]);
                else if (top) top.words = [...(top.words ?? []), comment[1]];
                continue;
            }
            if (code.startsWith("//")) continue;
            const inner = stack[stack.length - 1];
            const inline = code.match(/^\{.*\b(?:label|title): (?:Translation\.tr\()?"((?:[^"\\]|\\.)+)".*\}/); // Row of a model
            const name = code.match(/^(?:label|title|text|buttonText|mainText): (?:Translation\.tr\()?"((?:[^"\\]|\\.)+)"\)?$/);
            const icon = code.match(/^(?:icon|buttonIcon|materialIcon): "([a-z0-9_]+)"/);
            if (inline) {
                const row = add(inline[1], code.match(/icon: "([a-z0-9_]+)"/)?.[1] ?? "");
                row.extra.push(...root.strings(code));
            } else if (name && inner && !plainText.includes(inner.type)) {
                if (inner.type === "ContentSection") {
                    section = root.unquote(name[1]);
                } else if (!inner.row) {
                    inner.row = add(name[1], inner.icon ?? "");
                    inner.row.extra.push(...(inner.words ?? []));
                }
            } else if (icon && inner) {
                inner.icon = icon[1];
                if (inner.row) inner.row.icon = icon[1];
            } else if (/\bdisplayName: (?:Translation\.tr\()?"/.test(code)) {
                const row = nearestRow();
                if (row) row.extra.push(...(code.match(/displayName: (?:Translation\.tr\()?"(?:[^"\\]|\\.)*"/g) ?? []).map(s => root.strings(s)[0]));
            } else if (/^(?:note|hint|tooltip): /.test(code)) {
                if (inner?.row) inner.row.extra.push(...root.strings(code));
                else if (inner) inner.words = [...(inner.words ?? []), ...root.strings(code)];
            }
            // Strings may hold braces, code outside of them opens and closes blocks
            const bare = code.replace(/"(?:[^"\\]|\\.)*"|`[^`]*`|\/(?:[^\/\\\s]|\\.)+\/[gimu]*/g, "").replace(/\/\/.*$/, "");
            const type = bare.match(/([A-Z]\w*)\s*\{$/)?.[1] ?? "";
            for (const c of bare) {
                if (c === "{") stack.push({ type: type });
                else if (c === "}") stack.pop();
            }
            if (type === "ContentSection") section = "";
        }
        return result;
    }

    function find(query: string): list<var> {
        const typed = root.normalize(query);
        if (!typed) return [];
        const found = match(typed);
        if (found.length > 0) return found;
        const inOtherLayout = match(root.normalize(query.toLowerCase().split("").map(c => root.otherLayout[c] ?? c).join("")));
        if (inOtherLayout.length > 0 || !Config.options.search.sloppy) return inOtherLayout;
        // By the name of the setting, then also by its note and keywords
        const byName = Levendist.search(root.index, query, row => row.main.join(" "));
        const misspelled = byName.length > 0 ? byName : Levendist.search(root.index, query, row => [...row.main, row.extra].join(" "));
        return misspelled.slice(0, 40).map(row => row.item);
    }
    // How well a word fits a text: starts it, starts a word of it, is inside of a word
    function fit(text: string, word: string): real {
        const at = text.indexOf(word);
        if (at < 0) return 0;
        if (at === 0) return 3;
        return text.includes(" " + word) || text.includes("-" + word) ? 2 : word.length > 2 ? 1 : 0;
    }
    // Endings change: "мишки" also has to find "мишка", "shadows" "shadow"
    function stem(word: string): string {
        if (word.length >= 5 && /[a-z]s$/.test(word)) return word.slice(0, -1);
        return word.length >= 5 && /[а-яіїє]$/.test(word) ? word.slice(0, word.length >= 8 ? -2 : -1) : word;
    }
    function match(typed: string): list<var> {
        const words = typed.split(" ").map(word => stem(word));
        const result = [];
        const best = (texts, word) => Math.max(...texts.map(text => fit(text, word)));
        for (const { item, main, extra, around, bonus } of root.index) {
            let score = bonus + (main.includes(typed) ? 20 : main.some(text => text.startsWith(typed)) ? 8 : 0);
            let own = false; // At least one word has to be about the item itself, not about its page
            const fits = words.every(word => {
                const inMain = best(main, word), inExtra = fit(extra, word), inAround = fit(around, word);
                score += inMain ? inMain * 4 : inExtra ? inExtra * 1.5 : inAround * 0.5;
                own = own || inMain > 0 || inExtra > 0;
                return inMain || inExtra || inAround;
            });
            if (fits && own) result.push({ score: score, item: item });
        }
        return result.sort((a, b) => b.score - a.score).slice(0, 40).map(r => r.item);
    }

    Process {
        running: true
        command: ["bash", "-c", 'cd "$0" && for page; do set -- $page; printf "\\x1e%s\\n" "$1"; for f; do cat "$f.qml" 2>/dev/null; done; done', Quickshell.shellPath("modules/settings"), ...root.pages.map(page => `${page.file} ${page.parts ?? ""}`)]
        stdout: StdioCollector {
            onStreamFinished: {
                const result = [];
                for (const chunk of text.split("\x1e").slice(1)) {
                    const end = chunk.indexOf("\n");
                    result.push(...root.parsePage(root.pages.find(page => page.file === chunk.slice(0, end)), chunk.slice(end + 1)));
                }
                root.entries = result;
            }
        }
    }
}
