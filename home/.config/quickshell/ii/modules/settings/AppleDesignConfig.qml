pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.common.widgets

// The shell applies changes by itself. This page only writes config, and only in response to the user.
ContentPage {
    id: page
    forceWidth: true

    readonly property var apple: Config.options.appearance.apple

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
    function fontNamed(name: string): string {
        return Qt.fontFamilies().find(family => family.toLowerCase() === name.trim().toLowerCase()) ?? "";
    }
    component FontField: SettingsField {
        hint: Translation.tr("Press Enter to apply")
        check: text => page.fontNamed(text) ? "" : Translation.tr("This font isn't installed. Check the name or install it.")
    }

    component AccentSwatch: AbstractButton {
        id: swatch
        required property var modelData
        readonly property bool wallpaper: modelData.value === "wallpaper"
        readonly property bool selected: page.apple.accent === modelData.value
        readonly property color wallpaperColor: MaterialThemeLoader.lastContent ? (JSON.parse(MaterialThemeLoader.lastContent).primary ?? "#8e8e93") : "#8e8e93"
        readonly property color swatchColor: AppleDesign.accentColor(modelData.value, Appearance.m3colors.darkmode, page.apple.increaseContrast, wallpaperColor)
        implicitWidth: 36
        implicitHeight: 36
        opacity: enabled ? (down ? 0.7 : 1) : 0.4
        hoverEnabled: true
        checked: selected
        Accessible.role: Accessible.RadioButton
        Accessible.name: modelData.name
        Keys.onReturnPressed: click()
        onClicked: if (!selected) page.apple.accent = modelData.value

        Rectangle { // Selection
            anchors.centerIn: parent
            width: 28
            height: 28
            radius: 14
            visible: swatch.selected
            color: "transparent"
            border.width: 2
            border.color: swatch.swatchColor
        }
        Item {
            anchors.centerIn: parent
            width: 28
            height: 28
            FocusRing {
                shown: swatch.visualFocus
                radius: 14
            }
        }
        Rectangle {
            anchors.centerIn: parent
            width: 20
            height: 20
            radius: 10
            color: swatch.swatchColor
            MaterialSymbol {
                anchors.centerIn: parent
                visible: swatch.selected || swatch.wallpaper
                text: swatch.selected ? "check" : "wallpaper"
                iconSize: swatch.selected ? 16 : 13
                color: AppleDesign.onAccent(swatch.swatchColor, page.apple.increaseContrast)
            }
        }
        PointingHandInteraction {}
        StyledToolTip {
            text: swatch.modelData.name
        }
    }

    component ActionButton: RippleButtonWithIcon {
        colBackground: Appearance.apple ? Appearance.colors.colFill : Appearance.colors.colSecondaryContainer
        colBackgroundHover: Appearance.apple ? Appearance.colors.colFillHover : Appearance.colors.colSecondaryContainerHover
        colRipple: Appearance.apple ? Appearance.colors.colFillActive : Appearance.colors.colSecondaryContainerActive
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
            title: Translation.tr("Accent color")
            Flow {
                Layout.fillWidth: true
                Layout.leftMargin: 4
                Repeater {
                    model: [
                        { value: "wallpaper", name: Translation.tr("From wallpaper") },
                        { value: "blue", name: Translation.tr("Blue") },
                        { value: "purple", name: Translation.tr("Purple") },
                        { value: "pink", name: Translation.tr("Pink") },
                        { value: "red", name: Translation.tr("Red") },
                        { value: "orange", name: Translation.tr("Orange") },
                        { value: "yellow", name: Translation.tr("Yellow") },
                        { value: "green", name: Translation.tr("Green") },
                        { value: "graphite", name: Translation.tr("Graphite") }
                    ]
                    AccentSwatch {}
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
                { displayName: Translation.tr("Except in full screen"), value: 2 }
            ]
        }
    }

    ContentSection {
        icon: "tune"
        title: Translation.tr("Transparency and motion")

        SettingsLink {
            // search: скло розмиття тіні блік glass blur transparency
            icon: "blur_on"
            label: Translation.tr("Transparency")
            note: Translation.tr("Glass, blur, shadows and a separate level for every panel")
            page: "transparency"
        }
        SettingsLink {
            // search: рух швидкість animations speed
            icon: "animation"
            label: Translation.tr("Animations")
            note: Translation.tr("Speed and style of panel and window motion")
            page: "motion"
        }
    }

    ContentSection {
        icon: "accessibility_new"
        title: Translation.tr("Accessibility")

        SettingsOption {
            // search: increase contrast читабельність
            icon: "contrast"
            label: Translation.tr("Increase contrast")
            note: Translation.tr("Clearer borders and colors, nearly opaque panels")
            value: page.apple.increaseContrast
            onEdited: newValue => page.apple.increaseContrast = newValue
        }
        SettingsLink {
            // search: reduce motion рух анімації
            icon: "animation"
            label: Translation.tr("Reduce motion")
            page: "motion"
            target: Translation.tr("Reduce motion")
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
            title: Translation.tr("Monospace")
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
            title: Translation.tr("Reading")
            hint: Translation.tr("For AI answers and the quote on the desktop clock")
            value: Config.options.appearance.fonts.reading
            onEdited: newValue => Config.options.appearance.fonts.reading = page.fontNamed(newValue)
        }
        FontField {
            // search: expressive font декоративний
            title: Translation.tr("Decorative")
            hint: Translation.tr("For the clock and weather on the desktop")
            value: Config.options.appearance.fonts.expressive
            onEdited: newValue => Config.options.appearance.fonts.expressive = page.fontNamed(newValue)
        }
    }

    ContentSection {
        icon: "memory"
        title: Translation.tr("Resources")

        SettingsOption {
            icon: "side_navigation"
            label: Translation.tr("Keep the right sidebar in memory")
            note: Translation.tr("Turn off to save memory. The sidebar will open a little slower.")
            value: Config.options.sidebar.keepRightSidebarLoaded
            onEdited: newValue => Config.options.sidebar.keepRightSidebarLoaded = newValue
        }
        SettingsChoice {
            title: Translation.tr("System stats refresh")
            note: Translation.tr("Less often means less work for the processor")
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
                text: Translation.tr("“%1” turns off transparency, blur, the edge highlight, shadows, springy buttons and Dock magnification, unloads the right sidebar when it's closed and refreshes stats every 5 seconds. “%2” brings these settings back to their original values.").arg(Translation.tr("Lowest load")).arg(Translation.tr("Restore defaults"))
            }
            Flow {
                Layout.fillWidth: true
                Layout.leftMargin: 8
                Layout.rightMargin: 8
                spacing: 8
                ActionButton {
                    enabled: !page.atLowestLoad
                    materialIcon: page.atLowestLoad ? "check" : "energy_savings_leaf"
                    mainText: Translation.tr("Lowest load")
                    onClicked: page.setLowestLoad(true)
                }
                ActionButton {
                    enabled: !page.atDefaultLoad
                    materialIcon: "restart_alt"
                    mainText: Translation.tr("Restore defaults")
                    onClicked: page.setLowestLoad(false)
                }
            }
        }
    }
}
