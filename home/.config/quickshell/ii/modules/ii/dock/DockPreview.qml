pragma ComponentBehavior: Bound
import Qt5Compat.GraphicalEffects
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Wayland
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions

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
        readonly property bool wanted: (!!root.tile && root.tile !== root.dismissed) || popupMouseArea.containsMouse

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
        mask: Region { item: popupMouseArea }

        visible: popupBackground.opacity > 0
        color: "transparent"
        implicitWidth: screenWidth
        implicitHeight: popupMouseArea.implicitHeight + root.windowControlsHeight + Appearance.sizes.elevationMargin * 2

        MouseArea {
            id: popupMouseArea
            anchors.bottom: parent.bottom
            implicitWidth: popupBackground.implicitWidth + Appearance.sizes.elevationMargin * 2
            implicitHeight: root.maxWindowPreviewHeight + root.windowControlsHeight + Appearance.sizes.elevationMargin * 2
            hoverEnabled: true
            x: Math.max(0, Math.min(parent.width - width, root.centerX + (parent.width - root.window.width) / 2 - width / 2))

            StyledRectangularShadow {
                target: popupBackground
                opacity: previewPopup.show ? 1 : 0
                visible: opacity > 0
                Behavior on opacity {
                    animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
                }
            }

            Rectangle {
                id: popupBackground
                property real padding: 5
                opacity: previewPopup.show ? 1 : 0
                visible: opacity > 0
                Behavior on opacity {
                    animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
                }
                clip: true
                color: Appearance.glass.dock.color
                GlassRim {}
                radius: Appearance.rounding.normal
                anchors.bottom: parent.bottom
                anchors.bottomMargin: Appearance.sizes.elevationMargin
                anchors.horizontalCenter: parent.horizontalCenter
                implicitHeight: previewRowLayout.implicitHeight + padding * 2
                implicitWidth: previewRowLayout.implicitWidth + padding * 2
                Behavior on implicitWidth {
                    animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
                }
                Behavior on implicitHeight {
                    animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
                }

                RowLayout {
                    id: previewRowLayout
                    anchors.centerIn: parent
                    Repeater {
                        model: ScriptModel {
                            values: previewPopup.toplevels
                        }
                        RippleButton {
                            id: windowButton
                            Layout.fillHeight: true
                            required property var modelData
                            padding: 0
                            buttonRadius: Appearance.apple ? popupBackground.radius - popupBackground.padding : Appearance.rounding.small
                            middleClickAction: () => {
                                windowButton.modelData?.close();
                            }
                            onClicked: {
                                if (windowButton.modelData) WindowActions.openToplevel(windowButton.modelData);
                            }
                            contentItem: ColumnLayout {
                                implicitWidth: screencopyView.implicitWidth
                                implicitHeight: screencopyView.implicitHeight

                                ButtonGroup {
                                    contentWidth: parent.width - anchors.margins * 2
                                    StyledText {
                                        Layout.margins: 5
                                        Layout.fillWidth: true
                                        font.pixelSize: Appearance.font.pixelSize.small
                                        text: windowButton.modelData?.title
                                        elide: Text.ElideRight
                                        color: Appearance.m3colors.m3onSurface
                                    }
                                    GroupButton {
                                        id: closeButton
                                        colBackground: Appearance.apple ? Appearance.colors.colFill : ColorUtils.transparentize(Appearance.colors.colSurfaceContainer)
                                        colBackgroundHover: Appearance.apple ? Appearance.colors.colFillHover : Appearance.colors.colLayer1Hover
                                        Accessible.name: Translation.tr("Close")
                                        baseWidth: root.windowControlsHeight
                                        baseHeight: root.windowControlsHeight
                                        buttonRadius: Appearance.rounding.full
                                        contentItem: MaterialSymbol {
                                            anchors.centerIn: parent
                                            horizontalAlignment: Text.AlignHCenter
                                            text: "close"
                                            iconSize: Appearance.font.pixelSize.normal
                                            color: Appearance.m3colors.m3onSurface
                                        }
                                        onClicked: {
                                            windowButton.modelData?.close();
                                        }
                                    }
                                }
                                Item {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    implicitHeight: screencopyView.height
                                    implicitWidth: screencopyView.width
                                    ScreencopyView {
                                        id: screencopyView
                                        anchors.centerIn: parent
                                        captureSource: windowButton.modelData
                                        live: true
                                        paintCursor: true
                                        constraintSize: Qt.size(root.maxWindowPreviewWidth, root.maxWindowPreviewHeight)
                                        layer.enabled: true
                                        layer.effect: OpacityMask {
                                            maskSource: Rectangle {
                                                width: screencopyView.width
                                                height: screencopyView.height
                                                radius: windowButton.buttonRadius
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
