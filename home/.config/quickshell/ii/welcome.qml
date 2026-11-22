//@ pragma UseQApplication
//@ pragma Env QS_NO_RELOAD_POPUP=1
//@ pragma Env QT_QUICK_CONTROLS_STYLE=Basic
//@ pragma Env QT_QUICK_FLICKABLE_WHEEL_DECELERATION=10000

// Adjust this to make the app smaller or larger
//@ pragma Env QT_SCALE_FACTOR=1

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import qs.modules.settings
import qs.kit

ApplicationWindow {
    id: root
    property string firstRunFilePath: FileUtils.trimFileProtocol(`${Directories.state}/user/first_run.txt`)
    property string firstRunFileContent: "This file is just here to confirm you've been greeted :>"
    property real contentPadding: 8
    property bool showNextTime: false
    visible: true
    onClosing: {
        Quickshell.execDetached(["notify-send", Translation.tr("Welcome"), Translation.tr("Setup is complete. To open this window again, press <tt>Super+Shift+Alt+/</tt>. To open the settings, press <tt>Super+I</tt>."), "-a", Translation.tr("Shell")]);
        Qt.quit();
    }
    title: Translation.tr("Welcome to the shell")

    Component.onCompleted: {
        MaterialThemeLoader.reapplyTheme();
        Config.readWriteDelay = 0 // Welcome app always only sets one var at a time so delay isn't needed
    }

    minimumWidth: 600
    minimumHeight: 400
    width: 900
    height: 650
    color: Theme.windowBg

    Process {
        id: konachanWallProc
        property string status: ""
        command: ["bash", "-c", Quickshell.shellPath("scripts/colors/random/random_konachan_wall.sh")]
        stdout: SplitParser {
            onRead: data => {
                console.log(`Konachan wall proc output: ${data}`);
                konachanWallProc.status = data.trim();
            }
        }
    }

    Process {
        id: translationProc
        property string locale: ""
        command: [Directories.aiTranslationScriptPath, translationProc.locale]
    }

    ColumnLayout {
        anchors {
            fill: parent
            margins: contentPadding
        }

        Item {
            // Titlebar
            visible: Config.options?.windows.showTitlebar
            Layout.fillWidth: true
            implicitHeight: appleControls.height
            WindowControls {
                id: appleControls
                windowActive: root.active
                onCloseRequested: root.close()
            }
            SText {
                anchors {
                    left: Config.options.windows.centerTitle ? undefined : appleControls.right
                    leftMargin: 8
                    horizontalCenter: Config.options.windows.centerTitle ? parent.horizontalCenter : undefined
                    verticalCenter: parent.verticalCenter
                }
                text: Translation.tr("Welcome. Set the basic options first.")
                style: "title2"
                font.weight: Font.DemiBold // From 700 up Inter gets smeared by the renderer
            }
            SToggle {
                anchors {
                    right: parent.right
                    rightMargin: 8
                    verticalCenter: parent.verticalCenter
                }
                toggleStyle: "switch"
                controlSize: "small"
                text: Translation.tr("Show at the next startup")
                isOn: root.showNextTime
                onToggled: isOn => {
                    root.showNextTime = isOn;
                    if (isOn) Quickshell.execDetached(["rm", root.firstRunFilePath]);
                    else Quickshell.execDetached(["bash", "-c", `echo '${StringUtils.shellSingleQuoteEscape(root.firstRunFileContent)}' > '${StringUtils.shellSingleQuoteEscape(root.firstRunFilePath)}'`]);
                }
            }
        }

        Item { // Content container
            Layout.fillWidth: true
            Layout.fillHeight: true

            ContentPage {
                id: contentColumn
                anchors.fill: parent

                ContentSection {
                    Layout.fillWidth: true
                    icon: "language"
                    title: Translation.tr("Language")

                    SettingsChoice {
                        title: Translation.tr("Select language")
                        currentValue: Config.options.language.ui
                        onSelected: newValue => {
                            Config.options.language.ui = newValue;
                        }
                        options: [
                            {
                                displayName: Translation.tr("Same as the system"),
                                value: "auto"
                            },
                            ...Translation.allAvailableLanguages.map(lang => {
                                return {
                                    displayName: lang,
                                    value: lang
                                };
                            })]
                    }

                    SettingsNote {
                        text: Translation.tr("Is your language not in the list, or is the translation not complete?\nGemini can make a translation.\n1. Press Super+A to open the left sidebar and select a Gemini model\n2. Enter /key and obey the instructions\n3. Enter /key YOUR_API_KEY\n4. Enter the code of your language below and click “Create”")
                    }

                    ContentSubsection {
                        title: Translation.tr("Create a translation with Gemini")
                        RowLayout {
                            Layout.leftMargin: 8
                            Layout.rightMargin: 8
                            spacing: 8
                            STextField {
                                id: localeInput
                                Layout.fillWidth: true
                                title: Translation.tr("Language code, for example fr_FR, de_DE or zh_CN")
                                prompt: title
                                text: Config.options.language.ui === "auto" ? Qt.locale().name : Config.options.language.ui
                                onSubmitted: generateTranslationBtn.triggered()
                            }
                            SButton {
                                id: generateTranslationBtn
                                readonly property bool busy: translationProc.running && translationProc.locale === localeInput.text.trim()
                                readonly property list<string> words: (busy ? Translation.tr("Creating the translation…\nDo not close this window") : Translation.tr("Create\nThis takes approximately 2 minutes")).split("\n")
                                enabled: localeInput.text.trim() !== ""
                                working: busy
                                text: words[0]
                                onTriggered: {
                                    if (busy || !enabled) return;
                                    translationProc.locale = localeInput.text.trim();
                                    translationProc.running = false;
                                    translationProc.running = true;
                                }
                            }
                        }
                        SettingsNote { text: generateTranslationBtn.words.slice(1).join(" ") }
                    }
                }

                ContentSection {
                    icon: "screenshot_monitor"
                    title: Translation.tr("Menu bar")

                    SettingsChoice {
                        title: Translation.tr("Position")
                        currentValue: (Config.options.bar.bottom ? 1 : 0) | (Config.options.bar.vertical ? 2 : 0)
                        onSelected: newValue => {
                            Config.options.bar.bottom = (newValue & 1) !== 0;
                            Config.options.bar.vertical = (newValue & 2) !== 0;
                        }
                        options: [
                            {
                                displayName: Translation.tr("Top"),
                                icon: "arrow_upward",
                                value: 0 // bottom: false, vertical: false
                            },
                            {
                                displayName: Translation.tr("Left"),
                                icon: "arrow_back",
                                value: 2 // bottom: false, vertical: true
                            },
                            {
                                displayName: Translation.tr("Bottom"),
                                icon: "arrow_downward",
                                value: 1 // bottom: true, vertical: false
                            },
                            {
                                displayName: Translation.tr("Right"),
                                icon: "arrow_forward",
                                value: 3 // bottom: true, vertical: true
                            }
                        ]
                    }
                    SettingsChoice {
                        title: Translation.tr("Style")
                        currentValue: Config.options.bar.cornerStyle
                        onSelected: newValue => {
                            Config.options.bar.cornerStyle = newValue; // Update local copy
                        }
                        options: [
                            {
                                displayName: Translation.tr("Joined to the edge"),
                                icon: "line_curve",
                                value: 0
                            },
                            {
                                displayName: Translation.tr("Floating"),
                                icon: "page_header",
                                value: 1
                            },
                            {
                                displayName: Translation.tr("Rect"),
                                icon: "toolbar",
                                value: 2
                            }
                        ]
                    }
                }

                ContentSection {
                    icon: "format_paint"
                    title: Translation.tr("Theme and wallpaper")

                    SettingsChoice {
                        title: Translation.tr("Theme")
                        currentValue: Appearance.m3colors.darkmode
                        onSelected: newValue => MaterialThemeLoader.setDarkMode(newValue)
                        options: [
                            { displayName: Translation.tr("Light"), icon: "light_mode", value: false },
                            { displayName: Translation.tr("Dark"), icon: "dark_mode", value: true }
                        ]
                    }

                    Flow {
                        Layout.fillWidth: true
                        Layout.leftMargin: 8
                        Layout.rightMargin: 8
                        spacing: 10
                        SButton {
                            visible: Config.options.policies.weeb === 1
                            icon: "ifl"
                            text: Translation.tr("Random from Konachan")
                            working: konachanWallProc.running
                            onTriggered: konachanWallProc.running = true
                            SHelpTag { text: Translation.tr("Downloads a random safe anime wallpaper from Konachan.\nThe image is saved to ~/Pictures/Wallpapers") }
                        }
                        SButton {
                            icon: "wallpaper"
                            text: Translation.tr("Select a file")
                            onTriggered: Quickshell.execDetached([`${Directories.wallpaperSwitchScriptPath}`])
                            SHelpTag { text: Translation.tr("Select a wallpaper image on this computer") }
                        }
                        KeyHint { keys: ["Ctrl", "󰖳", "T"] }
                    }

                    SettingsNote {
                        text: Translation.tr("To change this later, enter /dark, /light or /wallpaper in the search.\nIf the colors of the shell do not change:\n    1. Press Super+N to open the right sidebar\n    2. Click “Reload Hyprland and Quickshell” in the top right corner")
                    }
                }

                ContentSection {
                    icon: "rule"
                    title: Translation.tr("Content")

                    SettingsChoice {
                        title: Translation.tr("Anime")
                        currentValue: Config.options.policies.weeb
                        onSelected: newValue => {
                            Config.options.policies.weeb = newValue;
                        }
                        options: [
                            {
                                displayName: Translation.tr("No"),
                                icon: "close",
                                value: 0
                            },
                            {
                                displayName: Translation.tr("Yes"),
                                icon: "check",
                                value: 1
                            },
                            {
                                displayName: Translation.tr("Hidden"),
                                icon: "ev_shadow",
                                value: 2
                            }
                        ]
                    }

                    SettingsChoice {
                        title: Translation.tr("AI")
                        currentValue: Config.options.policies.ai
                        onSelected: newValue => {
                            Config.options.policies.ai = newValue;
                        }
                        options: [
                            {
                                displayName: Translation.tr("No"),
                                icon: "close",
                                value: 0
                            },
                            {
                                displayName: Translation.tr("Yes"),
                                icon: "check",
                                value: 1
                            },
                            {
                                displayName: Translation.tr("Local only"),
                                icon: "sync_saved_locally",
                                value: 2
                            }
                        ]
                    }
                }

                ContentSection {
                    icon: "info"
                    title: Translation.tr("Information")

                    Flow {
                        Layout.fillWidth: true
                        Layout.leftMargin: 8
                        Layout.rightMargin: 8
                        spacing: 10

                        SButton {
                            icon: "keyboard_alt"
                            text: Translation.tr("Keyboard shortcuts")
                            onTriggered: Quickshell.execDetached(["qs", "-p", Quickshell.shellPath(""), "ipc", "call", "cheatsheet", "toggle"])
                        }
                        KeyHint { keys: ["󰖳", "/"] }
                        SButton {
                            icon: "help"
                            text: Translation.tr("How to use")
                            onTriggered: Qt.openUrlExternally("https://end-4.github.io/dots-hyprland-wiki/en/ii-qs/02usage/")
                        }
                        SButton {
                            icon: "construction"
                            text: Translation.tr("Settings")
                            onTriggered: Qt.openUrlExternally("https://end-4.github.io/dots-hyprland-wiki/en/ii-qs/03config/")
                        }
                    }
                }

                ContentSection {
                    icon: "monitoring"
                    title: Translation.tr("Links")

                    Flow {
                        Layout.fillWidth: true
                        Layout.leftMargin: 8
                        Layout.rightMargin: 8
                        spacing: 10

                        SButton {
                            icon: "code"
                            text: Translation.tr("GitHub")
                            onTriggered: Qt.openUrlExternally("https://github.com/end-4/dots-hyprland")
                        }
                        SButton {
                            icon: "favorite"
                            text: Translation.tr("Support the author")
                            onTriggered: Qt.openUrlExternally("https://github.com/sponsors/end-4")
                        }
                    }
                }
            }
        }
    }

    component KeyHint: Row { // The keys that do the same as the button before it
        id: hint
        property list<string> keys
        spacing: 3
        height: Theme.metrics("regular").height
        Repeater {
            model: hint.keys
            Row {
                id: part
                required property string modelData
                required property int index
                anchors.verticalCenter: parent.verticalCenter
                spacing: 3
                SText {
                    visible: part.index === hint.keys.length - 1
                    anchors.verticalCenter: parent.verticalCenter
                    text: "+"
                }
                KeyboardKey { key: part.modelData }
            }
        }
    }
}
