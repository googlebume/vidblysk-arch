import QtQuick
import Quickshell
import qs.modules.common.functions
pragma Singleton
pragma ComponentBehavior: Bound

Singleton {
    id: root
    property QtObject m3colors
    property QtObject animation
    property QtObject animationCurves
    property QtObject colors
    property QtObject rounding
    property QtObject font
    property QtObject sizes
    property string syntaxHighlightingTheme

    // Apple design mode. Tokens that differ from Material branch on this.
    readonly property var appleOptions: Config.options.appearance.apple
    readonly property bool apple: true // The only design. Material branches are kept as they came from upstream
    readonly property bool animationsEnabled: appleOptions.motion.animations
    // The full liquid glass: light and fill flow. Without it the glass is still, as with the simpler effects
    readonly property bool liquidGlass: apple && !reduceMotion && appleOptions.refraction && appleOptions.motion.liquidPress
        && appleOptions.glass !== "solid" && !appleOptions.increaseContrast
    readonly property bool reduceMotion: apple && (appleOptions.reduceMotion || !animationsEnabled)
    readonly property real motionSpeed: Math.max(0.1, appleOptions.motion.shellSpeed / 100)
    function duration(ms: real): real { // Of any animation that happens once
        return !animationsEnabled ? 0 : appleOptions.reduceMotion ? Math.min(ms, 80) : ms / motionSpeed;
    }
    function velocity(pxPerSecond: real): real {
        return !animationsEnabled ? 1e6 : pxPerSecond * motionSpeed;
    }
    readonly property bool shadowsEnabled: !apple || appleOptions.shadows
    readonly property real shadowStrength: Math.max(0, Math.min(1, appleOptions.shadowStrength / 100)) // Above 1 Hyprland would blur under the shadow
    readonly property real glassTransparency: {
        if (appleOptions.glass === "solid") return 0;
        if (appleOptions.increaseContrast) return 0.08;
        if (appleOptions.glass === "clear") return m3colors.darkmode ? 0.5 : 0.42;
        if (appleOptions.glass === "custom") return Math.max(0, Math.min(maxGlassTransparency, appleOptions.glassLevel / 100));
        return m3colors.darkmode ? 0.3 : 0.25;
    }
    // Filled controls let the refracted background through too
    readonly property bool tintedGlass: apple && appleOptions.refraction !== false && appleOptions.glass !== "solid" && !appleOptions.increaseContrast
    // Hyprland blurs only what is more opaque than ignore_alpha in apple.lua (0.35, above the shadows)
    readonly property real maxGlassTransparency: 0.6

    // Background of every glass surface: Appearance.glass.dock.color
    component GlassSurface: QtObject {
        required property string key // In appearance.apple.surfaces
        property real common: root.glassTransparency
        property real limit: root.maxGlassTransparency
        readonly property int own: root.appleOptions.surfaces[key]
        readonly property real transparency: Math.min(limit, own < 0 || root.appleOptions.glass === "solid" || root.appleOptions.increaseContrast ? common : own / 100)
        readonly property color color: ColorUtils.transparentize(root.colors.colLayer0Base, transparency)
    }
    readonly property QtObject glass: QtObject {
        readonly property GlassSurface menuBar: GlassSurface { key: "menuBar" }
        readonly property GlassSurface dock: GlassSurface { key: "dock" }
        readonly property GlassSurface leftSidebar: GlassSurface { key: "leftSidebar" }
        readonly property GlassSurface rightSidebar: GlassSurface { key: "rightSidebar" }
        readonly property GlassSurface barPopups: GlassSurface { key: "barPopups" }
        readonly property GlassSurface notifications: GlassSurface { key: "notifications" }
        readonly property GlassSurface osd: GlassSurface { key: "osd" }
        readonly property GlassSurface search: GlassSurface { key: "search" }
        readonly property GlassSurface mediaControls: GlassSurface { key: "mediaControls" }
        readonly property GlassSurface cheatsheet: GlassSurface { key: "cheatsheet" }
        readonly property GlassSurface overlay: GlassSurface { key: "overlay"; limit: 0.5 } // Its ignore_alpha is 0.45, above the scrim
        readonly property GlassSurface wallpaperSelector: GlassSurface { key: "wallpaperSelector" }
        readonly property GlassSurface osk: GlassSurface { key: "osk" }
        readonly property GlassSurface session: GlassSurface { key: "session"; common: Math.min(0.25, root.glassTransparency) } // Covers the whole screen
        readonly property GlassSurface settings: GlassSurface { key: "settings" }
        readonly property GlassSurface qtApps: GlassSurface { // Same numbers as in apple_apps.py
            key: "qtApps"
            common: root.appleOptions.increaseContrast ? root.glassTransparency : ({ solid: 0, clear: 0.4, custom: root.glassTransparency })[root.appleOptions.glass] ?? 0.22
        }
    }

    // Transparency. The quadratic functions were derived from analysis of hand-picked transparency values.
    ColorQuantizer {
        id: wallColorQuant
        property string wallpaperPath: Config.options.background.wallpaperPath
        property bool wallpaperIsVideo: wallpaperPath.endsWith(".mp4") || wallpaperPath.endsWith(".webm") || wallpaperPath.endsWith(".mkv") || wallpaperPath.endsWith(".avi") || wallpaperPath.endsWith(".mov")
        source: Qt.resolvedUrl(wallpaperIsVideo ? Config.options.background.thumbnailPath : Config.options.background.wallpaperPath)
        depth: 0 // 2^0 = 1 color
        rescaleSize: 10
    }
    property real wallpaperVibrancy: (wallColorQuant.colors[0]?.hslSaturation + wallColorQuant.colors[0]?.hslLightness) / 2
    property real autoBackgroundTransparency: { // y = 0.5768x^2 - 0.759x + 0.2896
        let x = wallpaperVibrancy
        let y = 0.5768 * (x * x) - 0.759 * (x) + 0.2896
        return Math.max(0, Math.min(0.22, y)) - 0.12 * (m3colors.darkmode ? 0 : 1)
    }
    property real autoContentTransparency: 0.9
    property real backgroundTransparency: apple ? glassTransparency : Config?.options.appearance.transparency.enable ? Config?.options.appearance.transparency.automatic ? autoBackgroundTransparency : Config?.options.appearance.transparency.backgroundTransparency : 0
    property real contentTransparency: apple ? (m3colors.darkmode ? 0.88 : 0.45) : Config?.options.appearance.transparency.automatic ? autoContentTransparency : Config?.options.appearance.transparency.contentTransparency

    // The wallpaper moves the way workspaces slide. Its own direction only counts when they fade
    readonly property string workspaceDirection: {
        const style = appleOptions.motion.workspaceStyle;
        return style === "fade" ? "" : style.endsWith("vert") ? "vertical" : "horizontal";
    }
    function wallpaperMovesVertically(width: real, height: real): bool {
        const parallax = Config.options.background.parallax;
        if (workspaceDirection) return workspaceDirection === "vertical";
        return parallax.vertical || (parallax.autoVertical && height > width);
    }

    m3colors: QtObject {
        property bool darkmode: true
        property bool transparent: false
        property color m3background: "#141313"
        property color m3onBackground: "#e6e1e1"
        property color m3surface: "#141313"
        property color m3surfaceDim: "#141313"
        property color m3surfaceBright: "#3a3939"
        property color m3surfaceContainerLowest: "#0f0e0e"
        property color m3surfaceContainerLow: "#1c1b1c"
        property color m3surfaceContainer: "#201f20"
        property color m3surfaceContainerHigh: "#2b2a2a"
        property color m3surfaceContainerHighest: "#363435"
        property color m3onSurface: "#e6e1e1"
        property color m3surfaceVariant: "#49464a"
        property color m3onSurfaceVariant: "#cbc5ca"
        property color m3inverseSurface: "#e6e1e1"
        property color m3inverseOnSurface: "#313030"
        property color m3outline: "#948f94"
        property color m3outlineVariant: "#49464a"
        property color m3shadow: "#000000"
        property color m3scrim: "#000000"
        property color m3surfaceTint: "#cbc4cb"
        property color m3primary: "#cbc4cb"
        property color m3onPrimary: "#322f34"
        property color m3primaryContainer: "#2d2a2f"
        property color m3onPrimaryContainer: "#bcb6bc"
        property color m3inversePrimary: "#615d63"
        property color m3secondary: "#cac5c8"
        property color m3onSecondary: "#323032"
        property color m3secondaryContainer: "#4d4b4d"
        property color m3onSecondaryContainer: "#ece6e9"
        property color m3tertiary: "#d1c3c6"
        property color m3onTertiary: "#372e30"
        property color m3tertiaryContainer: "#31292b"
        property color m3onTertiaryContainer: "#c1b4b7"
        property color m3error: "#ffb4ab"
        property color m3onError: "#690005"
        property color m3errorContainer: "#93000a"
        property color m3onErrorContainer: "#ffdad6"
        property color m3primaryFixed: "#e7e0e7"
        property color m3primaryFixedDim: "#cbc4cb"
        property color m3onPrimaryFixed: "#1d1b1f"
        property color m3onPrimaryFixedVariant: "#49454b"
        property color m3secondaryFixed: "#e6e1e4"
        property color m3secondaryFixedDim: "#cac5c8"
        property color m3onSecondaryFixed: "#1d1b1d"
        property color m3onSecondaryFixedVariant: "#484648"
        property color m3tertiaryFixed: "#eddfe1"
        property color m3tertiaryFixedDim: "#d1c3c6"
        property color m3onTertiaryFixed: "#211a1c"
        property color m3onTertiaryFixedVariant: "#4e4447"
        property color m3success: "#B5CCBA"
        property color m3onSuccess: "#213528"
        property color m3successContainer: "#374B3E"
        property color m3onSuccessContainer: "#D1E9D6"
        property color term0: "#EDE4E4"
        property color term1: "#B52755"
        property color term2: "#A97363"
        property color term3: "#AF535D"
        property color term4: "#A67F7C"
        property color term5: "#B2416B"
        property color term6: "#8D76AD"
        property color term7: "#272022"
        property color term8: "#0E0D0D"
        property color term9: "#B52755"
        property color term10: "#A97363"
        property color term11: "#AF535D"
        property color term12: "#A67F7C"
        property color term13: "#B2416B"
        property color term14: "#8D76AD"
        property color term15: "#221A1A"
    }

    colors: QtObject {
        property color colSubtext: m3colors.m3outline
        // Layer 0
        property color colLayer0Base: root.apple ? m3colors.m3background : ColorUtils.mix(m3colors.m3background, m3colors.m3primary, Config.options.appearance.extraBackgroundTint ? 0.99 : 1)
        property color colLayer0: ColorUtils.transparentize(colLayer0Base, root.backgroundTransparency)
        property color colOnLayer0: m3colors.m3onBackground
        property color colLayer0Hover: root.apple ? ColorUtils.mix(colLayer0, colOnLayer0, 0.92) : ColorUtils.transparentize(ColorUtils.mix(colLayer0, colOnLayer0, 0.9, root.contentTransparency))
        property color colLayer0Active: root.apple ? ColorUtils.mix(colLayer0, colOnLayer0, 0.84) : ColorUtils.transparentize(ColorUtils.mix(colLayer0, colOnLayer0, 0.8, root.contentTransparency))
        property color colLayer0Border: root.apple ? (root.appleOptions.increaseContrast ? m3colors.m3outline : Qt.rgba(0, 0, 0, m3colors.darkmode ? 0.5 : 0.14))
            : ColorUtils.mix(root.m3colors.m3outlineVariant, colLayer0, 0.4)
        // Layer 1
        property color colLayer1Base: m3colors.m3surfaceContainerLow
        property color colLayer1: ColorUtils.solveOverlayColor(colLayer0Base, colLayer1Base, 1 - root.contentTransparency);
        property color colOnLayer1: m3colors.m3onSurfaceVariant;
        property color colOnLayer1Inactive: ColorUtils.mix(colOnLayer1, colLayer1, 0.45);
        property color colLayer1Hover: root.apple ? ColorUtils.applyAlpha(m3colors.m3onSurface, 0.09) : ColorUtils.transparentize(ColorUtils.mix(colLayer1, colOnLayer1, 0.92), root.contentTransparency)
        property color colLayer1Active: root.apple ? ColorUtils.applyAlpha(m3colors.m3onSurface, 0.17) : ColorUtils.transparentize(ColorUtils.mix(colLayer1, colOnLayer1, 0.85), root.contentTransparency);
        // Layer 2
        property color colLayer2Base: m3colors.m3surfaceContainer
        property color colLayer2: ColorUtils.solveOverlayColor(colLayer1Base, colLayer2Base, 1 - root.contentTransparency)
        property color colLayer2Hover: root.apple ? ColorUtils.applyAlpha(m3colors.m3onSurface, 0.13) : ColorUtils.solveOverlayColor(colLayer1Base, ColorUtils.mix(colLayer2Base, colOnLayer2, 0.90), 1 - root.contentTransparency)
        property color colLayer2Active: root.apple ? ColorUtils.applyAlpha(m3colors.m3onSurface, 0.21) : ColorUtils.solveOverlayColor(colLayer1Base, ColorUtils.mix(colLayer2Base, colOnLayer2, 0.80), 1 - root.contentTransparency);
        property color colLayer2Disabled: ColorUtils.solveOverlayColor(colLayer1Base, ColorUtils.mix(colLayer2Base, m3colors.m3background, 0.8), 1 - root.contentTransparency);
        property color colOnLayer2: m3colors.m3onSurface;
        property color colOnLayer2Disabled: ColorUtils.mix(colOnLayer2, m3colors.m3background, 0.4);
        // Layer 3
        property color colLayer3Base: m3colors.m3surfaceContainerHigh
        property color colLayer3: ColorUtils.solveOverlayColor(colLayer2Base, colLayer3Base, 1 - root.contentTransparency)
        property color colLayer3Hover: root.apple ? ColorUtils.applyAlpha(m3colors.m3onSurface, 0.16) : ColorUtils.solveOverlayColor(colLayer2Base, ColorUtils.mix(colLayer3Base, colOnLayer3, 0.90), 1 - root.contentTransparency)
        property color colLayer3Active: root.apple ? ColorUtils.applyAlpha(m3colors.m3onSurface, 0.24) : ColorUtils.solveOverlayColor(colLayer2Base, ColorUtils.mix(colLayer3Base, colOnLayer3, 0.80), 1 - root.contentTransparency);
        property color colOnLayer3: m3colors.m3onSurface;
        // Layer 4
        property color colLayer4Base: m3colors.m3surfaceContainerHighest
        property color colLayer4: ColorUtils.solveOverlayColor(colLayer3Base, colLayer4Base, 1 - root.contentTransparency)
        property color colLayer4Hover: ColorUtils.solveOverlayColor(colLayer3Base, ColorUtils.mix(colLayer4Base, colOnLayer4, 0.90), 1 - root.contentTransparency)
        property color colLayer4Active: ColorUtils.solveOverlayColor(colLayer3Base, ColorUtils.mix(colLayer4Base, colOnLayer4, 0.80), 1 - root.contentTransparency);
        property color colOnLayer4: m3colors.m3onSurface;
        // Primary
        property color colPrimary: m3colors.m3primary
        property color colOnPrimary: m3colors.m3onPrimary
        property color colPrimaryHover: root.apple ? ColorUtils.mix(colors.colPrimary, m3colors.m3onSurface, 0.92) : ColorUtils.mix(colors.colPrimary, colLayer1Hover, 0.87)
        property color colPrimaryActive: root.apple ? ColorUtils.mix(colors.colPrimary, m3colors.m3onSurface, 0.82) : ColorUtils.mix(colors.colPrimary, colLayer1Active, 0.7)
        readonly property color colSwitchOn: AppleDesign.accentColor("green", root.m3colors.darkmode, root.appleOptions.increaseContrast, colPrimary)
        // Fills of buttons and pills on glass. Text, icons, sliders and thin marks take colPrimary
        readonly property color colPrimaryGlass: root.tintedGlass ? AppleDesign.glassTint(colPrimary, colOnPrimary,
            ColorUtils.mix(colLayer0Base, AppleDesign.luminance(colOnPrimary) > 0.5 ? "#ffffff" : "#000000", 1 - root.maxGlassTransparency), 0.72) : colPrimary
        readonly property color colPrimaryGlassHover: ColorUtils.mix(colPrimaryGlass, Qt.alpha(m3colors.m3onSurface, colPrimaryGlass.a), 0.92)
        readonly property color colPrimaryGlassActive: ColorUtils.mix(colPrimaryGlass, Qt.alpha(m3colors.m3onSurface, colPrimaryGlass.a), 0.82)
        property color colPrimaryContainer: m3colors.m3primaryContainer
        property color colPrimaryContainerHover: ColorUtils.mix(colors.colPrimaryContainer, colors.colOnPrimaryContainer, 0.9)
        property color colPrimaryContainerActive: ColorUtils.mix(colors.colPrimaryContainer, colors.colOnPrimaryContainer, 0.8)
        property color colOnPrimaryContainer: m3colors.m3onPrimaryContainer
        // Secondary
        property color colSecondary: m3colors.m3secondary
        property color colSecondaryHover: ColorUtils.mix(m3colors.m3secondary, colLayer1Hover, 0.85)
        property color colSecondaryActive: ColorUtils.mix(m3colors.m3secondary, colLayer1Active, 0.4)
        property color colOnSecondary: m3colors.m3onSecondary
        property color colSecondaryContainer: m3colors.m3secondaryContainer
        property color colSecondaryContainerHover: ColorUtils.mix(m3colors.m3secondaryContainer, m3colors.m3onSecondaryContainer, 0.90)
        property color colSecondaryContainerActive: root.apple ? ColorUtils.mix(m3colors.m3secondaryContainer, m3colors.m3onSecondaryContainer, 0.8) : ColorUtils.mix(m3colors.m3secondaryContainer, m3colors.m3onSecondaryContainer, 0.54)
        readonly property color colSecondaryContainerGlass: Qt.alpha(colSecondaryContainer, root.tintedGlass ? 0.5 : 1)
        readonly property color colSecondaryContainerGlassHover: Qt.alpha(colSecondaryContainerHover, root.tintedGlass ? 0.6 : 1)
        readonly property color colSecondaryContainerGlassActive: Qt.alpha(colSecondaryContainerActive, root.tintedGlass ? 0.7 : 1)
        property color colOnSecondaryContainer: m3colors.m3onSecondaryContainer
        // Tertiary
        property color colTertiary: m3colors.m3tertiary
        property color colTertiaryHover: ColorUtils.mix(m3colors.m3tertiary, colLayer1Hover, 0.85)
        property color colTertiaryActive: ColorUtils.mix(m3colors.m3tertiary, colLayer1Active, 0.4)
        property color colTertiaryContainer: m3colors.m3tertiaryContainer
        property color colTertiaryContainerHover: ColorUtils.mix(m3colors.m3tertiaryContainer, m3colors.m3onTertiaryContainer, 0.90)
        property color colTertiaryContainerActive: ColorUtils.mix(m3colors.m3tertiaryContainer, colLayer1Active, 0.54)
        property color colOnTertiary: m3colors.m3onTertiary
        property color colOnTertiaryContainer: m3colors.m3onTertiaryContainer
        // Surface
        property color colBackgroundSurfaceContainer: ColorUtils.transparentize(m3colors.m3surfaceContainer, root.backgroundTransparency)
        property color colSurfaceContainerLow: ColorUtils.solveOverlayColor(m3colors.m3background, m3colors.m3surfaceContainerLow, 1 - root.contentTransparency)
        property color colSurfaceContainer: ColorUtils.solveOverlayColor(m3colors.m3surfaceContainerLow, m3colors.m3surfaceContainer, 1 - root.contentTransparency)
        property color colSurfaceContainerHigh: ColorUtils.solveOverlayColor(m3colors.m3surfaceContainer, m3colors.m3surfaceContainerHigh, 1 - root.contentTransparency)
        property color colSurfaceContainerHighest: ColorUtils.solveOverlayColor(m3colors.m3surfaceContainerHigh, m3colors.m3surfaceContainerHighest, 1 - root.contentTransparency)
        property color colSurfaceContainerHighestHover: ColorUtils.mix(m3colors.m3surfaceContainerHighest, m3colors.m3onSurface, 0.95)
        property color colSurfaceContainerHighestActive: ColorUtils.mix(m3colors.m3surfaceContainerHighest, m3colors.m3onSurface, 0.85)
        property color colOnSurface: m3colors.m3onSurface
        property color colOnSurfaceVariant: m3colors.m3onSurfaceVariant
        // Misc
        property color colTooltip: root.apple ? m3colors.m3surfaceContainerHigh : m3colors.m3inverseSurface
        property color colOnTooltip: root.apple ? m3colors.m3onSurface : m3colors.m3inverseOnSurface
        // SwiftUI controls (Apple mode): translucent fills sit on any surface or glass
        readonly property color colFill: ColorUtils.applyAlpha(m3colors.m3onSurface, root.appleOptions.increaseContrast ? 0.16 : m3colors.darkmode ? 0.12 : 0.08)
        readonly property color colFillHover: ColorUtils.applyAlpha(m3colors.m3onSurface, root.appleOptions.increaseContrast ? 0.22 : m3colors.darkmode ? 0.17 : 0.12)
        readonly property color colFillActive: ColorUtils.applyAlpha(m3colors.m3onSurface, root.appleOptions.increaseContrast ? 0.3 : m3colors.darkmode ? 0.24 : 0.2)
        readonly property color colSegment: root.tintedGlass ? (m3colors.darkmode ? "#b858585d" : "#8cffffff") : m3colors.darkmode ? "#6b6b70" : "#ffffff" // Raised selected segment of a segmented Picker
        readonly property color colSeparator: root.appleOptions.increaseContrast ? m3colors.m3outline : ColorUtils.applyAlpha(m3colors.m3onSurface, m3colors.darkmode ? 0.16 : 0.12)
        property color colScrim: ColorUtils.transparentize(m3colors.m3scrim, root.apple ? 0.7 : 0.5)
        property color colShadow: ColorUtils.transparentize(m3colors.m3shadow, 0.7)
        property color colOutline: m3colors.m3outline
        property color colOutlineVariant: m3colors.m3outlineVariant
        property color colError: m3colors.m3error
        property color colErrorHover: ColorUtils.mix(m3colors.m3error, colLayer1Hover, 0.85)
        property color colErrorActive: ColorUtils.mix(m3colors.m3error, colLayer1Active, 0.7)
        property color colOnError: m3colors.m3onError
        property color colErrorContainer: m3colors.m3errorContainer
        property color colErrorContainerHover: ColorUtils.mix(m3colors.m3errorContainer, m3colors.m3onErrorContainer, 0.90)
        property color colErrorContainerActive: ColorUtils.mix(m3colors.m3errorContainer, m3colors.m3onErrorContainer, 0.70)
        property color colOnErrorContainer: m3colors.m3onErrorContainer
    }

    rounding: QtObject {
        property int unsharpen: 2
        property int unsharpenmore: 6
        property int verysmall: root.apple ? 6 : 8
        property int small: root.apple ? 10 : 12
        property int normal: root.apple ? 14 : 17
        property int large: root.apple ? 20 : 23
        property int verylarge: root.apple ? 26 : 30
        property int full: 9999
        property int screenRounding: root.apple ? 24 : large
        property int windowRounding: 18
    }

    font: QtObject {
        property QtObject family: QtObject {
            property string main: root.apple ? root.appleOptions.font : Config.options.appearance.fonts.main
            property string numbers: root.apple ? root.appleOptions.font : Config.options.appearance.fonts.numbers
            property string title: root.apple ? root.appleOptions.font : Config.options.appearance.fonts.title
            property string iconMaterial: "Material Symbols Rounded"
            property string iconNerd: Config.options.appearance.fonts.iconNerd
            property string monospace: Config.options.appearance.fonts.monospace
            property string reading: Config.options.appearance.fonts.reading
            property string expressive: Config.options.appearance.fonts.expressive
        }
        property QtObject variableAxes: QtObject {
            property var main: ({
                "wght": root.apple ? 420 : 450,
                "wdth": 100,
            })
            property var numbers: ({
                "wght": 450,
            })
            property var title: ({ // Slightly bold weight for title
                "wght": root.apple ? 650 : 550, // Weight (Lowered to compensate for increased grade)
            })
        }
        property QtObject pixelSize: QtObject {
            property int smallest: 10
            property int smaller: 12
            property int smallie: 13
            property int small: root.apple ? 14 : 15
            property int normal: root.apple ? 15 : 16
            property int large: root.apple ? 16 : 17
            property int larger: root.apple ? 18 : 19
            property int huge: 22
            property int hugeass: 23
            property int title: huge
        }
    }

    animationCurves: QtObject {
        readonly property list<real> expressiveFastSpatial: root.apple ? [0.25, 1, 0.35, 1, 1, 1] : [0.42, 1.67, 0.21, 0.90, 1, 1] // Default, 350ms
        readonly property list<real> expressiveDefaultSpatial: root.apple ? [0.25, 1, 0.35, 1, 1, 1] : [0.38, 1.21, 0.22, 1.00, 1, 1] // Default, 500ms
        readonly property list<real> expressiveSlowSpatial: root.apple ? [0.25, 1, 0.35, 1, 1, 1] : [0.39, 1.29, 0.35, 0.98, 1, 1] // Default, 650ms
        readonly property list<real> expressiveEffects: [0.34, 0.80, 0.34, 1.00, 1, 1] // Default, 200ms
        readonly property list<real> emphasized: [0.05, 0, 2 / 15, 0.06, 1 / 6, 0.4, 5 / 24, 0.82, 0.25, 1, 1, 1]
        readonly property list<real> emphasizedFirstHalf: [0.05, 0, 2 / 15, 0.06, 1 / 6, 0.4, 5 / 24, 0.82]
        readonly property list<real> emphasizedLastHalf: [5 / 24, 0.82, 0.25, 1, 1, 1]
        readonly property list<real> emphasizedAccel: [0.3, 0, 0.8, 0.15, 1, 1]
        readonly property list<real> emphasizedDecel: [0.05, 0.7, 0.1, 1, 1, 1]
        readonly property list<real> standard: [0.2, 0, 0, 1, 1, 1]
        readonly property list<real> standardAccel: [0.3, 0, 1, 1, 1, 1]
        readonly property list<real> standardDecel: [0, 0, 0, 1, 1, 1]
        readonly property real expressiveFastSpatialDuration: root.duration(280)
        readonly property real expressiveDefaultSpatialDuration: root.duration(360)
        readonly property real expressiveSlowSpatialDuration: root.duration(450)
        readonly property real expressiveEffectsDuration: root.duration(160)
    }

    animation: QtObject {
        property QtObject elementMove: QtObject {
            property int duration: animationCurves.expressiveDefaultSpatialDuration
            property int type: Easing.BezierSpline
            property list<real> bezierCurve: animationCurves.expressiveDefaultSpatial
            property int velocity: root.velocity(650)
            property Component numberAnimation: Component {
                NumberAnimation {
                    duration: root.animation.elementMove.duration
                    easing.type: root.animation.elementMove.type
                    easing.bezierCurve: root.animation.elementMove.bezierCurve
                }
            }
        }

        property QtObject elementMoveSmall: QtObject {
            property int duration: animationCurves.expressiveFastSpatialDuration
            property int type: Easing.BezierSpline
            property list<real> bezierCurve: animationCurves.expressiveFastSpatial
            property int velocity: root.velocity(650)
            property Component numberAnimation: Component {
                NumberAnimation {
                    duration: root.animation.elementMoveSmall.duration
                    easing.type: root.animation.elementMoveSmall.type
                    easing.bezierCurve: root.animation.elementMoveSmall.bezierCurve
                }
            }
        }

        property QtObject elementMoveEnter: QtObject {
            property int duration: root.duration(300)
            property int type: Easing.BezierSpline
            property list<real> bezierCurve: animationCurves.emphasizedDecel
            property int velocity: root.velocity(650)
            property Component numberAnimation: Component {
                NumberAnimation {
                    alwaysRunToEnd: true
                    duration: root.animation.elementMoveEnter.duration
                    easing.type: root.animation.elementMoveEnter.type
                    easing.bezierCurve: root.animation.elementMoveEnter.bezierCurve
                }
            }
        }

        property QtObject elementMoveExit: QtObject {
            property int duration: root.duration(200)
            property int type: Easing.BezierSpline
            property list<real> bezierCurve: animationCurves.emphasizedAccel
            property int velocity: root.velocity(650)
            property Component numberAnimation: Component {
                NumberAnimation {
                    alwaysRunToEnd: true
                    duration: root.animation.elementMoveExit.duration
                    easing.type: root.animation.elementMoveExit.type
                    easing.bezierCurve: root.animation.elementMoveExit.bezierCurve
                }
            }
        }

        property QtObject elementMoveFast: QtObject {
            property int duration: animationCurves.expressiveEffectsDuration
            property int type: Easing.BezierSpline
            property list<real> bezierCurve: animationCurves.expressiveEffects
            property int velocity: root.velocity(850)
            property Component colorAnimation: Component { ColorAnimation {
                duration: root.animation.elementMoveFast.duration
                easing.type: root.animation.elementMoveFast.type
                easing.bezierCurve: root.animation.elementMoveFast.bezierCurve
            }}
            property Component numberAnimation: Component { NumberAnimation {
                alwaysRunToEnd: true
                duration: root.animation.elementMoveFast.duration
                easing.type: root.animation.elementMoveFast.type
                easing.bezierCurve: root.animation.elementMoveFast.bezierCurve
            }}
        }

        property QtObject elementResize: QtObject {
            property int duration: root.duration(300)
            property int type: Easing.BezierSpline
            property list<real> bezierCurve: animationCurves.emphasized
            property int velocity: root.velocity(650)
            property Component numberAnimation: Component {
                NumberAnimation {
                    alwaysRunToEnd: true
                    duration: root.animation.elementResize.duration
                    easing.type: root.animation.elementResize.type
                    easing.bezierCurve: root.animation.elementResize.bezierCurve
                }
            }
        }

        property QtObject clickBounce: QtObject {
            property int duration: root.duration(300)
            property int type: Easing.BezierSpline
            property list<real> bezierCurve: animationCurves.expressiveDefaultSpatial
            property int velocity: root.velocity(850)
            property Component numberAnimation: Component { NumberAnimation {
                alwaysRunToEnd: true
                duration: root.animation.clickBounce.duration
                easing.type: root.animation.clickBounce.type
                easing.bezierCurve: root.animation.clickBounce.bezierCurve
            }}
        }
        
        property QtObject scroll: QtObject {
            property int duration: !root.animationsEnabled ? 0 : root.reduceMotion ? Math.min(80, root.appleOptions.motion.scrollDuration) : root.appleOptions.motion.scrollDuration
            property int type: Easing.BezierSpline
            property list<real> bezierCurve: root.animationCurves.standardDecel
        }

        property QtObject menuDecel: QtObject {
            property int duration: root.duration(350)
            property int type: Easing.OutExpo
        }
    }

    sizes: QtObject {
        property real baseBarHeight: root.apple ? 32 : 40
        property bool barFloats: Config.options.bar.cornerStyle === 1 && Config.options.bar.vertical // The menu bar never does
        property real barHeight: barFloats ? 
            (baseBarHeight + root.sizes.hyprlandGapsOut * 2) : baseBarHeight
        property real barCenterSideModuleWidth: Config.options?.bar.verbose ? 360 : 140
        property real barCenterSideModuleWidthShortened: 280
        property real barCenterSideModuleWidthHellaShortened: 190
        property real barShortenScreenWidthThreshold: 1200 // Shorten if screen width is at most this value
        property real barHellaShortenScreenWidthThreshold: 1000 // Shorten even more...
        readonly property real controlHeight: 28 // SwiftUI .regular controls
        readonly property real controlHeightLarge: 34 // SwiftUI .large
        readonly property real windowControl: 16 // Close, minimize and zoom circles
        property real elevationMargin: 10
        property real fabShadowRadius: 5
        property real fabHoveredShadowRadius: 7
        property real hyprlandGapsOut: 5
        property real mediaControlsWidth: 440
        property real mediaControlsHeight: 160
        property real notificationPopupWidth: 410
        property real osdWidth: 180
        property real searchWidthCollapsed: 210
        property real searchWidth: 360
        property real sidebarWidth: 460
        property real sidebarWidthExtended: 750
        property real baseVerticalBarWidth: 46
        property real verticalBarWidth: Config.options.bar.cornerStyle === 1 ? 
            (baseVerticalBarWidth + root.sizes.hyprlandGapsOut * 2) : baseVerticalBarWidth
        property real wallpaperSelectorWidth: 1200
        property real wallpaperSelectorHeight: 690
        property real wallpaperSelectorItemMargins: 8
        property real wallpaperSelectorItemPadding: 6
    }

    syntaxHighlightingTheme: root.m3colors.darkmode ? "Monokai" : "ayu Light"
}
