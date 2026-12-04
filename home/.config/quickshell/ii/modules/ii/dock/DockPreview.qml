pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Wayland
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.kit

/**
 * Windows of the app the pointer rests on, above its icon.
 */
Item {
    id: root
    required property var window
    property Item tile: null // A running app under the pointer
    property real bottomY: 0 // In the window
    property real centerX: 0
    readonly property alias show: previewPopup.show
    property Item dismissed: null // Clicked, so its windows stay hidden until the pointer goes elsewhere
    onTileChanged: if (tile !== dismissed) dismissed = null
    function dismiss(): void {
        dismissed = tile;
        previewPopup.show = false;
    }

    property real maxWindowPreviewHeight: 200
    property real maxWindowPreviewWidth: 300
    property real windowControlsHeight: 30

    PopupWindow {
        id: previewPopup
        property Item shownTile: null
        property var toplevels: shownTile?.toplevels ?? []
        property bool show: false
        readonly property bool covered: GlobalStates.launchpadOpen || GlobalStates.sessionOpen || GlobalStates.overviewOpen || PolkitService.active // By a screen that is above the dock
        readonly property bool wanted: !covered && ((!!root.tile && root.tile !== root.dismissed) || popupMouseArea.containsMouse)
        onCoveredChanged: if (covered) show = false

        function update(): void {
            if (show && root.tile) shownTile = root.tile; // From app to app without a delay
            timer.restart();
        }
        onWantedChanged: update()
        Connections {
            target: root
            function onTileChanged() { previewPopup.update(); }
        }
        onToplevelsChanged: if (toplevels.length === 0) show = false
        Timer { // First comes the name, then the windows
            id: timer
            interval: previewPopup.show ? 120 : Config.options.dock.previewDelay
            onTriggered: {
                if (flow.leaving && root.tile && root.tile !== previewPopup.shownTile) return restart(); // First back into the tile it came from
                if (root.tile) previewPopup.shownTile = root.tile;
                previewPopup.show = previewPopup.wanted && previewPopup.toplevels.length > 0;
            }
        }

        readonly property real screenWidth: root.window.screen.width
        anchor {
            window: root.window
            rect.x: -(screenWidth - root.window.width) / 2
            rect.y: root.bottomY
            adjustment: PopupAdjustment.None
            gravity: Edges.Top | Edges.Right
            edges: Edges.Top | Edges.Left
        }
        mask: Region { item: flow.leaving ? null : popupMouseArea }

        visible: flow.on ? flow.held : popupBackground.opacity > 0
        color: "transparent"
        implicitWidth: screenWidth
        implicitHeight: popupMouseArea.implicitHeight + root.windowControlsHeight + Appearance.sizes.elevationMargin * 2

        MouseArea {
            id: popupMouseArea
            anchors.bottom: parent.bottom
            implicitWidth: popupBackground.implicitWidth + Appearance.sizes.elevationMargin * 2
            implicitHeight: root.maxWindowPreviewHeight + root.windowControlsHeight + Appearance.sizes.elevationMargin * 2
            hoverEnabled: true
            x: Math.max(0, Math.min(parent.width - width, middle - width / 2))
            property real middle: 0
            Binding on middle { when: !flow.leaving; value: root.centerX + (previewPopup.width - root.window.width) / 2; restoreMode: Binding.RestoreNone }

            StyledRectangularShadow {
                target: popupBackground
                opacity: previewPopup.show ? 1 : 0
                visible: opacity > 0 && !flow.on
                Behavior on opacity {
                    NumberAnimation { duration: Theme.duration(160) }
                }
            }
            PanelFlow {
                id: flow
                target: popupBackground
                kind: "preview"
                depth: Appearance.sizes.elevationMargin / 2 // Or the window would cut the shadow
                shown: previewPopup.show
                color: Appearance.glass.dock.previewColor
                edge: "bottom"
                at: popupMouseArea.middle - popupMouseArea.x
                gap: Appearance.sizes.elevationMargin
            }

            Rectangle {
                id: popupBackground
                property real padding: 5
                opacity: flow.on ? flow.contentOpacity : previewPopup.show ? 1 : 0
                transform: flow.contentTransform
                visible: opacity > 0 || flow.held // The windows get their sizes on the way
                Behavior on opacity {
                    enabled: !flow.on
                    NumberAnimation { duration: Theme.duration(160) }
                }
                clip: true
                color: flow.on ? "transparent" : Appearance.glass.dock.previewColor
                GlassRim {}
                radius: Theme.radius.window
                anchors.bottom: parent.bottom
                anchors.bottomMargin: Appearance.sizes.elevationMargin
                anchors.horizontalCenter: parent.horizontalCenter
                implicitHeight: previewRowLayout.implicitHeight + padding * 2
                implicitWidth: previewRowLayout.implicitWidth + padding * 2
                readonly property bool springs: previewPopup.show && flow.contentOpacity === 1 // A drop on its way has springs of its own
                Behavior on implicitWidth { enabled: popupBackground.springs; SSpring {} }
                Behavior on implicitHeight { enabled: popupBackground.springs; SSpring {} }

                RowLayout {
                    id: previewRowLayout
                    anchors.centerIn: parent
                    Repeater {
                        model: ScriptModel {
                            values: previewPopup.toplevels
                        }
                        SControl {
                            id: card
                            required property var modelData
                            readonly property real inset: 6
                            readonly property real bar: root.windowControlsHeight
                            implicitWidth: Math.max(120, view.width) + inset * 2
                            implicitHeight: bar + root.maxWindowPreviewHeight + inset
                            Layout.fillHeight: true
                            focusable: false // The dock has no keyboard
                            label: modelData?.title ?? ""
                            onClicked: if (modelData) WindowActions.openToplevel(modelData)
                            plate: Rectangle {
                                parent: card
                                anchors.fill: parent
                                radius: Theme.concentric(popupBackground.radius, popupBackground.padding)
                                color: card.down ? Theme.fillPressed : card.hovered || close.hovered ? Theme.fillHover : card.modelData?.activated ? Theme.fill2 : "transparent"
                                Behavior on color { enabled: !card.down; SFade {} }
                            }
                            MouseArea { // SControl does not know this button
                                anchors.fill: parent
                                acceptedButtons: Qt.MiddleButton
                                cursorShape: undefined // Of what is below
                                onClicked: card.modelData?.close()
                            }
                            SText {
                                anchors { left: parent.left; right: close.left; leftMargin: card.inset + 4; rightMargin: 4 }
                                height: card.bar
                                verticalAlignment: Text.AlignVCenter
                                text: card.modelData?.title ?? ""
                                elide: Text.ElideRight
                            }
                            SControl {
                                id: close
                                anchors { right: parent.right; rightMargin: 3 }
                                y: (card.bar - height) / 2
                                width: 24
                                height: 24
                                focusable: false
                                label: Translation.tr("Close")
                                intent: "destructive"
                                onClicked: card.modelData?.close()
                                plate: Rectangle {
                                    parent: close
                                    anchors.fill: parent
                                    radius: height / 2
                                    color: close.down ? close.pressFill(Theme.fillPressed) : close.hovered ? Theme.fillHover : Theme.fill
                                }
                                SIcon { anchors.fill: parent; name: "close"; size: 14 }
                            }
                            ClippingRectangle {
                                x: (parent.width - width) / 2
                                y: card.bar + (root.maxWindowPreviewHeight - height) / 2
                                width: view.width
                                height: view.height
                                radius: Theme.concentric(card.plate.radius, card.inset)
                                color: "transparent"
                                ScreencopyView {
                                    id: view
                                    captureSource: card.modelData
                                    live: previewPopup.visible
                                    paintCursor: true
                                    constraintSize: Qt.size(root.maxWindowPreviewWidth, root.maxWindowPreviewHeight)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
