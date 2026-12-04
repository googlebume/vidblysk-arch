import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets

StyledFlickable {
    id: root
    property real baseWidth: 600
    property bool forceWidth: false
    property real bottomContentPadding: Appearance.apple ? 32 : 100

    default property alias contentData: contentColumn.data

    clip: true
    contentHeight: contentColumn.implicitHeight + root.bottomContentPadding // Add some padding at the bottom
    implicitWidth: contentColumn.implicitWidth
    
    // Scrolls to the row with this name and lights it up for a moment
    function reveal(name: string, sectionTitle: string): void {
        settling.row = [name, sectionTitle];
        settling.restart();
        find(name, sectionTitle);
    }
    // Some rows get their contents from a script a moment later and push the others away, so the row is looked up again
    Timer {
        id: settling
        property var row: []
        interval: 1500
    }
    Timer {
        id: moved
        interval: 30 // The layout is done by then
        onTriggered: root.find(...settling.row)
    }
    Connections {
        target: contentColumn
        function onImplicitHeightChanged() { if (settling.running) moved.restart(); }
    }
    onMovementStarted: settling.stop() // The user scrolls
    function find(name: string, sectionTitle: string): void {
        const named = (item, wanted) => item.visible && item.height > 0 && (item.label === wanted || item.title === wanted || item.text === wanted || item.buttonText === wanted || item.mainText === wanted);
        const search = (item, wanted) => {
            for (const child of item.children) {
                if (!child.visible) continue;
                const found = named(child, wanted) ? child : search(child, wanted);
                if (found) return found;
            }
            return null;
        };
        const section = sectionTitle ? search(contentColumn, sectionTitle) : null;
        const row = (section ? search(section, name) : null) ?? search(contentColumn, name) ?? section;
        if (!row) return;
        const y = row.mapToItem(contentColumn, 0, 0).y;
        root.contentY = Math.max(0, Math.min(y - Math.max(24, (root.height - row.height) / 3), root.contentHeight - root.height));
        spotlight.show(row);
    }
    Rectangle {
        id: spotlight
        function show(row: Item): void {
            const place = row.mapToItem(root.contentItem, 0, 0, row.width, row.height);
            const inset = 4;
            x = place.x - inset;
            y = place.y - inset;
            width = place.width + inset * 2;
            height = place.height + inset * 2;
            fade.restart();
        }
        z: 1
        visible: opacity > 0
        opacity: 0
        radius: Appearance.rounding.small
        color: Qt.alpha(Appearance.colors.colPrimary, 0.16)
        border.width: 2
        border.color: Appearance.colors.colPrimary
        SequentialAnimation {
            id: fade
            PropertyAction { target: spotlight; property: "opacity"; value: 1 }
            PauseAnimation { duration: 1100 }
            NumberAnimation { target: spotlight; property: "opacity"; to: 0; duration: 500 }
        }
    }

    ColumnLayout {
        id: contentColumn
        width: Appearance.apple ? Math.min(root.baseWidth, root.width - 40) : root.forceWidth ? root.baseWidth : Math.max(root.baseWidth, implicitWidth)
        anchors {
            top: parent.top
            horizontalCenter: parent.horizontalCenter
            margins: Appearance.apple ? 8 : 20
        }
        spacing: Appearance.apple ? 24 : 30
    }

}
