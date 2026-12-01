import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.modules.common
import qs.services

/**
 * Cross-fades the whole screen between the light and the dark theme. Apps and the shell change their colors
 * at different moments, so a picture of the old theme covers them and fades out.
 */
Scope {
    id: root
    property bool active: false
    property bool covered: false // The picture is on the screen, the colors below can change
    property real opacity: 1

    // Calls MaterialThemeLoader.commitMode() when the old theme is covered
    function begin(): void {
        if (!Appearance.animationsEnabled) return MaterialThemeLoader.commitMode();
        if (root.active) { // Changed again before the end: the picture that is fading stays
            if (root.covered) MaterialThemeLoader.commitMode();
            return;
        }
        fade.stop();
        root.opacity = 1;
        root.covered = false;
        root.active = true;
        captureTimeout.restart();
    }

    function cover(): void {
        if (!root.active || root.covered) return;
        root.covered = true;
        captureTimeout.stop();
        MaterialThemeLoader.commitMode();
        fade.start();
    }

    Connections {
        target: MaterialThemeLoader
        function onModeRequested() { root.begin(); }
    }
    Timer { // No picture came: change the theme without it
        id: captureTimeout
        interval: 150
        onTriggered: root.cover()
    }
    NumberAnimation {
        id: fade
        target: root
        property: "opacity"
        to: 0
        duration: 450 / Appearance.motionSpeed
        easing.type: Easing.InOutCubic // The slow start hides that apps follow the shell a moment later
        onFinished: root.active = false
    }

    Variants {
        model: root.active ? Quickshell.screens : []

        PanelWindow {
            id: panel
            required property var modelData
            screen: modelData
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "quickshell:themeFade"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            anchors { top: true; bottom: true; left: true; right: true }
            mask: Region {} // Clicks go through

            ScreencopyView {
                id: view
                anchors.fill: parent
                captureSource: panel.screen
                live: false
                opacity: root.opacity
            }
            Connections { // The first frame with the picture has reached the compositor
                target: view.Window.window
                enabled: view.hasContent && !root.covered
                function onFrameSwapped() { root.cover(); }
            }
        }
    }
}
