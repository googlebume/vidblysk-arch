import QtQuick
import Quickshell
import qs.kit
import "kitWords.js" as KitWords
import "functions/levendist.js" as Levendist

/**
 * Gives the kit (qs.kit, a port of SwiftUI) the look chosen in Settings. Appearance holds one, so it works in every process.
 * The same values go to other open apps through UiState.qml. A new one is added in three places: Config.qml `kit`, here and there.
 */
Scope {
    id: root
    readonly property var options: Config.options.appearance.apple
    readonly property var kit: options.kit
    // Off is not the same as reduced: nothing moves and nothing fades
    readonly property bool still: !options.motion.animations
    readonly property real slow: still ? 0.01 : 1 / Appearance.motionSpeed
    readonly property bool solid: options.glass === "solid"
    readonly property bool liquid: options.motion.liquidPress && options.refraction && !solid

    // Name in Theme → value. UiState writes the same map
    readonly property var values: ({
        dark: Appearance.m3colors.darkmode,
        increaseContrast: options.increaseContrast,
        reduceMotion: options.reduceMotion || still,
        reduceTransparency: solid,
        liquid: liquid,
        textScale: kit.textSize / 100,
        slow: slow,
        radiusScale: kit.corners / 100,
        springPace: kit.springPace / 100,
        springBounce: kit.springBounce / 100,
        pressSwell: kit.pressSwell / 100,
        pressStretch: kit.pressStretch / 100,
        pressBounce: kit.pressBounce / 100,
        glassBend: options.refraction ? kit.glassBend / 100 : 0,
        glassBlur: options.blurStrength / 100,
        glassRim: options.specular ? kit.glassRim / 100 : 0,
        actionColors: kit.actionColors,
        fontFamily: options.font,
        monoFamily: Config.options.appearance.fonts.monospace
    })
    // The map changes as a whole with every option, but only what differs is assigned: a slider moves one property, not the whole shell
    onValuesChanged: apply()
    Component.onCompleted: {
        apply();
        speak();
        // The lists of the kit search as everything else does, with "Find words with errors" too
        Theme.search = (items, typed) => Config.options.search.sloppy ? Levendist.search(items, typed) : [];
    }
    function apply(): void {
        for (const key in values) if (Theme[key] !== values[key]) Theme[key] = values[key];
    }
    readonly property string language: Config.options.language.ui === "auto" ? Qt.locale().name : Config.options.language.ui
    onLanguageChanged: speak()
    function speak(): void { Theme.translate = language.startsWith("uk") ? null : KitWords.english; } // A Binding can't carry a function
    Binding { target: Theme; property: "customAccent"; value: Appearance.m3colors.m3primary }
    // Hyprland blurs what is behind a window, never the window's own content. So a menu or an alert may let something through only
    // where nothing of its own window lies under it: in the shell, whose menus have windows of their own (MenuWindow.qml).
    // Settings and the other apps keep it solid. Below 0.4 Hyprland would not blur it
    property bool overOthers: false // shell.qml sets it
    readonly property real glassFill: Math.max(0.4, 1 - Appearance.glass.barPopups.transparency)
    Binding { target: Theme; property: "glassFill"; value: root.overOthers ? root.glassFill : 1 }
}
