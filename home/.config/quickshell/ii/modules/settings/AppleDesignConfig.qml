pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.kit

// The shell applies changes by itself. This page only writes config, and only in response to the user.
ContentPage {
    id: page
    forceWidth: true

    readonly property var apple: Config.options.appearance.apple
    readonly property bool ownAccent: apple.accent.startsWith("#")

    readonly property bool atLowestLoad: atLoad(true)
    readonly property bool atDefaultLoad: atLoad(false)
    function loadOf(lowest: bool): var { // [where, key, value]
        const options = Config.options;
        return [
            [apple, "glass", lowest ? "solid" : "regular"],
            [apple, "blur", lowest ? "light" : "balanced"],
            [apple, "blurStrength", 100],
            [apple, "windowBlur", false],
            [apple, "refraction", !lowest],
            [apple, "specular", !lowest],
            [apple, "shadows", !lowest],
            [apple, "dockMagnification", !lowest],
            [apple.motion, "liquidPress", !lowest],
            [options.sidebar, "keepRightSidebarLoaded", !lowest],
            [options.resources, "updateInterval", lowest ? 5000 : 3000]
        ];
    }
    function atLoad(lowest: bool): bool {
        return loadOf(lowest).every(([where, key, value]) => where[key] === value);
    }
    function setLowestLoad(on: bool): void {
        for (const [where, key, value] of loadOf(on)) where[key] = value;
    }

    // Fonts are applied only if the system has them
    readonly property list<string> families: [...new Set(Qt.fontFamilies())].sort((a, b) => a.localeCompare(b))
    function fontNamed(name: string): string {
        return Qt.fontFamilies().find(family => family.toLowerCase() === name.trim().toLowerCase()) ?? "";
    }
    component FontField: SettingsField {
        hint: Translation.tr("Press Enter to apply")
        suggestions: page.families
        check: text => page.fontNamed(text) ? "" : Translation.tr("This font is not installed. Correct the name or install the font.")
    }

    readonly property color wallpaperColor: MaterialThemeLoader.lastContent ? (JSON.parse(MaterialThemeLoader.lastContent).primary ?? "#8e8e93") : "#8e8e93"
    function accentOption(value: string, name: string): var {
        return { tag: value, text: name, color: AppleDesign.accentColor(value, Appearance.m3colors.darkmode, apple.increaseContrast, wallpaperColor) };
    }

    ContentSection {
        icon: "palette"
        title: Translation.tr("Appearance")

        SettingsChoice {
            title: Translation.tr("Theme")
            currentValue: Appearance.m3colors.darkmode
            onSelected: newValue => MaterialThemeLoader.setDarkMode(newValue)
            options: [
                { displayName: Translation.tr("Light"), icon: "light_mode", value: false },
                { displayName: Translation.tr("Dark"), icon: "dark_mode", value: true }
            ]
        }
        ContentSubsection {
            // search: власний колір акцент палітра піпетка custom color picker акцентний
            title: Translation.tr("Accent color")
            note: page.ownAccent ? Translation.tr("Custom accent color") : accents.options.find(option => option.tag === page.apple.accent)?.text ?? ""
            Flow {
                Layout.fillWidth: true
                Layout.leftMargin: 4
                SPicker {
                    id: accents
                    pickerStyle: "palette"
                    controlSize: "large"
                    // search: акцентний
                    text: Translation.tr("Accent color")
                    labelsHidden: true
                    options: [
                        Object.assign(page.accentOption("wallpaper", Translation.tr("From wallpaper")), { icon: "wallpaper" }),
                        page.accentOption("blue", Translation.tr("Blue")),
                        page.accentOption("purple", Translation.tr("Purple")),
                        page.accentOption("pink", Translation.tr("Pink")),
                        page.accentOption("red", Translation.tr("Red")),
                        page.accentOption("orange", Translation.tr("Orange")),
                        page.accentOption("yellow", Translation.tr("Yellow")),
                        page.accentOption("green", Translation.tr("Green")),
                        page.accentOption("graphite", Translation.tr("Graphite"))
                    ]
                    selection: page.apple.accent
                    onPicked: value => {
                        page.apple.accent = value;
                        selection = Qt.binding(() => page.apple.accent);
                    }
                }
                Item {
                    implicitWidth: ownColor.implicitWidth + 12
                    implicitHeight: 36
                    Rectangle { // Selection, as around the ready ones
                        anchors.fill: ownColor
                        anchors.margins: -3
                        visible: page.ownAccent
                        radius: Theme.metrics("small").radius + 3
                        color: "transparent"
                        border.width: 2
                        border.color: Appearance.colors.colPrimary
                    }
                    SColorPicker {
                        id: ownColor
                        anchors.centerIn: parent
                        controlSize: "small"
                        supportsOpacity: false
                        well.label: Translation.tr("Custom accent color")
                        onEdited: value => page.apple.accent = value.toString()
                        SHelpTag { text: Translation.tr("Custom accent color") }
                    }
                    Binding { // The picker writes its own value too
                        target: ownColor
                        property: "selection"
                        value: page.ownAccent ? page.apple.accent : Appearance.m3colors.m3primary
                    }
                }
            }
        }
        SettingsChoice {
            title: Translation.tr("Rounded screen corners")
            currentValue: Config.options.appearance.fakeScreenRounding
            onSelected: newValue => Config.options.appearance.fakeScreenRounding = newValue
            options: [
                { displayName: Translation.tr("No"), value: 0 },
                { displayName: Translation.tr("Yes"), value: 1 },
                { displayName: Translation.tr("Not in full screen"), value: 2 }
            ]
        }
    }

    ContentSection {
        icon: "tune"
        title: Translation.tr("Controls, transparency and motion")

        SettingsLink {
            // search: кути заокруглення пружини натиск доступність контраст corners springs press accessibility contrast
            icon: "tune"
            label: Translation.tr("Appearance and motion of controls")
            note: Translation.tr("Corners, springs, press, glass and accessibility, with a sample")
            page: "controls"
        }
        SettingsLink {
            // search: скло розмиття тіні блік glass blur transparency
            icon: "blur_on"
            label: Translation.tr("Transparency")
            note: Translation.tr("Glass, blur, shadows and the level of each panel")
            page: "transparency"
        }
        SettingsLink {
            // search: рух швидкість animations speed
            icon: "animation"
            label: Translation.tr("Animations")
            note: Translation.tr("Speed and style of panels and windows")
            page: "motion"
        }
    }

    ContentSection {
        icon: "text_format"
        title: Translation.tr("Fonts")

        FontField {
            // search: font family основний
            title: Translation.tr("Interface font")
            value: page.apple.font
            onEdited: newValue => page.apple.font = page.fontNamed(newValue)
        }
        FontField {
            // search: monospace font код
            title: Translation.tr("Monospaced font")
            hint: Translation.tr("For code in the AI chat and user names on the GitHub page")
            value: Config.options.appearance.fonts.monospace
            onEdited: newValue => Config.options.appearance.fonts.monospace = page.fontNamed(newValue)
        }
        FontField {
            // search: nerd font icons
            title: Translation.tr("Nerd Font icons")
            hint: Translation.tr("For special icons on some buttons")
            value: Config.options.appearance.fonts.iconNerd
            onEdited: newValue => Config.options.appearance.fonts.iconNerd = page.fontNamed(newValue)
        }
        FontField {
            // search: reading font читання
            title: Translation.tr("Reading font")
            hint: Translation.tr("For AI answers and the quote on the desktop clock")
            value: Config.options.appearance.fonts.reading
            onEdited: newValue => Config.options.appearance.fonts.reading = page.fontNamed(newValue)
        }
        FontField {
            // search: expressive font декоративний акцидентний
            title: Translation.tr("Decorative font")
            hint: Translation.tr("For the clock and weather on the desktop")
            value: Config.options.appearance.fonts.expressive
            onEdited: newValue => Config.options.appearance.fonts.expressive = page.fontNamed(newValue)
        }
    }

    ContentSection {
        icon: "memory"
        title: Translation.tr("System load")

        SettingsOption {
            icon: "side_navigation"
            label: Translation.tr("Keep the right sidebar in memory")
            note: Translation.tr("Turn this off to use less memory. The sidebar then opens more slowly.")
            value: Config.options.sidebar.keepRightSidebarLoaded
            onEdited: newValue => Config.options.sidebar.keepRightSidebarLoaded = newValue
        }
        SettingsChoice {
            // search: показники системи stats refresh
            title: Translation.tr("Time between load updates")
            note: Translation.tr("At a higher value, the processor does less work")
            currentValue: Config.options.resources.updateInterval
            onSelected: newValue => Config.options.resources.updateInterval = newValue
            options: {
                const current = Config.options.resources.updateInterval;
                const steps = [1000, 3000, 5000, 10000];
                if (!steps.includes(current)) steps.push(current); // Set elsewhere, keep it visible
                return steps.sort((a, b) => a - b).map(ms => ({ displayName: Translation.tr("%1 s").arg(ms / 1000), value: ms }));
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 8
            SettingsNote {
                text: Translation.tr("“%1” turns off transparency, blur, shadows, springs and Dock magnification. It also removes the closed right sidebar from memory. The load updates every 5 seconds. “%2” restores the default values.").arg(Translation.tr("Lowest load")).arg(Translation.tr("Restore defaults"))
            }
            Flow {
                Layout.fillWidth: true
                Layout.leftMargin: 8
                Layout.rightMargin: 8
                spacing: 8
                SButton {
                    enabled: !page.atLowestLoad
                    icon: page.atLowestLoad ? "check" : "energy_savings_leaf"
                    text: Translation.tr("Lowest load")
                    onTriggered: page.setLowestLoad(true)
                }
                SButton {
                    enabled: !page.atDefaultLoad
                    icon: "restart_alt"
                    intent: "change"
                    text: Translation.tr("Restore defaults")
                    onTriggered: page.setLowestLoad(false)
                }
            }
        }
    }
}
