pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import qs
import qs.services
import qs.modules.common
import qs.modules.ii.overlay
import qs.kit

StyledOverlayWidget {
    id: root
    minimumWidth: Math.max(310, column.implicitWidth + 24)
    minimumHeight: 130

    contentItem: OverlayBackground {
        radius: root.contentRadius
        Column {
            id: column
            anchors.centerIn: parent
            spacing: 10

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 10

                BigRecorderButton {
                    symbol: "screenshot_region"
                    label: Translation.tr("Screenshot of an area")
                    onTriggered: root.region("screenshot")
                }
                BigRecorderButton {
                    symbol: "photo_camera"
                    label: Translation.tr("Screenshot")
                    onTriggered: {
                        GlobalStates.overlayOpen = false;
                        Quickshell.execDetached(["bash", "-c", "grim - | wl-copy"]);
                    }
                }
                BigRecorderButton {
                    symbol: "screen_record"
                    label: Translation.tr("Record region")
                    onTriggered: root.region("recordWithSound")
                }
                BigRecorderButton {
                    symbol: "capture"
                    label: Translation.tr("Record the screen")
                    onTriggered: {
                        GlobalStates.overlayOpen = false;
                        Quickshell.execDetached([Directories.recordScriptPath, "--fullscreen", "--sound"]);
                    }
                }
            }
            SButton {
                anchors.horizontalCenter: parent.horizontalCenter
                controlSize: "large"
                borderShape: "capsule"
                icon: "animated_images"
                text: Translation.tr("Open the recordings folder")
                onTriggered: {
                    GlobalStates.overlayOpen = false;
                    Launch.command(["xdg-open", Config.options.screenRecord.savePath], "");
                }
            }
        }
    }

    function region(name: string): void {
        GlobalStates.overlayOpen = false;
        Quickshell.execDetached(["qs", "-p", Quickshell.shellPath(""), "ipc", "call", "region", name]);
    }

    component BigRecorderButton: SButton {
        id: bigButton
        property string symbol // The symbols of SButton are smaller
        implicitHeight: 66
        borderShape: "circle"
        SIcon {
            anchors.centerIn: parent
            name: bigButton.symbol
            size: 28
        }
        SHelpTag { text: bigButton.label }
    }
}
