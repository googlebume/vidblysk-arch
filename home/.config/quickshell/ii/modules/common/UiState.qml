import QtQuick
import Quickshell
import Quickshell.Io
import qs.modules.common.functions

/**
 * The look of the shell for other open apps that use the same components (HyprFM): ~/.local/state/quickshell/user/generated/ui.json.
 * Written only by the shell (shell.qml), whole and through a rename, at most once in 33 ms while a slider moves.
 * Names and units are those of kit/Theme.qml. Readers ignore keys they do not know; raise `version` only when a key changes its meaning.
 */
Scope {
    id: root
    required property KitLook look
    readonly property var options: Config.options.appearance.apple
    readonly property string content: JSON.stringify(Object.assign({ version: 1 }, look.values, {
        accent: Qt.color(Appearance.m3colors.m3primary).toString(),
        animations: options.motion.animations,
        glass: options.glass,
        refraction: options.refraction,
        specular: options.specular,
        transparency: {
            window: round(Appearance.glass.qtApps.transparency),
            sidebar: round(Appearance.glass.settings.transparency),
            menu: round(Appearance.glass.barPopups.transparency)
        },
        windowRadius: options.kit.windowCorners,
        shadow: options.shadows ? round(Appearance.shadowStrength) : 0
    }))
    property bool ready: false // The colors of the theme are loaded a moment after the start
    function round(v: real): real { return Math.round(v * 1000) / 1000; }

    onContentChanged: if (!pace.running) pace.start()
    onReadyChanged: if (!pace.running) pace.start()
    Component.onCompleted: pace.start()
    Timer { // Not restarted by later changes, or it would wait until the slider stops
        id: pace
        interval: 33
        onTriggered: if (Config.ready && ready) file.setText(root.content + "\n")
    }
    FileView {
        id: file
        path: FileUtils.trimFileProtocol(`${Directories.state}/user/generated/ui.json`)
        atomicWrites: true
        preload: false
        printErrors: false
    }
}
