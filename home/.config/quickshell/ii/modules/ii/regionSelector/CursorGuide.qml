import QtQuick
import qs.services
import qs.kit

/** A drop by the pointer that says what the selection is for. The words go away after a second. */
Item {
    id: root
    property var action
    property var selectionMode

    readonly property string description: switch (root.action) {
    case RegionSelection.SnipAction.Copy:
    case RegionSelection.SnipAction.Edit:
        return Translation.tr("Copy region (LMB) or annotate (RMB)");
    case RegionSelection.SnipAction.Search:
        return Translation.tr("Search with Google Lens");
    case RegionSelection.SnipAction.CharRecognition:
        return Translation.tr("Recognize text");
    case RegionSelection.SnipAction.Record:
    case RegionSelection.SnipAction.RecordWithSound:
        return Translation.tr("Record region");
    default:
        return "";
    }
    readonly property string materialSymbol: switch (root.action) {
    case RegionSelection.SnipAction.Copy:
    case RegionSelection.SnipAction.Edit:
        return "content_cut";
    case RegionSelection.SnipAction.Search:
        return "image_search";
    case RegionSelection.SnipAction.CharRecognition:
        return "document_scanner";
    case RegionSelection.SnipAction.Record:
    case RegionSelection.SnipAction.RecordWithSound:
        return "videocam";
    default:
        return "";
    }

    property bool showDescription: true
    onActionChanged: {
        showDescription = true;
        descTimeout.restart();
    }
    onVisibleChanged: if (visible) descTimeout.restart()
    Timer {
        id: descTimeout
        interval: 1600
        onTriggered: root.showDescription = false
    }

    readonly property real margins: 8
    readonly property real fullWidth: row.implicitWidth + 24 + margins * 2 // With the words, for keeping it on the screen
    implicitWidth: content.width + margins * 2
    implicitHeight: content.height + margins * 2

    Rectangle {
        id: content
        x: root.margins
        y: root.margins
        height: 38
        width: root.showDescription ? row.implicitWidth + 24 : height
        clip: true
        topLeftRadius: Math.min(Theme.radius.small, height / 2)
        topRightRadius: height / 2
        bottomLeftRadius: height / 2
        bottomRightRadius: height / 2
        color: Theme.accent
        Behavior on width { SSpring { response: 0.35; dampingFraction: 0.85 } }

        Row {
            id: row
            x: 9
            height: parent.height
            spacing: 10
            SIcon { anchors.verticalCenter: parent.verticalCenter; name: root.materialSymbol; size: 20; color: Theme.accentInk }
            SText {
                anchors.verticalCenter: parent.verticalCenter
                text: root.description
                color: Theme.accentInk
                opacity: root.showDescription ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Theme.duration(160) } }
            }
        }
    }
}
