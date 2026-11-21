pragma ComponentBehavior: Bound
import qs
import qs.kit
import qs.services
import qs.modules.common.widgets
import QtQuick
import Quickshell

/** One answer of an image board: its tags, its pictures in even rows, the way to the next page. */
Rectangle {
    id: root
    property var responseData
    property var tagInputField
    property string previewDownloadPath
    property string downloadPath
    property string nsfwPath

    property real availableWidth: parent?.width ?? 0
    property real rowTooShortThreshold: 190
    property real imageSpacing: 5
    property real responsePadding: 5
    readonly property bool paged: responseData.page != "" && responseData.page > 0

    anchors.left: parent?.left
    anchors.right: parent?.right
    implicitHeight: column.implicitHeight + responsePadding * 2
    radius: Theme.radius.card
    color: Theme.fill2
    border { width: Theme.increaseContrast ? 1 : 0; color: Theme.controlBorder }

    Component.onCompleted: availableWidth = width // Not a binding: the rows are not laid out on every frame of a resize
    onWidthChanged: updateWidthTimer.restart()
    Timer {
        id: updateWidthTimer
        interval: 100
        onTriggered: root.availableWidth = root.width
    }

    function layOut(): var {
        // Greedily add images to a row as long as rowHeight >= rowTooShortThreshold
        let i = 0;
        let rows = [];
        const responseList = root.responseData.images;
        const minRowHeight = rowTooShortThreshold;
        const availableImageWidth = availableWidth - root.imageSpacing - (responsePadding * 2);

        while (i < responseList.length) {
            let row = {
                height: 0,
                images: [],
            };
            let j = i;
            let combinedAspect = 0;
            let rowHeight = 0;

            // Try to add as many images as possible without going below minRowHeight
            while (j < responseList.length) {
                combinedAspect += responseList[j].aspect_ratio;
                // Subtract imageSpacing for each gap between images in the row
                let imagesInRow = j - i + 1;
                let totalSpacing = root.imageSpacing * (imagesInRow - 1);
                let rowAvailableWidth = availableImageWidth - totalSpacing;
                rowHeight = rowAvailableWidth / combinedAspect;
                if (rowHeight < minRowHeight) {
                    combinedAspect -= responseList[j].aspect_ratio;
                    imagesInRow -= 1;
                    totalSpacing = root.imageSpacing * (imagesInRow - 1);
                    rowAvailableWidth = availableImageWidth - totalSpacing;
                    rowHeight = rowAvailableWidth / combinedAspect;
                    break;
                }
                j++;
            }

            // If we couldn't add any image (shouldn't happen), add at least one
            if (j === i) {
                row.images.push(responseList[i]);
                row.height = availableImageWidth / responseList[i].aspect_ratio;
                rows.push(row);
                i++;
            } else {
                for (let k = i; k < j; k++) {
                    row.images.push(responseList[k]);
                }
                // Recalculate spacing for the final row
                let imagesInRow = j - i;
                let totalSpacing = root.imageSpacing * (imagesInRow - 1);
                let rowAvailableWidth = availableImageWidth - totalSpacing;
                row.height = rowAvailableWidth / combinedAspect;
                rows.push(row);
                i = j;
            }
        }
        return rows;
    }

    Column {
        id: column
        x: root.responsePadding
        y: root.responsePadding
        width: parent.width - x * 2
        spacing: root.imageSpacing

        Item {
            width: parent.width
            height: 28
            SText { x: 8; anchors.verticalCenter: parent.verticalCenter; emphasized: true; text: Booru.providers[root.responseData.provider].name }
            SText {
                visible: root.paged
                anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                level: "secondary"
                style: "subheadline"
                text: Translation.tr("Page %1").arg(root.responseData.page)
            }
        }
        StyledFlickable {
            width: parent.width
            height: tags.height
            visible: root.responseData.tags.length > 0
            contentWidth: tags.width
            clip: true
            Row {
                id: tags
                spacing: 4
                Repeater {
                    model: root.responseData.tags
                    SButton {
                        required property var modelData
                        controlSize: "small"
                        height: 24
                        borderShape: "capsule"
                        text: modelData
                        onTriggered: root.tagInputField.setText((root.tagInputField.text.length !== 0 ? root.tagInputField.text + " " : "") + modelData)
                    }
                }
            }
        }
        SText {
            visible: root.responseData.message.length > 0
            x: 8
            width: parent.width - 16
            bottomPadding: 6
            text: root.responseData.message
            wrapMode: Text.WordWrap
            textFormat: Text.MarkdownText
            onLinkActivated: link => {
                Qt.openUrlExternally(link);
                GlobalStates.sidebarLeftOpen = false;
            }
            HoverHandler { cursorShape: parent.hoveredLink !== "" ? Qt.PointingHandCursor : Qt.ArrowCursor }
        }
        Repeater {
            model: ScriptModel { values: root.layOut() }
            delegate: Row {
                id: imageRow
                required property var modelData
                spacing: root.imageSpacing
                Repeater {
                    model: imageRow.modelData.images
                    delegate: BooruImage {
                        required property var modelData
                        imageData: modelData
                        bounds: root
                        rowHeight: imageRow.modelData.height
                        imageRadius: Math.max(Theme.radius.small, Theme.concentric(root.radius, root.responsePadding))
                        // Download manually to reduce redundant requests or make sure downloading works
                        manualDownload: ["danbooru", "waifu.im", "t.alcy.cc", "konachan"].includes(root.responseData.provider)
                        previewDownloadPath: root.previewDownloadPath
                        downloadPath: root.downloadPath
                        nsfwPath: root.nsfwPath
                    }
                }
            }
        }
        SButton {
            visible: root.paged
            anchors.right: parent.right
            icon: "chevron_right"
            iconPosition: "trailing"
            text: Translation.tr("Next page")
            onTriggered: {
                root.tagInputField.text = `${root.responseData.tags.join(" ")} ${parseInt(root.responseData.page) + 1}`;
                root.tagInputField.accept();
            }
        }
    }
}
