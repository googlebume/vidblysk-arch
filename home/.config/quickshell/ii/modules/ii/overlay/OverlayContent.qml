pragma ComponentBehavior: Bound
import QtQuick
import qs
import qs.modules.common
import qs.modules.common.widgets.widgetCanvas
import qs.kit
// Quickshell finds the types of a folder only when it is imported by name; the slots below load by path
import qs.modules.ii.overlay.crosshair
import qs.modules.ii.overlay.floatingImage
import qs.modules.ii.overlay.fpsLimiter
import qs.modules.ii.overlay.notes
import qs.modules.ii.overlay.recorder
import qs.modules.ii.overlay.resources
import qs.modules.ii.overlay.volumeMixer

Item {
    id: root
    focus: true

    Keys.onPressed: (event) => { // Esc to close
        if (event.key === Qt.Key_Escape) {
            GlobalStates.overlayOpen = false;
        }
    }

    Component { id: cC; Crosshair { modelData: OverlayContext.availableWidgets.find(w => w.identifier === 'crosshair') } }
    Component { id: cR; Recorder { modelData: OverlayContext.availableWidgets.find(w => w.identifier === 'recorder') } }
    Component { id: cV; VolumeMixer { modelData: OverlayContext.availableWidgets.find(w => w.identifier === 'volumeMixer') } }
    Component { id: cS; Resources { modelData: OverlayContext.availableWidgets.find(w => w.identifier === 'resources') } }
    Component { id: cN; Notes { modelData: OverlayContext.availableWidgets.find(w => w.identifier === 'notes') } }
    Component { id: cF; FpsLimiter { modelData: OverlayContext.availableWidgets.find(w => w.identifier === 'fpsLimiter') } }
    Component { id: cI; FloatingImage { modelData: OverlayContext.availableWidgets.find(w => w.identifier === 'floatingImage') } }
    property bool arrived: false
    Component.onCompleted: arrived = true
    scale: arrived || !Config.options.overlay.openingZoomAnimation || Theme.reduceMotion ? 1 : 1.08
    Behavior on scale { SSpring { response: 0.35; epsilon: 0.0005 } }

    Rectangle {
        anchors.fill: parent
        color: Theme.increaseContrast ? Theme.scrim : Appearance.colors.colScrim
        visible: Config.options.overlay.darkenScreen && opacity > 0
        opacity: (GlobalStates.overlayOpen && root.arrived) ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.duration(160) } }
    }

    WidgetCanvas {
        id: canvas
        anchors.fill: parent
        onClicked: GlobalStates.overlayOpen = false

        OverlayTaskbar {
            anchors {
                horizontalCenter: parent.horizontalCenter
                top: parent.top
                topMargin: 50
            }
        }

        Repeater { // One slot for each widget: a model of the open ones gave a widget the state of its neighbour when one was closed
            model: OverlayContext.availableWidgets
            Loader {
                id: slot
                required property var modelData
                readonly property bool wanted: Persistent.states.overlay.open.includes(modelData.identifier)
                active: wanted
                sourceComponent: ({ crosshair: cC, recorder: cR, volumeMixer: cV, resources: cS, notes: cN, fpsLimiter: cF, floatingImage: cI })[modelData.identifier]
                onLoaded: item.parent = canvas // Its place and its limits are those of the screen
            }
        }
    }
}
