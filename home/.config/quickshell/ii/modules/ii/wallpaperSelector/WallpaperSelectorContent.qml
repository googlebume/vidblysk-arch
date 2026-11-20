pragma ComponentBehavior: Bound
import qs
import qs.kit
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import qs.modules.ii.quickLook
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell

MouseArea {
    id: root
    property int columns: 4
    property real previewCellAspectRatio: 4 / 3
    property bool useDarkMode: Appearance.m3colors.darkmode
    property bool monitorIsFocused: true

    function updateThumbnails() {
        const totalImageMargin = (Appearance.sizes.wallpaperSelectorItemMargins + Appearance.sizes.wallpaperSelectorItemPadding) * 2;
        const thumbnailSizeName = Images.thumbnailSizeNameForDimensions(grid.cellWidth - totalImageMargin, grid.cellHeight - totalImageMargin);
        Wallpapers.generateThumbnail(thumbnailSizeName);
    }

    Connections {
        target: Wallpapers
        function onDirectoryChanged() {
            grid.currentIndex = 0;
            root.updateThumbnails();
        }
    }

    function handleFilePasting(event) {
        const currentClipboardEntry = Cliphist.entries[0];
        if (/^\d+\tfile:\/\/\S+/.test(currentClipboardEntry)) {
            const url = StringUtils.cleanCliphistEntry(currentClipboardEntry);
            Wallpapers.setDirectory(FileUtils.trimFileProtocol(decodeURIComponent(url)));
            event.accepted = true;
        } else {
            event.accepted = false; // No image, let text pasting proceed
        }
    }

    function selectWallpaperPath(filePath) {
        if (filePath && filePath.length > 0) {
            Wallpapers.select(filePath, root.useDarkMode);
            filterField.text = "";
        }
    }

    // The place of the window on the screen, for the picture that grows out of a cell
    property point windowAt
    property bool walked: false // The arrows were the last, so a space is not a part of the search
    function look(): void {
        const path = grid.model.get(grid.currentIndex, "filePath") ?? "";
        if (!Images.isValidImageByName(path)) return; // A folder, or nothing found
        const face = grid.itemAtIndex(grid.currentIndex)?.picture ?? null;
        QuickLook.open(path, face ? QuickLook.placeOf(face, windowAt.x, windowAt.y, face.radius) : null);
    }

    acceptedButtons: Qt.BackButton | Qt.ForwardButton
    onPressed: event => {
        if (event.button === Qt.BackButton) {
            Wallpapers.navigateBack();
        } else if (event.button === Qt.ForwardButton) {
            Wallpapers.navigateForward();
        }
    }

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Escape) {
            GlobalStates.wallpaperSelectorOpen = false;
            event.accepted = true;
        } else if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_V) { // Intercept Ctrl+V to handle "paste to go to" in pickers
            root.handleFilePasting(event);
        } else if (event.modifiers & Qt.AltModifier && event.key === Qt.Key_Up) {
            Wallpapers.navigateUp();
            event.accepted = true;
        } else if (event.modifiers & Qt.AltModifier && event.key === Qt.Key_Left) {
            Wallpapers.navigateBack();
            event.accepted = true;
        } else if (event.modifiers & Qt.AltModifier && event.key === Qt.Key_Right) {
            Wallpapers.navigateForward();
            event.accepted = true;
        } else if (event.key === Qt.Key_Left) {
            grid.moveSelection(-1);
            event.accepted = true;
        } else if (event.key === Qt.Key_Right) {
            grid.moveSelection(1);
            event.accepted = true;
        } else if (event.key === Qt.Key_Up) {
            grid.moveSelection(-grid.columns);
            event.accepted = true;
        } else if (event.key === Qt.Key_Down) {
            grid.moveSelection(grid.columns);
            event.accepted = true;
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            grid.activateCurrent();
            event.accepted = true;
        } else if (event.key === Qt.Key_Space && event.modifiers === Qt.NoModifier) {
            root.look();
            event.accepted = true;
        } else if (event.key === Qt.Key_Backspace) {
            if (filterField.text.length > 0) {
                filterField.text = filterField.text.substring(0, filterField.text.length - 1);
            }
            filterField.input.forceActiveFocus();
            event.accepted = true;
        } else if (event.modifiers & Qt.ControlModifier && event.key === Qt.Key_L) {
            addressBar.focusBreadcrumb();
            event.accepted = true;
        } else if (event.key === Qt.Key_Slash) {
            filterField.input.forceActiveFocus();
            event.accepted = true;
        } else if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) {
            event.accepted = false; // To the next control
        } else {
            if (event.text >= " " && !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier))) {
                filterField.input.forceActiveFocus(); // It selects the text, so the letter goes to the end after it
                filterField.input.cursorPosition = filterField.text.length;
                filterField.input.insert(filterField.text.length, event.text);
            }
            event.accepted = true;
        }
    }

    readonly property alias flow: flow
    StyledRectangularShadow {
        target: wallpaperGridBackground
        visible: !flow.on
    }
    PanelFlow {
        id: flow
        target: wallpaperGridBackground
        kind: "sheet"
        shown: GlobalStates.wallpaperSelectorOpen
        color: Appearance.glass.wallpaperSelector.color
        depth: Appearance.sizes.elevationMargin / 2 // The window ends there, a larger shadow would be cut
    }
    Rectangle {
        id: wallpaperGridBackground
        anchors { fill: parent; margins: Appearance.sizes.elevationMargin }
        focus: true
        border.width: flow.on ? 0 : 1
        border.color: Appearance.colors.colLayer0Border
        color: flow.on ? "transparent" : Appearance.glass.wallpaperSelector.color
        layer.enabled: flow.moving
        layer.smooth: true
        opacity: flow.contentOpacity
        transform: flow.contentTransform
        radius: Appearance.rounding.screenRounding - Appearance.sizes.hyprlandGapsOut + 1

        GlassRim {}

        RowLayout {
            id: mainLayout
            anchors.fill: parent
            spacing: 4

            Rectangle { // The places
                Layout.fillHeight: true
                Layout.margins: 4
                Layout.rightMargin: 0
                implicitWidth: 178
                color: Theme.fill
                radius: Theme.concentric(wallpaperGridBackground.radius, 4)

                SText {
                    id: heading
                    x: 14; y: 14
                    width: parent.width - x * 2
                    style: "headline"
                    elide: Text.ElideRight
                    text: Translation.tr("Pick a wallpaper")
                }
                Column {
                    anchors { top: heading.bottom; left: parent.left; right: parent.right; margins: 6; topMargin: 12 }
                    Repeater {
                        model: [
                            { icon: "home", name: Translation.tr("Home"), path: Directories.home },
                            { icon: "docs", name: Translation.tr("Documents"), path: Directories.documents },
                            { icon: "download", name: Translation.tr("Downloads"), path: Directories.downloads },
                            { icon: "image", name: Translation.tr("Pictures"), path: Directories.pictures },
                            { icon: "movie", name: Translation.tr("Videos"), path: Directories.videos },
                            { icon: "wallpaper", name: Translation.tr("Wallpapers"), path: `${Directories.pictures}/Wallpapers`, line: true },
                            ...(Config.options.policies.weeb === 1 ? [{ icon: "favorite", name: Translation.tr("Homework"), path: `${Directories.pictures}/homework` }] : []),
                        ]
                        SControl {
                            id: place
                            required property var modelData
                            readonly property bool current: `${Wallpapers.directory}` === `${Qt.resolvedUrl(modelData.path)}`
                            readonly property real above: modelData.line ? 13 : 0 // For the line over it
                            width: parent.width
                            height: 32 + above
                            label: modelData.name
                            Accessible.selected: current
                            onClicked: Wallpapers.setDirectory(modelData.path)
                            Rectangle {
                                visible: place.above > 0
                                x: 8; y: 6
                                width: parent.width - 16; height: 1
                                color: Theme.separator
                            }
                            Rectangle {
                                id: plate
                                y: place.above
                                width: parent.width; height: 32
                                radius: Theme.radius.control
                                color: place.current ? Theme.accent : place.down ? Theme.fillPressed : place.hovered ? Theme.fillHover : Qt.alpha(Theme.fillHover, 0)
                                Behavior on color { SFade {} }
                                SFocusRing { shown: place.focusVisible; targetRadius: parent.radius }
                                SIcon { x: 8; anchors.verticalCenter: parent.verticalCenter; size: 18; filled: place.current; name: place.modelData.icon; color: place.current ? Theme.accentInk : Theme.accent }
                                SText { x: 34; anchors.verticalCenter: parent.verticalCenter; width: parent.width - x - 8; elide: Text.ElideRight; text: place.modelData.name; color: place.current ? Theme.accentInk : Theme.label }
                            }
                        }
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true

                AddressBar {
                    id: addressBar
                    Layout.margins: 4
                    Layout.fillWidth: true
                    Layout.fillHeight: false
                    directory: Wallpapers.effectiveDirectory
                    onNavigateToDirectory: path => Wallpapers.setDirectory(path.length === 0 ? "/" : path)
                    radius: Theme.concentric(wallpaperGridBackground.radius, 4)
                }

                Item {
                    id: gridDisplayRegion
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    Loader { // Thumbnails are being made
                        active: Wallpapers.thumbnailGenerationRunning
                        anchors { left: parent.left; right: parent.right; bottom: parent.top; margins: 8; bottomMargin: 0 }
                        sourceComponent: SProgressView { value: Wallpapers.thumbnailGenerationProgress || null }
                    }

                    GridView {
                        id: grid
                        visible: count > 0
                        readonly property int columns: root.columns
                        property int currentIndex: 0

                        anchors.fill: parent
                        cellWidth: width / root.columns
                        cellHeight: cellWidth / root.previewCellAspectRatio
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        bottomMargin: toolbar.height + 16
                        ScrollBar.vertical: StyledScrollBar {}
                        Accessible.role: Accessible.List
                        Accessible.name: Translation.tr("Wallpapers")

                        Component.onCompleted: root.updateThumbnails()

                        function moveSelection(delta) {
                            currentIndex = Math.max(0, Math.min(count - 1, currentIndex + delta));
                            positionViewAtIndex(currentIndex, GridView.Contain);
                        }
                        function activateCurrent() { root.selectWallpaperPath(model.get(currentIndex, "filePath")); }

                        model: Wallpapers.folderModel
                        onCountChanged: currentIndex = Math.max(0, Math.min(count - 1, currentIndex))
                        delegate: WallpaperDirectoryItem {
                            required property int index
                            required property string fileName
                            required property string filePath
                            required property bool fileIsDir
                            required property url fileUrl
                            fileModelData: ({ fileName, filePath, fileIsDir, fileUrl }) // modelData turns to null before its cell goes
                            width: grid.cellWidth
                            height: grid.cellHeight
                            selected: index === grid.currentIndex
                            current: filePath === Config.options.background.wallpaperPath
                            onActivated: {
                                grid.currentIndex = index;
                                root.selectWallpaperPath(filePath);
                            }
                        }
                    }
                    SContentUnavailable {
                        anchors { fill: parent; bottomMargin: toolbar.height }
                        visible: grid.count === 0
                        icon: Wallpapers.searchQuery ? "search" : "folder_open"
                        title: Wallpapers.searchQuery ? Translation.tr("No results") : Translation.tr("No pictures here")
                    }

                    Rectangle { // Opaque: it is over thumbnails of the same surface
                        id: toolbar
                        anchors { bottom: parent.bottom; bottomMargin: 8; horizontalCenter: parent.horizontalCenter }
                        width: tools.width + 16
                        height: tools.height + 16
                        radius: height / 2
                        color: Theme.raisedBg
                        border.width: 1
                        border.color: Theme.controlBorder

                        Row {
                            id: tools
                            anchors.centerIn: parent
                            spacing: 4
                            component Tool: SButton {
                                property string tip: label
                                anchors.verticalCenter: parent.verticalCenter
                                borderShape: "circle"
                                buttonStyle: "plain"
                                controlSize: "large"
                                SHelpTag { text: parent.tip }
                            }
                            Tool {
                                icon: "open_in_new"
                                label: Translation.tr("Use the system file picker instead\nRight-click to make this the default behavior")
                                acceptedButtons: Qt.LeftButton | Qt.RightButton
                                function openPicker(): void {
                                    Wallpapers.openFallbackPicker(root.useDarkMode);
                                    GlobalStates.wallpaperSelectorOpen = false;
                                }
                                onTriggered: openPicker()
                                onRightClicked: {
                                    openPicker();
                                    Config.options.wallpaperSelector.useSystemFileDialog = true;
                                }
                            }
                            Tool {
                                icon: "ifl"
                                label: Translation.tr("Pick random from this folder")
                                onTriggered: Wallpapers.randomFromCurrentFolder()
                            }
                            Tool {
                                icon: root.useDarkMode ? "dark_mode" : "light_mode"
                                label: Translation.tr("Click to toggle light/dark mode\n(applied when wallpaper is chosen)")
                                onTriggered: root.useDarkMode = !root.useDarkMode
                            }
                            STextField {
                                id: filterField
                                anchors.verticalCenter: parent.verticalCenter
                                width: 240
                                controlSize: "large"
                                borderShape: "capsule"
                                icon: "search"
                                clearButton: true
                                title: Translation.tr("Search wallpapers")
                                prompt: input?.activeFocus ? Translation.tr("Search wallpapers") : Translation.tr("Hit \"/\" to search")
                                onTextChanged: {
                                    root.walked = false;
                                    Wallpapers.searchQuery = text;
                                }
                                onKeyPressed: event => {
                                    if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_V) { // "Paste to go to", as in pickers
                                        root.handleFilePasting(event);
                                        return;
                                    }
                                    const step = event.modifiers !== Qt.NoModifier ? 0 : event.key === Qt.Key_Down ? grid.columns : event.key === Qt.Key_Up ? -grid.columns
                                        : text ? 0 : event.key === Qt.Key_Right ? 1 : event.key === Qt.Key_Left ? -1 : 0;
                                    if (step) {
                                        grid.moveSelection(step);
                                        root.walked = true;
                                    } else if (event.key === Qt.Key_Space && event.modifiers === Qt.NoModifier && (root.walked || !text)) root.look();
                                    else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) grid.activateCurrent();
                                    else if (event.key === Qt.Key_Escape) GlobalStates.wallpaperSelectorOpen = false;
                                    else return;
                                    event.accepted = true;
                                }
                            }
                            Tool {
                                icon: "close"
                                label: Translation.tr("Cancel wallpaper selection")
                                onTriggered: GlobalStates.wallpaperSelectorOpen = false
                            }
                        }
                    }
                }
            }
        }
    }

    Connections {
        target: GlobalStates
        function onWallpaperSelectorOpenChanged() {
            if (GlobalStates.wallpaperSelectorOpen && root.monitorIsFocused) {
                filterField.input.forceActiveFocus();
            }
        }
    }

    Connections {
        target: Wallpapers
        function onChanged() {
            GlobalStates.wallpaperSelectorOpen = false;
        }
    }
}
