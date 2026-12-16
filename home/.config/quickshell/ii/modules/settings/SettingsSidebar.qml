pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions

/**
 * Sidebar of the Settings window: search on top, below it the pages by group or what the search has found.
 */
Rectangle {
    id: root
    required property var pages
    required property int currentPage
    property bool windowActive: true
    signal pageSelected(int index)
    signal closeRequested()

    readonly property bool searching: searchField.text.trim().length > 0
    readonly property var results: searching ? SettingsNav.find(searchField.text) : []
    property int currentResult: 0
    onResultsChanged: currentResult = 0

    function focusSearch(): void {
        searchField.forceActiveFocus(Qt.ShortcutFocusReason);
        searchField.selectAll();
    }
    function openResult(index: int): void {
        const result = root.results[index];
        if (!result) return;
        root.currentResult = index;
        SettingsNav.open(result.page.id, result.isPage ? "" : result.label, result.section);
    }

    implicitWidth: 236
    radius: Appearance.rounding.windowRounding - 8 // Concentric with the window: it's inset by 8
    color: Appearance.colors.colLayer1
    border.width: 1
    border.color: Appearance.colors.colSeparator

    WindowControls {
        id: windowControls
        visible: Config.options.windows.showTitlebar
        x: 8
        y: 6
        windowActive: root.windowActive
        onCloseRequested: root.closeRequested()
    }

    ToolbarTextField {
        id: searchField
        search: true
        anchors {
            top: windowControls.visible ? windowControls.bottom : parent.top
            topMargin: windowControls.visible ? 4 : 8
            left: parent.left
            right: parent.right
            leftMargin: 8
            rightMargin: 8
        }
        height: 30
        topPadding: 0
        bottomPadding: 0
        verticalAlignment: TextInput.AlignVCenter
        placeholderText: Translation.tr("Search")
        Accessible.name: Translation.tr("Search settings")
        Keys.onDownPressed: root.searching ? root.currentResult = Math.min(root.currentResult + 1, root.results.length - 1) : pageList.forceActiveFocus(Qt.TabFocusReason)
        Keys.onUpPressed: root.currentResult = Math.max(root.currentResult - 1, 0)
        onAccepted: root.openResult(root.currentResult)
        Keys.onEscapePressed: {
            if (text) clear();
            else pageList.forceActiveFocus(Qt.OtherFocusReason);
        }
    }

    component Row: Item {
        id: row
        property bool selected: false
        property bool focusRing: false
        property string icon
        property string tile
        property string title
        property string subtitle
        signal pressed()
        readonly property bool emphasized: selected && root.windowActive // Gray in an inactive window
        implicitHeight: subtitle ? 46 : 32
        Accessible.role: Accessible.ListItem
        Accessible.name: subtitle ? `${title}, ${subtitle}` : title
        Accessible.selected: selected

        Rectangle {
            anchors.fill: parent
            anchors.leftMargin: 8
            anchors.rightMargin: 8
            anchors.topMargin: 1
            anchors.bottomMargin: 1
            radius: Appearance.rounding.verysmall
            color: row.emphasized ? Appearance.colors.colPrimaryGlass
                : row.selected ? Appearance.colors.colFillActive
                : rowMouse.pressed ? Appearance.colors.colLayer1Active
                : rowMouse.containsMouse ? Appearance.colors.colLayer1Hover : "transparent"

            Rectangle { // Focus ring, inside so that the list doesn't clip it
                visible: row.focusRing
                anchors.fill: parent
                anchors.margins: 2
                radius: parent.radius - 2
                color: "transparent"
                border.width: 2
                border.color: row.emphasized ? Appearance.colors.colOnPrimary : Appearance.colors.colPrimary
            }
            Rectangle {
                id: tile
                anchors.verticalCenter: parent.verticalCenter
                x: 6
                width: 22
                height: 22
                radius: 6
                color: AppleDesign.accents[row.tile][0]

                MaterialSymbol {
                    anchors.centerIn: parent
                    text: row.icon
                    iconSize: 16
                    fill: 1
                    color: "#ffffff"
                }
            }
            Column {
                anchors {
                    left: tile.right
                    leftMargin: 8
                    right: parent.right
                    rightMargin: 6
                    verticalCenter: parent.verticalCenter
                }
                StyledText {
                    width: parent.width
                    elide: Text.ElideRight
                    text: row.title
                    color: row.emphasized ? Appearance.colors.colOnPrimary : Appearance.colors.colOnLayer1
                }
                StyledText {
                    visible: row.subtitle.length > 0
                    width: parent.width
                    elide: Text.ElideRight
                    text: row.subtitle
                    font.pixelSize: Appearance.font.pixelSize.smaller
                    color: row.emphasized ? Appearance.colors.colOnPrimary : Appearance.colors.colSubtext
                }
            }
        }
        MouseArea {
            id: rowMouse
            anchors.fill: parent
            hoverEnabled: true
            onPressed: row.pressed()
        }
    }

    Control { // One tab stop, arrows move the selection
        id: pageList
        visible: !root.searching
        anchors {
            top: searchField.bottom
            topMargin: 6
            left: parent.left
            right: parent.right
            bottom: configFileButton.top
            bottomMargin: 6
        }
        focus: true
        focusPolicy: Qt.TabFocus
        Accessible.role: Accessible.List
        Accessible.name: Translation.tr("Settings pages")

        function select(index) {
            root.pageSelected(Math.max(0, Math.min(root.pages.length - 1, index)));
            pageList.focusReason = Qt.TabFocusReason; // Shows the ring once the keyboard is in use
        }
        Keys.onUpPressed: select(root.currentPage - 1)
        Keys.onDownPressed: select(root.currentPage + 1)
        Keys.onPressed: event => {
            if (event.modifiers === Qt.NoModifier && (event.key === Qt.Key_Home || event.key === Qt.Key_End)) {
                select(event.key === Qt.Key_Home ? 0 : root.pages.length - 1);
                event.accepted = true;
            } else if (!(event.modifiers & ~Qt.ShiftModifier) && /^[^\s\x00-\x1f\x7f]$/.test(event.text)) { // Typing starts a search
                searchField.forceActiveFocus(Qt.OtherFocusReason);
                searchField.text = event.text;
                event.accepted = true;
            }
        }

        contentItem: ListView {
            clip: true
            model: root.pages
            currentIndex: root.currentPage
            keyNavigationEnabled: false
            highlightFollowsCurrentItem: false
            boundsBehavior: Flickable.StopAtBounds
            cacheBuffer: 2000 // Rows differ in height, all of them have to exist for the scroll position to be right
            onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)
            Component.onCompleted: positionViewAtIndex(currentIndex, ListView.Contain)
            ScrollBar.vertical: StyledScrollBar {}

            delegate: Column {
                id: entry
                required property int index
                required property var modelData
                readonly property bool firstOfGroup: index === 0 || root.pages[index - 1].group !== modelData.group
                width: ListView.view.width
                StyledText {
                    visible: entry.firstOfGroup
                    leftPadding: 16
                    topPadding: entry.index === 0 ? 2 : 12
                    bottomPadding: 3
                    text: entry.modelData.group
                    font.pixelSize: Appearance.font.pixelSize.smaller
                    font.weight: Font.DemiBold
                    color: Appearance.colors.colSubtext
                }
                Row {
                    width: parent.width
                    icon: entry.modelData.icon
                    tile: entry.modelData.tile
                    title: entry.modelData.name
                    selected: root.currentPage === entry.index
                    focusRing: selected && pageList.visualFocus
                    onPressed: {
                        pageList.forceActiveFocus(Qt.MouseFocusReason);
                        pageList.focusReason = Qt.MouseFocusReason;
                        root.pageSelected(entry.index);
                    }
                }
            }
        }
    }

    ListView { // The focus stays in the field, arrows move through the results
        visible: root.searching && root.results.length > 0
        anchors.fill: pageList
        clip: true
        model: root.results
        currentIndex: root.currentResult
        highlightFollowsCurrentItem: false
        boundsBehavior: Flickable.StopAtBounds
        onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)
        ScrollBar.vertical: StyledScrollBar {}
        Accessible.role: Accessible.List
        Accessible.name: Translation.tr("Settings found")
        delegate: Row {
            required property int index
            required property var modelData
            width: ListView.view.width
            icon: modelData.icon || modelData.page.icon
            tile: modelData.page.tile
            title: modelData.label
            subtitle: modelData.isPage ? modelData.page.group : modelData.section && modelData.section !== modelData.page.name ? `${modelData.page.name} › ${modelData.section}` : modelData.page.name
            selected: root.currentResult === index
            onPressed: root.openResult(index)
        }
    }
    StyledText {
        visible: root.searching && root.results.length === 0
        anchors {
            top: pageList.top
            topMargin: 16
            left: parent.left
            right: parent.right
            margins: 16
        }
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        textFormat: Text.PlainText
        text: Translation.tr("Nothing found for “%1”").arg(searchField.text.trim())
        color: Appearance.colors.colSubtext
    }

    RippleButton {
        id: configFileButton
        property bool justCopied: false
        readonly property string filePath: FileUtils.trimFileProtocol(`${Directories.config}/illogical-impulse/config.json`)
        anchors {
            left: parent.left
            right: parent.right
            bottom: parent.bottom
            margins: 8
        }
        implicitHeight: 32
        padding: 0
        buttonRadius: Appearance.rounding.verysmall
        onClicked: Launch.open(`file://${filePath}`)
        altAction: () => {
            Quickshell.clipboardText = filePath;
            justCopied = true;
            revertTextTimer.restart();
        }

        contentItem: Item {
            MaterialSymbol {
                id: configFileIcon
                anchors.verticalCenter: parent.verticalCenter
                x: 9
                text: configFileButton.justCopied ? "check" : "edit_document"
                iconSize: 16
                color: Appearance.colors.colSubtext
            }
            StyledText {
                anchors {
                    left: configFileIcon.right
                    leftMargin: 11
                    right: parent.right
                    rightMargin: 6
                    verticalCenter: parent.verticalCenter
                }
                elide: Text.ElideRight
                text: configFileButton.justCopied ? Translation.tr("Path copied") : Translation.tr("Config file")
                color: Appearance.colors.colSubtext
            }
        }

        Timer {
            id: revertTextTimer
            interval: 1500
            onTriggered: configFileButton.justCopied = false
        }
        StyledToolTip {
            text: Translation.tr("Open the shell config file\nRight-click copies the path")
        }
    }
}
