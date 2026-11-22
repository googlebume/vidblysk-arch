import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.modules.common
import qs.modules.common.widgets
import qs.services
import qs.kit

/**
 * Says that the files of the shell were loaded again, or why they were not.
 */
Scope {
    id: root
    property bool failed
    property string errorString

    Connections {
        target: Quickshell
        function onReloadCompleted() {
            root.failed = false;
            root.errorString = "";
            popupLoader.loading = true;
        }
        function onReloadFailed(error: string) {
            popupLoader.active = false; // Any earlier popup
            root.failed = true;
            root.errorString = error;
            popupLoader.loading = true;
        }
    }

    LazyLoader { // It isn't needed most of the time
        id: popupLoader

        PanelWindow {
            id: popup
            exclusiveZone: 0
            anchors.top: true
            margins.top: 12
            implicitWidth: card.width
            implicitHeight: card.height
            WlrLayershell.namespace: "quickshell:reloadPopup"
            color: "transparent"

            Rectangle {
                id: card
                width: Math.min(content.implicitWidth + 32, (popup.screen?.width ?? 1280) - 80)
                height: content.height + 28
                radius: Theme.radius.sheet
                color: Appearance.glass.barPopups.color
                border.width: 1
                border.color: Appearance.colors.colLayer0Border
                Accessible.role: Accessible.AlertMessage
                Accessible.name: title.text

                GlassRim {}
                MouseArea { // A click anywhere closes it, the pointer over it keeps it open to be read
                    id: mouse
                    anchors.fill: parent
                    hoverEnabled: true
                    onPressed: popupLoader.active = false
                }
                Column {
                    id: content
                    x: 16
                    y: 14
                    width: card.width - 32
                    spacing: 10
                    Row {
                        spacing: 8
                        SIcon {
                            anchors.verticalCenter: parent.verticalCenter
                            name: root.failed ? "error" : "check_circle"
                            size: 20
                            filled: true
                            color: root.failed ? Theme.destructive : Theme.success
                        }
                        SText {
                            id: title
                            text: root.failed ? Translation.tr("Cannot reload the shell") : Translation.tr("Shell reloaded")
                            style: "title3"
                            emphasized: true
                        }
                    }
                    SText {
                        visible: text !== ""
                        width: Math.min(implicitWidth, parent.width)
                        text: root.errorString
                        textFormat: Text.PlainText
                        wrapMode: Text.Wrap
                        font.family: Theme.monoFamily
                    }
                    Rectangle { // Time until it closes by itself
                        width: parent.width
                        height: 4
                        radius: 2
                        color: Theme.track
                        Rectangle {
                            id: left
                            height: parent.height
                            radius: 2
                            color: root.failed ? Theme.destructive : Theme.accent
                            NumberAnimation on width {
                                from: content.width
                                to: 0
                                duration: root.failed ? 10000 : 1000
                                paused: running && mouse.containsMouse
                                onFinished: popupLoader.active = false
                            }
                        }
                    }
                }
            }
        }
    }
}
