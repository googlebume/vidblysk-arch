pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.ii.overlay
import qs.modules.ii.sidebarRight.volumeMixer
import qs.kit

StyledOverlayWidget {
    id: root
    minimumWidth: 300
    minimumHeight: 380

    contentItem: OverlayBackground {
        radius: root.contentRadius

        ColumnLayout {
            anchors {
                fill: parent
                margins: 12
            }
            spacing: 8

            SPicker {
                Layout.fillWidth: true
                pickerStyle: "segmented"
                controlSize: "large"
                text: Translation.tr("Volume mixer")
                labelsHidden: true
                options: [
                    { tag: 0, icon: "media_output", text: Translation.tr("Output") },
                    { tag: 1, icon: "mic", text: Translation.tr("Input") }
                ]
                selection: swipeView.currentIndex
                onPicked: index => {
                    swipeView.setCurrentIndex(index);
                    selection = Qt.binding(() => swipeView.currentIndex);
                }
            }
            SwipeView {
                id: swipeView
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                property bool ready: false // Adding the pages changes the index too
                Component.onCompleted: {
                    setCurrentIndex(Persistent.states.overlay.volumeMixer.tabIndex);
                    ready = true;
                }
                onCurrentIndexChanged: if (ready) Persistent.states.overlay.volumeMixer.tabIndex = currentIndex

                VolumeDialogContent {
                    isSink: true
                }
                VolumeDialogContent {
                    isSink: false
                }
            }
        }
    }
}
