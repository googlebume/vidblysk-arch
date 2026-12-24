pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import qs.modules.common.functions

Singleton {
    id: root
    property string filePath: Directories.shellConfigPath
    property alias options: configOptionsJsonAdapter
    property bool ready: false
    property int readWriteDelay: 16 // milliseconds. At most one read and one write in this time, also while a slider moves
    property bool blockWrites: false

    function setNestedValue(nestedKey, value) {
        let keys = nestedKey.split(".");
        let obj = root.options;
        let parents = [obj];

        // Traverse and collect parent objects
        for (let i = 0; i < keys.length - 1; ++i) {
            if (!obj[keys[i]] || typeof obj[keys[i]] !== "object") {
                obj[keys[i]] = {};
            }
            obj = obj[keys[i]];
            parents.push(obj);
        }

        // Convert value to correct type using JSON.parse when safe
        let convertedValue = value;
        if (typeof value === "string") {
            let trimmed = value.trim();
            if (trimmed === "true" || trimmed === "false" || !isNaN(Number(trimmed))) {
                try {
                    convertedValue = JSON.parse(trimmed);
                } catch (e) {
                    convertedValue = value;
                }
            }
        }

        obj[keys[keys.length - 1]] = convertedValue;
    }

    Timer {
        id: fileReloadTimer
        interval: root.readWriteDelay
        repeat: false
        onTriggered: {
            if (fileWriteTimer.running) return ownWrites.missed = true; // The values here are newer than the file. Read after the write
            configFileView.reload()
            configFileView.waitForJob() // A value set during the reading would be lost
        }
    }

    Timer {
        id: fileWriteTimer
        interval: root.readWriteDelay
        repeat: false
        onTriggered: {
            ownWrites.restart()
            configFileView.writeAdapter()
        }
    }

    // While this process keeps writing, the file is always a step behind its own values: don't read them back
    Timer {
        id: ownWrites
        property bool missed: false
        interval: 300
        onTriggered: {
            if (missed && !fileWriteTimer.running) fileReloadTimer.start();
            missed = false;
        }
    }

    FileView {
        id: configFileView
        path: root.filePath
        watchChanges: true
        blockWrites: root.blockWrites
        onFileChanged: {
            if (ownWrites.running || fileWriteTimer.running) ownWrites.missed = true;
            else fileReloadTimer.start(); // Not restart(): it would wait until the slider stops
        }
        onAdapterUpdated: fileWriteTimer.start()
        onLoaded: root.ready = true
        onLoadFailed: error => {
            if (error == FileViewError.FileNotFound) {
                writeAdapter();
            }
        }

        JsonAdapter {
            id: configOptionsJsonAdapter

            property JsonObject policies: JsonObject {
                property int ai: 1 // 0: No | 1: Yes | 2: Local
                property int weeb: 1 // 0: No | 1: Open | 2: Closet
            }

            property JsonObject ai: JsonObject {
                property string systemPrompt: "## Style\n- Use casual tone, don't be formal!\n- Always be brief and to the point, unless asked otherwise\n- Don't repeat the user's question\n- Be approachable: Avoid using overly complicated, domain-specific terms and provide analogies when asked to explain a concept\n\n## Context (ignore when irrelevant)\n- You are a helpful and inspiring sidebar assistant on a {DISTRO} Linux system\n- Desktop environment: {DE}\n- Current date & time: {DATETIME}\n- Focused app: {WINDOWCLASS}\n\n## Presentation\n- Use Markdown features in your response: \n  - **Bold** text to **highlight keywords** in your response\n  - **Split long information into small sections** with h2 headers and a relevant emoji at the start of it (for example `## 🐧 Linux`). Bullet points are preferred over long paragraphs, unless you're offering writing support or instructed otherwise by the user.\n- Asked to compare different options? You should firstly use a table to compare the main aspects, then elaborate or include relevant comments from online forums *after* the table. Make sure to provide a final recommendation for the user's use case!\n- Use LaTeX formatting for mathematical and scientific notations whenever appropriate. Enclose all LaTeX '$$' delimiters. NEVER generate LaTeX code in a latex block unless the user explicitly asks for it. DO NOT use LaTeX for regular documents (resumes, letters, essays, CVs, etc.).\n\nThanks!\n"
                property string tool: "functions" // search, functions, or none
                property list<var> extraModels: [
                    {
                        "api_format": "openai", // Most of the time you want "openai". Use "gemini" for Google's models
                        "description": "This is a custom model. Edit the config to add more! | Anyway, this is DeepSeek R1 Distill LLaMA 70B",
                        "endpoint": "https://openrouter.ai/api/v1/chat/completions",
                        "homepage": "https://openrouter.ai/deepseek/deepseek-r1-distill-llama-70b:free", // Not mandatory
                        "icon": "spark-symbolic", // Not mandatory
                        "key_get_link": "https://openrouter.ai/settings/keys", // Not mandatory
                        "key_id": "openrouter",
                        "model": "deepseek/deepseek-r1-distill-llama-70b:free",
                        "name": "Custom: DS R1 Dstl. LLaMA 70B",
                        "requires_key": true
                    }
                ]
            }

            property JsonObject appearance: JsonObject {
                property JsonObject apple: JsonObject { // macOS-like design. See AppleDesign.qml
                    property string accent: "blue" // wallpaper, blue, purple, pink, red, orange, yellow, green, graphite or "#rrggbb"
                    property string glass: "regular" // clear, regular, custom (glassLevel), solid
                    property int glassLevel: 30 // Percent that shows through
                    property JsonObject surfaces: JsonObject { // Percent that shows through one surface, -1: as common. See Appearance.glass
                        property int menuBar: -1
                        property int dock: -1
                        property int leftSidebar: -1
                        property int rightSidebar: -1
                        property int barPopups: -1
                        property int notifications: -1
                        property int osd: -1
                        property int search: -1
                        property int mediaControls: -1
                        property int cheatsheet: -1
                        property int overlay: -1
                        property int wallpaperSelector: -1
                        property int osk: -1
                        property int session: -1
                        property int settings: -1
                        property int qtApps: -1 // Applied by apple_apps.py
                    }
                    // Everything about blur, shadows and windows is applied by ~/.config/hypr/custom/apple.lua. It finds the keys by name, so names in `apple` are unique
                    property string blur: "balanced" // light, balanced, rich
                    property int blurStrength: 100 // Percent of the radius
                    property int blurVibrancy: 20 // Percent
                    property real blurNoise: 2.5 // Percent
                    property bool windowBlur: false // Behind ordinary windows, seen if they are translucent
                    property bool refraction: true // Glass bends what is behind it, see ~/.config/hypr/custom/glass. When off, only blur
                    property bool specular: true // Light along the edge of glass
                    property bool shadows: true
                    property int shadowStrength: 100 // Percent
                    property string menuBarStyle: "glass" // glass, tinted, clear: right on the wallpaper, see MenuBar.qml
                    property bool menuBarResources: false // When off, a value still appears once it crosses its warning threshold
                    property bool menuBarPlayer: true // What is playing now
                    property bool menuBarMonitor: true // Button that opens taskManager.qml
                    property bool menuBarTools: false // Screenshot, recording, color picker...
                    property bool menuBarTray: false // When off, app icons are behind the arrow
                    property bool dockMagnification: true
                    property bool increaseContrast: false
                    property bool reduceMotion: false
                    property JsonObject motion: JsonObject {
                        property bool animations: true // Of the shell and of the windows
                        property int shellSpeed: 100 // Percent
                        property bool liquidPress: true // Controls stretch and light up under the pointer, see Liquid.qml
                        property int scrollDuration: 200 // ms, a step of the wheel
                        property bool windowAnimations: true
                        property int windowSpeed: 100 // Percent
                        property string windowStyle: "popin" // popin, slide, fade, flow
                        property string workspaceStyle: "slide" // slide, slidevert, slidefade, slidefadevert, fade
                        property string panelStyle: "auto" // auto: every panel its own way, slide, popin, fade, flow: out of its button like a drop, see PanelFlow.qml
                        // The same for one kind of panels, or general: as panelStyle. The panels of a kind are listed in apple.lua
                        property string sidebarStyle: "general"
                        property string playerStyle: "general"
                        property string popupStyle: "general" // Of the menu bar
                        property string dialogStyle: "general" // Inside of panels, and the password
                        property string notificationStyle: "general"
                        property string osdStyle: "general"
                        property string searchStyle: "general"
                        property string previewStyle: "general" // Of windows, above the Dock
                        property string sheetStyle: "general" // Wallpapers, keyboard shortcuts
                        property string keyboardStyle: "general"
                        property string screenStyle: "general" // Over the whole screen: apps, session
                    }
                    // How the controls feel, see KitLook.qml. Percent of the usual, 100 is the design as it was drawn
                    property JsonObject kit: JsonObject {
                        property int corners: 100 // 0: square, capsules stay capsules
                        property int windowCorners: 16 // px, of windows, by apple.lua
                        property int textSize: 100
                        property int springPace: 100 // More is slower and softer
                        property int springBounce: 100 // 0: nothing swings past its place
                        property int pressSwell: 100 // How much a pressed control grows,
                        property int pressStretch: 100 // how far it goes after the pointer
                        property int pressBounce: 100 // and how long it swings when let go
                        property int glassBend: 100 // Refraction, also of the glass of Hyprland
                        property int glassRim: 100 // Light along the edge
                        property bool actionColors: true // A pressed button shows what it does: red deletes, green adds
                    }
                    property string font: "Inter Variable"
                }
                property JsonObject terminal: JsonObject { // Applied by applycolor.sh (opacity) and ~/.config/hypr/custom/apple.lua (blur)
                    property int opacity: 80 // Percent
                    property bool blur: true
                    property bool refraction: false // Liquid glass, blurs by itself
                }
                property int fakeScreenRounding: 2 // 0: None | 1: Always | 2: When not fullscreen
                property JsonObject fonts: JsonObject {
                    property string iconNerd: "JetBrains Mono NF"
                    property string monospace: "JetBrains Mono NF"
                    property string reading: "Readex Pro"
                    property string expressive: "Space Grotesk"
                }
                property JsonObject wallpaperTheming: JsonObject {
                    property bool enableAppsAndShell: true
                    property bool enableTerminal: true
                    property JsonObject terminalGenerationProps: JsonObject {
                        property real harmony: 0.6
                        property real harmonizeThreshold: 100
                        property real termFgBoost: 0.35
                        property bool forceDarkMode: false
                    }
                }
                property JsonObject palette: JsonObject {
                    property string type: "auto" // Allowed: auto, scheme-content, scheme-expressive, scheme-fidelity, scheme-fruit-salad, scheme-monochrome, scheme-neutral, scheme-rainbow, scheme-tonal-spot
                    property string accentColor: ""
                }
            }

            property JsonObject audio: JsonObject {
                // Values in %
                property JsonObject protection: JsonObject {
                    // Prevent sudden bangs
                    property bool enable: false
                    property real maxAllowedIncrease: 10
                    property real maxAllowed: 99
                }
            }

            property JsonObject apps: JsonObject {
                property string bluetooth: "~/.config/quickshell/ii/scripts/settings.sh bluetooth"
                property string changePassword: "kitty -1 --hold=yes fish -i -c 'passwd'"
                property string network: "~/.config/quickshell/ii/scripts/settings.sh wifi"
                property string networkEthernet: "~/.config/quickshell/ii/scripts/settings.sh wifi"
                property string taskManager: "~/.config/quickshell/ii/scripts/task_manager.sh"
                property string terminal: "kitty -1" // This is only for shell actions
                property string update: "kitty -1 --hold=yes fish -i -c 'pkexec pacman -Syu'"
                property string volumeMixer: "~/.config/quickshell/ii/scripts/settings.sh sound"
            }

            property JsonObject autostart: JsonObject {
                property list<var> places: [] // { file, place: "background" or the number of a workspace }. Without one: the last workspaces, see WindowPlaces.qml
            }

            property JsonObject background: JsonObject {
                property JsonObject widgets: JsonObject {
                    property JsonObject clock: JsonObject { // `digital`, `cookie` and `quote` are for the clocks of the desktop, the lock screen has its own in lock.clock
                        property bool enable: true // Old, with the next ones: the place and the look are in lock.clock, see lockMove.js
                        property bool showOnlyWhenLocked: false // Old, false until DesktopWidgets.qml has moved the clock to desktop.items
                        property string placementStrategy: "leastBusy" // "free", "leastBusy", "mostBusy"
                        property real x: 100
                        property real y: 100
                        property string style: "cookie"        // Options: "cookie", "digital"
                        property string styleLocked: "cookie"  // Options: "cookie", "digital"
                        property JsonObject cookie: JsonObject {
                            property bool aiStyling: false
                            property int sides: 14
                            property string dialNumberStyle: "full"   // Options: "dots" , "numbers", "full" , "none"
                            property string hourHandStyle: "fill"     // Options: "classic", "fill", "hollow", "hide"
                            property string minuteHandStyle: "medium" // Options "classic", "thin", "medium", "bold", "hide"
                            property string secondHandStyle: "dot"    // Options: "dot", "line", "classic", "hide"
                            property string dateStyle: "bubble"       // Options: "border", "rect", "bubble" , "hide"
                            property bool timeIndicators: true
                            property bool hourMarks: false
                            property bool constantlyRotate: false
                            property bool useSineCookie: false
                        }
                        property JsonObject digital: JsonObject {
                            property bool adaptiveAlignment: true
                            property bool showDate: true
                            property bool animateChange: true
                            property bool vertical: false
                            property JsonObject font: JsonObject {
                                property string family: "Google Sans Flex"
                                property real weight: 350
                                property real width: 100
                                property real size: 90
                                property real roundness: 0
                            }
                        }
                        property JsonObject quote: JsonObject {
                            property bool enable: false
                            property string text: ""
                        }
                    }
                    // Old, DesktopWidgets.qml moves it to desktop.items and turns it off
                    property JsonObject weather: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free" // "free", "leastBusy", "mostBusy"
                        property real x: 400
                        property real y: 100
                    }
                }
                property JsonObject desktop: JsonObject { // Widgets on the grid of the desktop
                    property list<var> items: [] // { id, type, size: "small" | "medium" | "large", screen, column, row, options, span: { columns, rows } for one of a free size }
                    property string style: "material" // "material", "clear", "none": no background at all
                    property int transparency: -1 // Of the background, %. -1: the usual one of the look, see DesktopWidgets.lookOf
                    property int blur: -1
                    property bool hidden: false
                }
                property string wallpaperPath: ""
                property string thumbnailPath: ""
                property bool hideWhenFullscreen: true
                property JsonObject parallax: JsonObject {
                    property bool vertical: false
                    property bool autoVertical: false
                    property bool enableWorkspace: false
                    property real workspaceZoom: 1.07 // Relative to wallpaper size
                    property bool enableSidebar: false
                    property real widgetsFactor: 0 // 0: widgets stay in place, 1: move with the wallpaper, more: move further
                }
            }

            property JsonObject bar: JsonObject {
                property JsonObject autoHide: JsonObject {
                    property bool enable: false
                    property int hoverRegionWidth: 2
                    property bool pushWindows: false
                    property JsonObject showWhenPressingSuper: JsonObject {
                        property bool enable: true
                        property int delay: 140
                    }
                }
                property bool bottom: false // Instead of top
                property int cornerStyle: 0 // 0: Hug | 1: Float | 2: Plain rectangle
                property bool borderless: false // true for no grouping of items
                property string topLeftIcon: "spark" // Options: "distro" or any icon name in ~/.config/quickshell/ii/assets/icons
                property bool showBackground: true
                property bool verbose: true
                property bool vertical: false
                property JsonObject resources: JsonObject {
                    property bool alwaysShowSwap: true
                    property bool alwaysShowCpu: true
                    property int memoryWarningThreshold: 95
                    property int swapWarningThreshold: 85
                    property int cpuWarningThreshold: 90
                }
                property list<string> screenList: [] // List of names, like "eDP-1", find out with 'hyprctl monitors' command
                property JsonObject utilButtons: JsonObject {
                    property bool showScreenSnip: true
                    property bool showColorPicker: false
                    property bool showMicToggle: false
                    property bool showKeyboardToggle: true
                    property bool showDarkModeToggle: true
                    property bool showPerformanceProfileToggle: false
                    property bool showScreenRecord: false
                }
                property JsonObject workspaces: JsonObject {
                    property bool monochromeIcons: true
                    property int shown: 10
                    property bool showAppIcons: true
                    property bool alwaysShowNumbers: false
                    property list<string> numberMap: ["1", "2"] // Characters to show instead of numbers on workspace indicator
                    property bool useNerdFont: false
                }
                property JsonObject weather: JsonObject {
                    property bool enable: false
                    property bool enableGPS: true // gps based location
                    property string city: "" // When 'enableGPS' is false
                    property bool useUSCS: false // Instead of metric (SI) units
                    property int fetchInterval: 10 // minutes
                }
                property JsonObject indicators: JsonObject {
                    property JsonObject notifications: JsonObject {
                        property bool showUnreadCount: false
                    }
                }
                property JsonObject tooltips: JsonObject {
                    property bool clickToShow: false
                }
                property JsonObject openOn: JsonObject { // "hover" or "click"
                    property string player: "hover"
                    property string monitor: "hover"
                    property string leftSidebar: "click"
                    property string rightSidebar: "click"
                }
            }

            property JsonObject battery: JsonObject {
                property int low: 20
                property int critical: 5
                property int full: 101
                property bool automaticSuspend: true
                property int suspend: 3
            }

            property JsonObject cheatsheet: JsonObject {
                // Use a nerdfont to see the icons
                // 0: 󰖳  | 1: 󰌽 | 2: 󰘳 | 3:  | 4: 󰨡
                // 5:  | 6:  | 7: 󰣇 | 8:  | 9: 
                // 10:  | 11:  | 12:  | 13:  | 14: 󱄛
                property string superKey: ""
                property bool useMacSymbol: false
                property bool splitButtons: false
                property bool useMouseSymbol: false
                property bool useFnSymbol: false
                property JsonObject fontSize: JsonObject {
                    property int key: Appearance.font.pixelSize.smaller
                    property int comment: Appearance.font.pixelSize.smaller
                }
            }

            property JsonObject conflictKiller: JsonObject {
                property bool autoKillNotificationDaemons: false
                property bool autoKillTrays: false
            }

            property JsonObject crosshair: JsonObject {
                // Valorant crosshair format. Use https://www.vcrdb.net/builder
                property string code: "0;P;d;1;0l;10;0o;2;1b;0"
            }

            property JsonObject dock: JsonObject {
                property bool enable: false
                property string style: "material" // material, clear, tinted, edge, none. See Appearance.glass.dock
                property int blur: -1 // Percent of the blur of all glass. -1: the usual one of the style. The transparency is in appearance.apple.surfaces
                property real height: 60
                property real hoverRegionHeight: 2
                property bool pinnedOnStartup: false
                property int previewDelay: 150 // Milliseconds over an icon until the windows of the app show
                property bool hoverToReveal: true // When false, only reveals on empty workspace
                property list<string> pinnedApps: [ // IDs of pinned entries
                    "io.github.soyeb_jim285.HyprFM", "kitty",]
                property list<string> ignoredAppRegexes: []
            }

            property JsonObject interactions: JsonObject {
                property JsonObject scrolling: JsonObject {
                    property bool fasterTouchpadScroll: false // Enable faster scrolling with touchpad
                    property int mouseScrollDeltaThreshold: 120 // delta >= this then it gets detected as mouse scroll rather than touchpad
                    property int mouseScrollFactor: 120
                    property int touchpadScrollFactor: 450
                }
                property JsonObject deadPixelWorkaround: JsonObject { // Hyprland leaves out 1 pixel on the right for interactions
                    property bool enable: false
                }
            }

            property JsonObject language: JsonObject {
                property string ui: "auto" // UI language. "auto" for system locale, or specific language code like "zh_CN", "en_US"
                property JsonObject translator: JsonObject {
                    property string targetLanguage: "auto" // Run `trans -list-all` for available languages
                    property string sourceLanguage: "auto"
                }
            }

            property JsonObject light: JsonObject {
                property JsonObject night: JsonObject {
                    property bool automatic: false
                    property string from: "19:00" // Format: "HH:mm", 24-hour time
                    property string to: "06:30"   // Format: "HH:mm", 24-hour time
                    property int colorTemperature: 5000
                }
                property JsonObject antiFlashbang: JsonObject {
                    property bool enable: false
                }
            }

            property JsonObject lock: JsonObject {
                property bool useHyprlock: false
                property bool launchOnStartup: false
                property JsonObject blur: JsonObject {
                    property bool enable: true
                    property real radius: 100
                    property real extraZoom: 1.1
                }
                property bool showLockedText: true
                property bool centerClock: true // Old, see `moved`
                property bool moved: false // The old settings are in their new places, see lockMove.js
                property JsonObject clock: JsonObject {
                    property string look: "large" // large, digital, hands, none
                    property string place: "leastBusy" // center, free (x, y), leastBusy, mostBusy. Not for the large one
                    property real x: 100
                    property real y: 100
                    property JsonObject large: JsonObject {
                        property bool showDate: true
                    }
                    property JsonObject digital: JsonObject { // As background.widgets.clock.digital
                        property bool adaptiveAlignment: true
                        property bool showDate: true
                        property bool animateChange: true
                        property bool vertical: false
                        property JsonObject font: JsonObject {
                            property string family: "Google Sans Flex"
                            property real weight: 350
                            property real width: 100
                            property real size: 90
                            property real roundness: 0
                        }
                    }
                    property JsonObject hands: JsonObject { // As background.widgets.clock.cookie
                        property int sides: 14
                        property string dialNumberStyle: "full"
                        property string hourHandStyle: "fill"
                        property string minuteHandStyle: "medium"
                        property string secondHandStyle: "dot"
                        property string dateStyle: "bubble"
                        property bool timeIndicators: true
                        property bool hourMarks: false
                        property bool constantlyRotate: false
                        property bool useSineCookie: false
                    }
                    property JsonObject quote: JsonObject {
                        property bool enable: false
                        property string text: ""
                    }
                }
                property JsonObject background: JsonObject { // See LockLook.qml
                    property string source: "wallpaper" // wallpaper, picture, color
                    property string picture: ""
                    property string color: "#1c1c1e"
                    property int dim: 50 // Percent, with the color of the theme
                }
                property JsonObject bar: JsonObject { // Around the password
                    property bool user: true
                    property bool layout: true
                    property bool battery: true
                    property bool power: true
                    property bool edit: true // The button that opens the edit mode of the lock screen after the password
                }
                property JsonObject widgets: JsonObject { // As background.desktop, see LockWidgets.qml. There is no `hidden`: an empty list hides them all
                    property list<var> items: [] // Without `screen`: the same on all of them. `column` is counted from the middle
                    property string style: "material"
                    property int transparency: -1
                    property int blur: -1
                }
                property JsonObject security: JsonObject {
                    property bool unlockKeyring: true
                    property bool requirePasswordToPower: false
                }
            }

            property JsonObject media: JsonObject {
                // Attempt to remove dupes (the aggregator playerctl one and browsers' native ones when there's plasma browser integration)
                property bool filterDuplicatePlayers: true
            }

            property JsonObject networking: JsonObject {
                property string userAgent: "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/123.0.0.0 Safari/537.36"
            }

            property JsonObject notifications: JsonObject {
                property int timeout: 7000
                property JsonObject monitor: JsonObject {
                    property bool enable: false
                    property string name: "" // Name of the monitor to show notifications on, like "eDP-1". Find out with 'hyprctl monitors' command
                }
            }

            property JsonObject osd: JsonObject {
                property int timeout: 1000
                property string position: "top" // "top": in the middle. "left": at the top left, upright
            }

            property JsonObject osk: JsonObject {
                property string layout: "qwerty_full"
                property bool pinnedOnStartup: false
            }

            property JsonObject overlay: JsonObject {
                property bool openingZoomAnimation: true
                property bool darkenScreen: true
                property real clickthroughOpacity: 0.8
                property JsonObject floatingImage: JsonObject {
                    property string imageSource: "https://media.tenor.com/H5U5bJzj3oAAAAAi/kukuru.gif"
                    property real scale: 0.5
                }
            }

            property JsonObject overview: JsonObject {
                property bool enable: true
                property real scale: 0.18 // Relative to screen size
                property real rows: 2
                property real columns: 5
                property bool orderRightLeft: false
                property bool orderBottomUp: false
                property bool centerIcons: true
            }

            property JsonObject regionSelector: JsonObject {
                property JsonObject targetRegions: JsonObject {
                    property bool windows: true
                    property bool layers: false
                    property bool content: true
                    property bool showLabel: false
                    property real opacity: 0.3
                    property real contentRegionOpacity: 0.8
                    property int selectionPadding: 5
                }
                property JsonObject rect: JsonObject {
                    property bool showAimLines: true
                }
                property JsonObject circle: JsonObject {
                    property int strokeWidth: 6
                    property int padding: 10
                }
                property JsonObject annotation: JsonObject {
                    property bool useSatty: false
                }
            }

            property JsonObject resources: JsonObject {
                property int updateInterval: 3000
                property int historyLength: 60
            }

            property JsonObject tray: JsonObject {
                property bool monochromeIcons: true
                property bool showItemId: false
                property bool invertPinnedItems: true // Makes the below a whitelist for the tray and blacklist for the pinned area
                property list<var> pinnedItems: [ "Fcitx" ]
                property bool filterPassive: true
            }

            property JsonObject musicRecognition: JsonObject {
                property int timeout: 16
                property int interval: 4
            }

            property JsonObject search: JsonObject {
                property int nonAppResultDelay: 30 // This prevents lagging when typing
                property string engineBaseUrl: "https://www.google.com/search?q="
                property list<string> excludedSites: ["quora.com", "facebook.com"]
                property bool sloppy: false // Uses levenshtein distance based scoring instead of fuzzy sort. Very weird.
                property JsonObject prefix: JsonObject {
                    property bool showDefaultActionsWithoutPrefix: true
                    property string action: "/"
                    property string app: ">"
                    property string clipboard: ";"
                    property string emojis: ":"
                    property string math: "="
                    property string shellCommand: "$"
                    property string webSearch: "?"
                }
                property JsonObject imageSearch: JsonObject {
                    property string imageSearchEngineBaseUrl: "https://lens.google.com/uploadbyurl?url="
                    property bool useCircleSelection: false
                }
            }

            property JsonObject sidebar: JsonObject {
                property bool keepRightSidebarLoaded: true
                property JsonObject translator: JsonObject {
                    property bool enable: false
                    property int delay: 300 // Delay before sending request. Reduces (potential) rate limits and lag.
                }
                property JsonObject ai: JsonObject {
                    property bool textFadeIn: false
                }
                property JsonObject booru: JsonObject {
                    property bool allowNsfw: false
                    property int limit: 20
                    property JsonObject zerochan: JsonObject {
                        property string username: "[unset]"
                    }
                }
                property JsonObject cornerOpen: JsonObject {
                    property bool enable: true
                    property bool bottom: false
                    property bool valueScroll: true
                    property bool clickless: false
                    property int cornerRegionWidth: 250
                    property int cornerRegionHeight: 5
                    property bool visualize: false
                    property bool clicklessCornerEnd: true
                    property int clicklessCornerVerticalOffset: 1
                }

                property JsonObject quickToggles: JsonObject {
                    property string style: "android" // Options: classic, android
                    property JsonObject android: JsonObject {
                        property int columns: 5
                        property list<var> toggles: [
                            { "size": 2, "type": "network" },
                            { "size": 2, "type": "bluetooth"  },
                            { "size": 1, "type": "idleInhibitor" },
                            { "size": 1, "type": "mic" },
                            { "size": 2, "type": "audio" },
                            { "size": 2, "type": "nightLight" }
                        ]
                    }
                }

                property JsonObject quickSliders: JsonObject {
                    property bool enable: false
                    property bool showMic: false
                    property bool showVolume: true
                    property bool showBrightness: true
                }
            }

            property JsonObject screenRecord: JsonObject {
                property string savePath: Directories.videos.replace("file://","") // strip "file://"
            }

            property JsonObject screenSnip: JsonObject {
                property string savePath: "" // only copy to clipboard when empty
                property bool thumbnail: true // A small picture in the corner after a snip, its file is kept for a day
            }

            property JsonObject sounds: JsonObject {
                property bool battery: false
                property bool pomodoro: false
                property string theme: "freedesktop"
            }

            property JsonObject time: JsonObject {
                // https://doc.qt.io/qt-6/qtime.html#toString
                property string format: "hh:mm"
                property string shortDateFormat: "dd/MM"
                property string dateWithYearFormat: "dd/MM/yyyy"
                property string dateFormat: "ddd, dd/MM"
                property JsonObject pomodoro: JsonObject {
                    property int breakTime: 300
                    property int cyclesBeforeLongBreak: 4
                    property int focus: 1500
                    property int longBreak: 900
                }
                property bool secondPrecision: false
            }

            property JsonObject updates: JsonObject {
                property bool enableCheck: true
                property int checkInterval: 120 // minutes
            }
            
            property JsonObject wallpaperSelector: JsonObject {
                property bool useSystemFileDialog: false
            }
            
            property JsonObject windows: JsonObject {
                property bool showTitlebar: true // Close, minimize and zoom in windows of the shell and in Qt apps
                property bool menuBarControls: true // The same buttons in the menu bar, for apps without their own
                property bool centerTitle: true
            }

            property JsonObject hacks: JsonObject {
                property int arbitraryRaceConditionDelay: 20 // milliseconds
            }

            property JsonObject workSafety: JsonObject {
                property JsonObject enable: JsonObject {
                    property bool wallpaper: false
                    property bool clipboard: false
                }
                property JsonObject triggerCondition: JsonObject {
                    property list<string> networkNameKeywords: ["airport", "cafe", "college", "company", "eduroam", "free", "guest", "public", "school", "university"]
                    property list<string> fileKeywords: ["anime", "booru", "ecchi", "hentai", "yande.re", "konachan", "breast", "nipples", "pussy", "nsfw", "spoiler", "girl"]
                    property list<string> linkKeywords: ["hentai", "porn", "sukebei", "hitomi.la", "rule34", "gelbooru", "fanbox", "dlsite"]
                }
            }
        }
    }
}
