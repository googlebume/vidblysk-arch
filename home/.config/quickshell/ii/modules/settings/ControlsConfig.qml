import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.kit

// How every control looks and moves. This page only writes config: KitLook.qml brings it to the components of this window and of
// the shell, UiState.qml to other apps, shell.qml to Hyprland and to Qt and GTK apps.
Item {
    id: page
    readonly property var apple: Config.options.appearance.apple
    readonly property var kit: apple.kit
    readonly property var motion: apple.motion

    readonly property bool solid: apple.glass === "solid"
    readonly property bool lens: apple.refraction && !solid && !apple.increaseContrast
    readonly property bool springy: motion.animations && !apple.reduceMotion
    readonly property bool presses: springy && motion.liquidPress && apple.refraction && !solid
    readonly property string whyStill: !motion.animations ? Translation.tr("All animations are off") : apple.reduceMotion ? Translation.tr("The motion is reduced") : ""
    readonly property string whyFlat: solid ? Translation.tr("Transparency is off") : apple.increaseContrast ? Translation.tr("When the contrast is increased, panels are almost opaque")
        : !apple.refraction ? Translation.tr("Turn on “%1” on the page “%2” first").arg(Translation.tr("Liquid glass")).arg(Translation.tr("Transparency")) : ""
    readonly property string whyFirm: whyStill || whyFlat

    // [where, key, usual value]
    readonly property var usual: [[kit, "corners", 100], [kit, "windowCorners", 16], [motion, "shellSpeed", 100], [kit, "springPace", 100], [kit, "springBounce", 100],
        [kit, "pressSwell", 100], [kit, "pressStretch", 100], [kit, "pressBounce", 100], [kit, "glassBend", 100], [kit, "glassRim", 100]]
    readonly property var presets: ({ // Values in the order of `usual`
        calm: [110, 18, 90, 130, 40, 60, 50, 40, 70, 80],
        usual: usual.map(([where, key, value]) => value),
        lively: [120, 20, 110, 90, 160, 140, 150, 120, 130, 120],
        strict: [50, 8, 130, 70, 0, 40, 0, 0, 40, 50]
    })
    readonly property string preset: Object.keys(presets).find(name => usual.every(([where, key], i) => where[key] === presets[name][i])) ?? ""
    // What the presets leave as it is
    readonly property var other: [[kit, "textSize", 100], [motion, "liquidPress", true], [kit, "actionColors", true], [apple, "blurStrength", 100], [apple, "glass", "regular"]]
    readonly property bool untouched: preset === "usual" && other.every(([where, key, value]) => where[key] === value)
    function apply(name: string): void {
        usual.forEach(([where, key], i) => where[key] = presets[name][i]);
    }
    function resetAll(): void {
        apply("usual");
        for (const [where, key, value] of other) where[key] = value;
    }

    // Read by settings.qml, as those of ContentPage
    property alias contentY: rows.contentY
    function reveal(name: string, sectionTitle: string): void { rows.reveal(name, sectionTitle); }

    ControlsSample {
        id: sample
        anchors.horizontalCenter: parent.horizontalCenter
        y: 4
        width: Math.min(rows.baseWidth, page.width - 40)
        compact: page.height < 520
    }
    ContentPage {
        id: rows
        anchors.fill: parent
        anchors.topMargin: sample.y + sample.height + 8
        forceWidth: true

        ContentSection {
            icon: "style"
            title: Translation.tr("Presets")

            SettingsChoice {
                // search: набір стиль preset style calm lively strict спокійний жвавий строгий
                title: Translation.tr("Preset")
                note: page.preset ? Translation.tr("Changes the corners, motion, press and glass at the same time") : Translation.tr("You use custom values now. A preset replaces them.")
                currentValue: page.preset
                onSelected: newValue => page.apply(newValue)
                options: [
                    { displayName: Translation.tr("Calm set"), value: "calm" },
                    { displayName: Translation.tr("Standard preset"), value: "usual" },
                    { displayName: Translation.tr("Lively"), value: "lively" },
                    { displayName: Translation.tr("Strict"), value: "strict" }
                ]
            }
            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 8
                Layout.rightMargin: 8
                spacing: 10
                SettingsNote {
                    Layout.leftMargin: 0
                    text: Translation.tr("Restores the default values on this page. Accessibility settings do not change.")
                }
                SButton {
                    // search: скинути типові reset defaults
                    text: Translation.tr("Reset all")
                    icon: "undo"
                    enabled: !page.untouched
                    onTriggered: page.resetAll()
                }
            }
        }

        ContentSection {
            icon: "rounded_corner"
            title: Translation.tr("Shape and text")

            SettingsSlider {
                // search: заокруглення радіус кути rounding radius corners
                icon: "rounded_corner"
                label: Translation.tr("Corners of controls")
                note: Translation.tr("Buttons, fields, cards, menus and panels. Also in KDE and GTK apps.")
                from: 0
                to: 200
                stepSize: 5
                usual: 100
                value: page.kit.corners
                onEdited: newValue => page.kit.corners = newValue
            }
            SettingsSlider {
                // search: заокруглення радіус кути вікно rounding radius window corners hyprland
                icon: "select_window"
                label: Translation.tr("Corners of windows")
                note: Translation.tr("Windows of all apps. A full-screen window has square corners.")
                from: 0
                to: 32
                usual: 16
                format: v => Translation.tr("%1 px").arg(Math.round(v))
                value: page.kit.windowCorners
                onEdited: newValue => page.kit.windowCorners = newValue
            }
            SettingsSlider {
                // search: шрифт кегль більший текст font scale larger text
                icon: "format_size"
                label: Translation.tr("Text size")
                note: Translation.tr("In panels and shell windows. Other apps have their own text size.")
                from: 85
                to: 130
                stepSize: 5
                usual: 100
                value: page.kit.textSize
                onEdited: newValue => page.kit.textSize = newValue
            }
            SettingsLink {
                // search: колір акцент accent color акцентний
                icon: "palette"
                label: Translation.tr("Accent color and fonts")
                page: "design"
                target: Translation.tr("Accent color")
            }
        }

        ContentSection {
            icon: "animation"
            title: Translation.tr("Motion")

            SettingsSlider {
                // search: тривалість повільно speed duration
                enabled: page.springy
                icon: "speed"
                label: Translation.tr("Animation speed")
                note: page.whyStill || Translation.tr("Menus, switches, cards and other items in panels")
                from: 50
                to: 200
                stepSize: 10
                usual: 100
                value: page.motion.shellSpeed
                onEdited: newValue => page.motion.shellSpeed = newValue
            }
            SettingsSlider {
                // search: пружина м'якість spring response stiffness
                enabled: page.springy
                icon: "airline_seat_recline_extra"
                label: Translation.tr("Softness of springs")
                note: page.whyStill || Translation.tr("At a higher value, the motion is longer and softer")
                from: 50
                to: 200
                stepSize: 5
                usual: 100
                value: page.kit.springPace
                onEdited: newValue => page.kit.springPace = newValue
            }
            SettingsSlider {
                // search: пружина відскок spring bounce damping
                enabled: page.springy
                icon: "sports_basketball"
                label: Translation.tr("Bounce of springs")
                note: page.whyStill || Translation.tr("How far items move past their position. At 0%, they stop immediately.")
                from: 0
                to: 200
                stepSize: 5
                usual: 100
                value: page.kit.springBounce
                onEdited: newValue => page.kit.springBounce = newValue
            }
            SettingsLink {
                // search: вікна робочі столи windows workspaces столи столів
                icon: "select_window"
                label: Translation.tr("Motion of windows and workspaces")
                page: "motion"
            }
        }

        ContentSection {
            icon: "touch_app"
            title: Translation.tr("Press")

            SettingsOption {
                // search: відскок рідке скло bounce liquid press
                enabled: page.springy && page.apple.refraction && !page.solid
                icon: "touch_app"
                label: Translation.tr("Springy buttons")
                note: enabled ? Translation.tr("A pressed button follows the pointer and becomes brighter") : page.whyFirm
                value: page.motion.liquidPress
                onEdited: newValue => page.motion.liquidPress = newValue
            }
            SettingsOption {
                // search: колір дія натиск червоний зелений жовтий синій color action press intent
                icon: "palette"
                label: Translation.tr("Colors of actions")
                note: Translation.tr("A pressed button shows its effect. Red removes, yellow changes, green adds and blue sends.")
                value: page.kit.actionColors
                onEdited: newValue => page.kit.actionColors = newValue
            }
            SettingsSlider {
                // search: збільшення натиск swell grow press scale swelling
                shown: page.presses
                icon: "open_in_full"
                label: Translation.tr("Growth")
                note: Translation.tr("How much a pressed button grows when there is space around it")
                from: 0
                to: 200
                stepSize: 5
                usual: 100
                value: page.kit.pressSwell
                onEdited: newValue => page.kit.pressSwell = newValue
            }
            SettingsSlider {
                // search: розтягування натиск stretch pull press stretching
                shown: page.presses
                icon: "swipe_right"
                label: Translation.tr("Stretch")
                note: Translation.tr("How far a button follows the pointer while you hold it")
                from: 0
                to: 200
                stepSize: 5
                usual: 100
                value: page.kit.pressStretch
                onEdited: newValue => page.kit.pressStretch = newValue
            }
            SettingsSlider {
                // search: відскок коливання натиск swing wobble release bounce
                shown: page.presses
                icon: "waves"
                label: Translation.tr("Swing after release")
                note: Translation.tr("How long a button moves after you release it")
                from: 0
                to: 130
                stepSize: 5
                usual: 100
                value: page.kit.pressBounce
                onEdited: newValue => page.kit.pressBounce = newValue
            }
        }

        ContentSection {
            icon: "water_drop"
            title: Translation.tr("Glass")

            SettingsSlider {
                // search: прозорість рівень opacity level percent transparency
                enabled: !page.solid && !page.apple.increaseContrast
                icon: "opacity"
                label: Translation.tr("Transparency level")
                note: !enabled ? page.whyFlat : Theme.glassFillThick !== undefined && value > 0 && value < 16 ? Translation.tr("Menus and dialogs are less transparent than panels. At 6% and less, they are opaque.") : Translation.tr("For all panels that do not have a custom level")
                from: 0
                to: Math.round(Appearance.maxGlassTransparency * 100)
                usual: Appearance.m3colors.darkmode ? 30 : 25 // Of regular glass, see Appearance.glassTransparency
                value: Math.round(Appearance.glassTransparency * 100)
                onEdited: newValue => {
                    page.apple.glassLevel = newValue;
                    page.apple.glass = newValue === usual ? "regular" : "custom";
                }
            }
            SettingsSlider {
                // search: радіус розмиття blur size strength radius
                enabled: !page.solid
                icon: "blur_on"
                label: Translation.tr("Blur strength")
                note: enabled ? "" : Translation.tr("Without transparency, there is no blur")
                from: 25
                to: 200
                stepSize: 5
                usual: 100
                value: page.apple.blurStrength
                onEdited: newValue => page.apple.blurStrength = newValue
            }
            SettingsSlider {
                // search: заломлення лінза рідке скло refraction lens bend liquid glass
                enabled: page.lens
                icon: "water_drop"
                label: Translation.tr("Refraction")
                note: page.whyFlat || Translation.tr("How much the edge of the glass bends the background. Panels change after you release the slider.")
                from: 0
                to: 200
                stepSize: 5
                usual: 100
                value: page.kit.glassBend
                onEdited: newValue => page.kit.glassBend = newValue
            }
            SettingsSlider {
                // search: блік край відблиск specular rim edge highlight light
                enabled: page.apple.specular && !page.apple.increaseContrast
                icon: "flare"
                label: Translation.tr("Edge brightness")
                note: page.apple.increaseContrast ? Translation.tr("When the contrast is increased, clear borders replace it")
                    : page.apple.specular ? "" : Translation.tr("Turn on “%1” on the page “%2” first").arg(Translation.tr("Edge highlight")).arg(Translation.tr("Transparency"))
                from: 0
                to: 160
                stepSize: 5
                usual: 100
                value: page.kit.glassRim
                onEdited: newValue => page.kit.glassRim = newValue
            }
            SettingsLink {
                // search: тіні шум окремі панелі shadows grain panels
                icon: "blur_on"
                label: Translation.tr("Custom panel levels, shadows and grain")
                page: "transparency"
            }
        }

        ContentSection {
            icon: "accessibility_new"
            title: Translation.tr("Accessibility")

            SettingsOption {
                // search: доступність заколисування нудота accessibility reduce motion
                enabled: page.motion.animations
                icon: "accessibility_new"
                label: Translation.tr("Reduce motion")
                note: enabled ? Translation.tr("Items fade in and out. They do not move or bounce.") : Translation.tr("All animations are off")
                value: page.apple.reduceMotion
                onEdited: newValue => page.apple.reduceMotion = newValue
            }
            SettingsOption {
                // search: increase contrast читабельність
                icon: "contrast"
                label: Translation.tr("Increase contrast")
                note: Translation.tr("Clearer borders and colors, almost opaque panels")
                value: page.apple.increaseContrast
                onEdited: newValue => page.apple.increaseContrast = newValue
            }
        }
    }
}
