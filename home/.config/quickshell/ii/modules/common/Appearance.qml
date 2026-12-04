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

    readonly property var appleOptions: Config.options.appearance.apple
    readonly property bool animationsEnabled: appleOptions.motion.animations
    // The full liquid glass: light and fill flow. Without it the glass is still, as with the simpler effects
    readonly property bool liquidGlass: !reduceMotion && appleOptions.refraction && appleOptions.motion.liquidPress
        && appleOptions.glass !== "solid" && !appleOptions.increaseContrast
    readonly property bool reduceMotion: appleOptions.reduceMotion || !animationsEnabled
    readonly property real motionSpeed: Math.max(0.1, appleOptions.motion.shellSpeed / 100)
    function duration(ms: real): real { // Of any animation that happens once
        return !animationsEnabled ? 0 : appleOptions.reduceMotion ? Math.min(ms, 80) : ms / motionSpeed;
    }
    readonly property KitLook kitLook: KitLook {}
    readonly property bool shadowsEnabled: appleOptions.shadows
    readonly property real shadowStrength: Math.max(0, Math.min(1, appleOptions.shadowStrength / 100)) // Above 1 Hyprland would blur under the shadow
    readonly property real glassTransparency: {
        if (appleOptions.glass === "solid") return 0;
        if (appleOptions.increaseContrast) return 0.08;
        if (appleOptions.glass === "clear") return m3colors.darkmode ? 0.5 : 0.42;
        if (appleOptions.glass === "custom") return Math.max(0, Math.min(maxGlassTransparency, appleOptions.glassLevel / 100));
        return m3colors.darkmode ? 0.3 : 0.25;
    }
    // Filled controls let the refracted background through too
    readonly property bool tintedGlass: appleOptions.refraction !== false && appleOptions.glass !== "solid" && !appleOptions.increaseContrast
    // Hyprland blurs only what is more opaque than ignore_alpha in apple.lua (0.35, above the shadows)
    readonly property real maxGlassTransparency: 0.6

    // Background of every glass surface: Appearance.glass.dock.color
    component GlassSurface: QtObject {
        required property string key // In appearance.apple.surfaces
        property real common: root.glassTransparency
        property real limit: root.maxGlassTransparency
        readonly property int own: root.appleOptions.surfaces[key]
        readonly property real transparency: Math.min(limit, own < 0 || root.appleOptions.glass === "solid" || root.appleOptions.increaseContrast ? common : own / 100)
        property color base: root.colors.colLayer0Base
        // Never nothing at all: by a trace of color Hyprland knows where the glass is
        readonly property color color: ColorUtils.transparentize(base, Math.min(transparency, 0.976))
    }
    component DockSurface: GlassSurface {
        key: "dock"
        readonly property var saved: Config.options.dock
        readonly property bool plain: root.appleOptions.glass === "solid" || root.appleOptions.increaseContrast // The levels do nothing
        // With more contrast the panel comes back, as under the widgets
        readonly property string style: root.appleOptions.increaseContrast && saved.style === "none" ? "material" : ["clear", "tinted", "edge", "none"].includes(saved.style) ? saved.style : "material"
        // The shader of ~/.config/hypr/custom/glass does both, a blur of its own and glass that is clearer than its shadow
        readonly property bool free: !plain && root.appleOptions.refraction
        common: style === "clear" && !plain ? 0.85 : root.glassTransparency // Same numbers as in dock_rule of apple.lua
        limit: free ? 1 : root.maxGlassTransparency
        readonly property int usualBlur: style === "clear" ? 30 : 100
        readonly property int blur: !free ? 100 : saved.blur >= 0 ? Math.min(100, saved.blur) : usualBlur
        base: style === "tinted" ? ColorUtils.mix(root.colors.colPrimary, root.colors.colLayer0Base, 0.45) : root.colors.colLayer0Base
        readonly property bool sheer: style === "none" || transparency > root.maxGlassTransparency // Marks on it need an outline
        // Windows and their names need more behind them than icons do: the less blur, the denser
        readonly property color previewColor: ColorUtils.transparentize(base, Math.min(root.maxGlassTransparency, style === "clear" ? root.glassTransparency : transparency) * (0.3 + 0.7 * blur / 100))
    }
    readonly property QtObject glass: QtObject {
        readonly property GlassSurface menuBar: GlassSurface { key: "menuBar" }
        readonly property DockSurface dock: DockSurface {}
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

    property real backgroundTransparency: glassTransparency
    property real contentTransparency: m3colors.darkmode ? 0.88 : 0.45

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
        property color colLayer0Base: m3colors.m3background
        property color colLayer0: ColorUtils.transparentize(colLayer0Base, root.backgroundTransparency)
        property color colOnLayer0: m3colors.m3onBackground
        property color colLayer0Border: root.appleOptions.increaseContrast ? m3colors.m3outline : Qt.rgba(0, 0, 0, m3colors.darkmode ? 0.5 : 0.14)
        // Layer 1
        property color colLayer1Base: m3colors.m3surfaceContainerLow
        property color colLayer1: ColorUtils.solveOverlayColor(colLayer0Base, colLayer1Base, 1 - root.contentTransparency);
        property color colOnLayer1: m3colors.m3onSurfaceVariant;
        property color colLayer1Hover: ColorUtils.applyAlpha(m3colors.m3onSurface, 0.09)
        property color colLayer1Active: ColorUtils.applyAlpha(m3colors.m3onSurface, 0.17)
        // Layer 2
        property color colLayer2Base: m3colors.m3surfaceContainer
        property color colLayer2: ColorUtils.solveOverlayColor(colLayer1Base, colLayer2Base, 1 - root.contentTransparency)
        property color colLayer2Hover: ColorUtils.applyAlpha(m3colors.m3onSurface, 0.13)
        property color colOnLayer2: m3colors.m3onSurface;
        // Layer 3
        property color colLayer3Base: m3colors.m3surfaceContainerHigh
        property color colLayer3: ColorUtils.solveOverlayColor(colLayer2Base, colLayer3Base, 1 - root.contentTransparency)
        property color colOnLayer3: m3colors.m3onSurface;
        // Layer 4
        // Primary
        property color colPrimary: m3colors.m3primary
        property color colOnPrimary: m3colors.m3onPrimary
        readonly property color colSwitchOn: AppleDesign.accentColor("green", root.m3colors.darkmode, root.appleOptions.increaseContrast, colPrimary)
        // Fills of buttons and pills on glass. Text, icons, sliders and thin marks take colPrimary
        readonly property color colPrimaryGlass: root.tintedGlass ? AppleDesign.glassTint(colPrimary, colOnPrimary,
            ColorUtils.mix(colLayer0Base, AppleDesign.luminance(colOnPrimary) > 0.5 ? "#ffffff" : "#000000", 1 - root.maxGlassTransparency), 0.72) : colPrimary
        readonly property color colPrimaryGlassHover: ColorUtils.mix(colPrimaryGlass, Qt.alpha(m3colors.m3onSurface, colPrimaryGlass.a), 0.92)
        readonly property color colPrimaryGlassActive: ColorUtils.mix(colPrimaryGlass, Qt.alpha(m3colors.m3onSurface, colPrimaryGlass.a), 0.82)
        property color colPrimaryContainer: m3colors.m3primaryContainer
        property color colOnPrimaryContainer: m3colors.m3onPrimaryContainer
        // Secondary
        property color colSecondary: m3colors.m3secondary
        property color colSecondaryHover: ColorUtils.mix(m3colors.m3secondary, colLayer1Hover, 0.85)
        property color colSecondaryContainer: m3colors.m3secondaryContainer
        property color colSecondaryContainerHover: ColorUtils.mix(m3colors.m3secondaryContainer, m3colors.m3onSecondaryContainer, 0.90)
        readonly property color colSecondaryContainerGlass: Qt.alpha(colSecondaryContainer, root.tintedGlass ? 0.5 : 1)
        property color colOnSecondaryContainer: m3colors.m3onSecondaryContainer
        // Tertiary
        property color colTertiary: m3colors.m3tertiary
        property color colTertiaryContainer: m3colors.m3tertiaryContainer
        property color colOnTertiaryContainer: m3colors.m3onTertiaryContainer
        // Surface
        property color colSurfaceContainerLow: ColorUtils.solveOverlayColor(m3colors.m3background, m3colors.m3surfaceContainerLow, 1 - root.contentTransparency)
        property color colOnSurface: m3colors.m3onSurface
        property color colOnSurfaceVariant: m3colors.m3onSurfaceVariant
        // Misc
        property color colTooltip: m3colors.m3surfaceContainerHigh
        // SwiftUI controls (Apple mode): translucent fills sit on any surface or glass
        readonly property color colFill: ColorUtils.applyAlpha(m3colors.m3onSurface, root.appleOptions.increaseContrast ? 0.16 : m3colors.darkmode ? 0.12 : 0.08)
        readonly property color colFillHover: ColorUtils.applyAlpha(m3colors.m3onSurface, root.appleOptions.increaseContrast ? 0.22 : m3colors.darkmode ? 0.17 : 0.12)
        readonly property color colFillActive: ColorUtils.applyAlpha(m3colors.m3onSurface, root.appleOptions.increaseContrast ? 0.3 : m3colors.darkmode ? 0.24 : 0.2)
        readonly property color colSeparator: root.appleOptions.increaseContrast ? m3colors.m3outline : ColorUtils.applyAlpha(m3colors.m3onSurface, m3colors.darkmode ? 0.16 : 0.12)
        property color colScrim: ColorUtils.transparentize(m3colors.m3scrim, 0.7)
        property color colShadow: ColorUtils.transparentize(m3colors.m3shadow, 0.7)
        property color colError: m3colors.m3error
    }

    rounding: QtObject {
        // Follows the corners chosen in Settings, as kit/Theme.qml does
        readonly property real corners: root.appleOptions.kit.corners / 100
        property int unsharpenmore: 6 * corners
        property int verysmall: 6 * corners
        property int small: 10 * corners
        property int normal: 14 * corners
        property int large: 20 * corners
        property int verylarge: 26 * corners
        property int full: 9999
        property int screenRounding: 24 * corners
        property int windowRounding: 18 * corners
    }

    font: QtObject {
        property QtObject family: QtObject {
            property string main: root.appleOptions.font
            property string numbers: root.appleOptions.font
            property string title: root.appleOptions.font
            property string iconMaterial: "Material Symbols Rounded"
            property string iconNerd: Config.options.appearance.fonts.iconNerd
            property string monospace: Config.options.appearance.fonts.monospace
            property string reading: Config.options.appearance.fonts.reading
            property string expressive: Config.options.appearance.fonts.expressive
        }
        property QtObject variableAxes: QtObject {
            property var main: ({
                "wght": 420,
                "wdth": 100,
            })
            property var numbers: ({
                "wght": 450,
            })
            property var title: ({ // Slightly bold weight for title
                "wght": 650,
            })
        }
        property QtObject pixelSize: QtObject {
            readonly property real scale: root.appleOptions.kit.textSize / 100 // As textScale of kit/Theme.qml
            property int smallest: Math.round(10 * scale)
            property int smaller: Math.round(12 * scale)
            property int smallie: Math.round(13 * scale)
            property int small: Math.round(14 * scale)
            property int normal: Math.round(15 * scale)
            property int large: Math.round(16 * scale)
            property int larger: Math.round(18 * scale)
            property int huge: Math.round(22 * scale)
            property int hugeass: Math.round(23 * scale)
            property int title: huge
        }
    }

    animationCurves: QtObject {
        readonly property list<real> expressiveFastSpatial: [0.25, 1, 0.35, 1, 1, 1] // Default, 350ms
        readonly property list<real> expressiveDefaultSpatial: [0.25, 1, 0.35, 1, 1, 1] // Default, 500ms
        readonly property list<real> expressiveEffects: [0.34, 0.80, 0.34, 1.00, 1, 1] // Default, 200ms
        readonly property list<real> emphasized: [0.05, 0, 2 / 15, 0.06, 1 / 6, 0.4, 5 / 24, 0.82, 0.25, 1, 1, 1]
        readonly property list<real> standardDecel: [0, 0, 0, 1, 1, 1]
        readonly property real expressiveDefaultSpatialDuration: root.duration(360)
        readonly property real expressiveEffectsDuration: root.duration(160)
    }

    animation: QtObject {
        property QtObject elementMove: QtObject {
            property int duration: animationCurves.expressiveDefaultSpatialDuration
            property int type: Easing.BezierSpline
            property list<real> bezierCurve: animationCurves.expressiveDefaultSpatial
            property Component numberAnimation: Component {
                NumberAnimation {
                    duration: root.animation.elementMove.duration
                    easing.type: root.animation.elementMove.type
                    easing.bezierCurve: root.animation.elementMove.bezierCurve
                }
            }
        }

        property QtObject elementMoveFast: QtObject {
            property int duration: animationCurves.expressiveEffectsDuration
            property int type: Easing.BezierSpline
            property list<real> bezierCurve: animationCurves.expressiveEffects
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
        
        property QtObject scroll: QtObject {
            property int duration: !root.animationsEnabled ? 0 : root.reduceMotion ? Math.min(80, root.appleOptions.motion.scrollDuration) : root.appleOptions.motion.scrollDuration
            property int type: Easing.BezierSpline
            property list<real> bezierCurve: root.animationCurves.standardDecel
        }
    }

    sizes: QtObject {
        property real baseBarHeight: 32
        property bool barFloats: Config.options.bar.cornerStyle === 1 && Config.options.bar.vertical // The menu bar never does
        property real barHeight: barFloats ? 
            (baseBarHeight + root.sizes.hyprlandGapsOut * 2) : baseBarHeight
        property real barShortenScreenWidthThreshold: 1200 // Shorten if screen width is at most this value
        readonly property real controlHeight: 28 // SwiftUI .regular controls
        readonly property real windowControl: 16 // Close, minimize and zoom circles
        property real elevationMargin: 10
        property real hyprlandGapsOut: 5
        property real mediaControlsWidth: 440
        property real mediaControlsHeight: 160
        property real notificationPopupWidth: 410
        property real osdWidth: 180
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
