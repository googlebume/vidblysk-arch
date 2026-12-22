//@ pragma UseQApplication
//@ pragma Env QS_NO_RELOAD_POPUP=1
//@ pragma Env QT_QUICK_CONTROLS_STYLE=Basic
//@ pragma Env QT_QUICK_FLICKABLE_WHEEL_DECELERATION=10000

// Adjust this to make the app smaller or larger
//@ pragma Env QT_SCALE_FACTOR=1

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions as CF
import qs.modules.settings

ApplicationWindow {
    id: root
    property string firstRunFilePath: CF.FileUtils.trimFileProtocol(`${Directories.state}/user/first_run.txt`)
    property string firstRunFileContent: "This file is just here to confirm you've been greeted :>"
    property real contentPadding: 8
    property bool showNextTime: false
    property var pages: [
        {
            id: "wifi",
            name: "Wi‑Fi",
            icon: "wifi",
            tile: "blue",
            component: "modules/settings/WifiConfig.qml"
        },
        {
            id: "bluetooth",
            name: "Bluetooth",
            icon: "bluetooth",
            tile: "blue",
            component: "modules/settings/BluetoothConfig.qml"
        },
        {
            id: "vpn",
            name: "VPN",
            icon: "vpn_key",
            tile: "blue",
            component: "modules/settings/VpnConfig.qml"
        },
        {
            id: "github",
            name: "GitHub",
            icon: "switch_account",
            tile: "graphite",
            component: "modules/settings/GitHubConfig.qml"
        },
        {
            id: "sound",
            name: "Звук",
            icon: "volume_up",
            tile: "pink",
            component: "modules/settings/SoundConfig.qml"
        },
        {
            id: "design",
            name: "Дизайн",
            icon: "palette",
            tile: "purple",
            component: "modules/settings/AppleDesignConfig.qml"
        },
        {
            id: "menubar",
            name: "Смуга меню",
            icon: "toolbar",
            tile: "blue", // Icon color in the Apple sidebar, see AppleDesign.accents
            component: "modules/settings/BarConfig.qml"
        },
        {
            id: "general",
            name: Translation.tr("General"),
            icon: "browse",
            tile: "graphite",
            component: "modules/settings/GeneralConfig.qml"
        },
        {
            id: "background",
            name: Translation.tr("Background"),
            icon: "texture",
            tile: "green",
            component: "modules/settings/BackgroundConfig.qml"
        },
        {
            id: "interface",
            name: Translation.tr("Interface"),
            icon: "bottom_app_bar",
            tile: "orange",
            component: "modules/settings/InterfaceConfig.qml"
        },
        {
            id: "services",
            name: Translation.tr("Services"),
            icon: "settings",
            tile: "blue",
            component: "modules/settings/ServicesConfig.qml"
        },
        {
            id: "camera",
            name: "Камера",
            icon: "photo_camera",
            tile: "graphite",
            component: "modules/settings/CameraConfig.qml"
        },
        {
            id: "advanced",
            name: Translation.tr("Advanced"),
            icon: "construction",
            tile: "red",
            component: "modules/settings/AdvancedConfig.qml"
        },
        {
            id: "about",
            name: Translation.tr("About"),
            icon: "info",
            tile: "graphite",
            component: "modules/settings/About.qml"
        }
    ]
    property int currentPage: Math.max(0, pageIndex(Quickshell.env("QS_SETTINGS_PAGE") || "design"))
    function pageIndex(id: string): int {
        return root.pages.findIndex(page => page.id === id);
    }
    IpcHandler { // See scripts/settings.sh
        target: "settings"
        function open(page: string): void {
            const index = root.pageIndex(page);
            if (index >= 0) root.currentPage = index;
            Hyprland.dispatch(`hl.dsp.focus({ window = "title:^illogical-impulse Settings$" })`);
        }
    }

    visible: true
    onClosing: Qt.quit()
    title: "illogical-impulse Settings"

    Component.onCompleted: {
        MaterialThemeLoader.reapplyTheme()
        Config.readWriteDelay = 0 // Settings app always only sets one var at a time so delay isn't needed
    }

    minimumWidth: 750
    minimumHeight: 500
    width: 1100
    height: 780
    // The sidebar is glass: Hyprland blurs what is behind it, the page itself is opaque
    readonly property bool glass: Appearance.apple && Appearance.appleOptions.glass !== "solid"
    color: glass ? "transparent" : Appearance.m3colors.m3background

    Item {
        id: layoutRoot
        anchors.fill: parent

        Keys.onPressed: (event) => {
            const backtab = event.key === Qt.Key_Backtab; // Arrives as Ctrl+Shift
            if (event.modifiers === Qt.ControlModifier || (backtab && event.modifiers === (Qt.ControlModifier | Qt.ShiftModifier))) {
                if (event.key === Qt.Key_PageDown) {
                    root.currentPage = Math.min(root.currentPage + 1, root.pages.length - 1)
                    event.accepted = true;
                } 
                else if (event.key === Qt.Key_PageUp) {
                    root.currentPage = Math.max(root.currentPage - 1, 0)
                    event.accepted = true;
                }
                else if (event.key === Qt.Key_Tab) {
                    root.currentPage = (root.currentPage + 1) % root.pages.length;
                    event.accepted = true;
                }
                else if (event.key === Qt.Key_Backtab) {
                    root.currentPage = (root.currentPage - 1 + root.pages.length) % root.pages.length;
                    event.accepted = true;
                }
            }
        }

        Loader {
            id: materialLayout
            anchors.fill: parent
            anchors.margins: root.contentPadding
            active: Config.ready && !Appearance.apple
            focus: active
            sourceComponent: ColumnLayout {
                readonly property Item pageSlot: contentContainer

                Item { // Titlebar
                    visible: Config.options?.windows.showTitlebar
                    Layout.fillWidth: true
                    Layout.fillHeight: false
                    implicitHeight: Math.max(titleText.implicitHeight, windowControlsRow.implicitHeight)
                    StyledText {
                        id: titleText
                        anchors {
                            left: Config.options.windows.centerTitle ? undefined : parent.left
                            horizontalCenter: Config.options.windows.centerTitle ? parent.horizontalCenter : undefined
                            verticalCenter: parent.verticalCenter
                            leftMargin: 12
                        }
                        color: Appearance.colors.colOnLayer0
                        text: Translation.tr("Settings")
                        font {
                            family: Appearance.font.family.title
                            pixelSize: Appearance.font.pixelSize.title
                            variableAxes: Appearance.font.variableAxes.title
                        }
                    }
                    RowLayout { // Window controls row
                        id: windowControlsRow
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.right: parent.right
                        RippleButton {
                            buttonRadius: Appearance.rounding.full
                            implicitWidth: 35
                            implicitHeight: 35
                            onClicked: root.close()
                            contentItem: MaterialSymbol {
                                anchors.centerIn: parent
                                horizontalAlignment: Text.AlignHCenter
                                text: "close"
                                iconSize: 20
                            }
                        }
                    }
                }

                RowLayout { // Window content with navigation rail and content pane
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: contentPadding
                    Item {
                        id: navRailWrapper
                        Layout.fillHeight: true
                        Layout.margins: 5
                        implicitWidth: navRail.expanded ? 150 : fab.baseSize
                        Behavior on implicitWidth {
                            animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
                        }
                        NavigationRail { // Window content with navigation rail and content pane
                            id: navRail
                            anchors {
                                left: parent.left
                                top: parent.top
                                bottom: parent.bottom
                            }
                            spacing: 10
                            expanded: root.width > 900
                    
                            NavigationRailExpandButton {
                                focus: root.visible
                            }

                            FloatingActionButton {
                                id: fab
                                property bool justCopied: false
                                iconText: justCopied ? "check" : "edit"
                                buttonText: justCopied ? Translation.tr("Path copied") : Translation.tr("Config file")
                                expanded: navRail.expanded
                                downAction: () => {
                                    CF.Launch.open(`${Directories.config}/illogical-impulse/config.json`);
                                }
                                altAction: () => {
                                    Quickshell.clipboardText = CF.FileUtils.trimFileProtocol(`${Directories.config}/illogical-impulse/config.json`);
                                    fab.justCopied = true;
                                    revertTextTimer.restart()
                                }

                                Timer {
                                    id: revertTextTimer
                                    interval: 1500
                                    onTriggered: {
                                        fab.justCopied = false;
                                    }
                                }

                                StyledToolTip {
                                    text: Translation.tr("Open the shell config file\nAlternatively right-click to copy path")
                                }
                            }

                            NavigationRailTabArray {
                                currentIndex: root.currentPage
                                expanded: navRail.expanded
                                Repeater {
                                    model: root.pages
                                    NavigationRailButton {
                                        required property var index
                                        required property var modelData
                                        toggled: root.currentPage === index
                                        onPressed: root.currentPage = index;
                                        expanded: navRail.expanded
                                        buttonIcon: modelData.icon
                                        buttonIconRotation: modelData.iconRotation || 0
                                        buttonText: modelData.name
                                        showToggledHighlight: false
                                    }
                                }
                            }

                            Item {
                                Layout.fillHeight: true
                            }
                        }
                    }
                    Rectangle { // Content container
                        id: contentContainer
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        color: Appearance.m3colors.m3surfaceContainerLow
                        radius: Appearance.rounding.windowRounding - root.contentPadding

                    }
                }
            }
        }

        Loader {
            id: appleLayout
            anchors.fill: parent
            active: Config.ready && Appearance.apple
            focus: active
            sourceComponent: Item {
                readonly property Item pageSlot: pageArea

                Rectangle {
                    visible: root.glass
                    anchors {
                        left: parent.left
                        top: parent.top
                        bottom: parent.bottom
                    }
                    width: sidebar.width + 16
                    color: Appearance.colors.colLayer0
                }
                Rectangle {
                    visible: root.glass
                    anchors.fill: parent
                    anchors.leftMargin: sidebar.width + 16
                    color: Appearance.m3colors.m3background
                }
                SettingsSidebar {
                    id: sidebar
                    anchors {
                        left: parent.left
                        top: parent.top
                        bottom: parent.bottom
                        margins: 8
                    }
                    focus: true
                    pages: root.pages
                    currentPage: root.currentPage
                    windowActive: root.active
                    onPageSelected: index => root.currentPage = index
                    onCloseRequested: root.close()
                }
                StyledText {
                    id: pageTitle
                    anchors.top: parent.top
                    anchors.topMargin: 18
                    x: pageArea.x + Math.max(20, (pageArea.width - 600) / 2) + 10 // In line with the section titles of ContentPage
                    text: root.pages[root.currentPage].name
                    font {
                        family: Appearance.font.family.title
                        pixelSize: Appearance.font.pixelSize.title
                        variableAxes: Appearance.font.variableAxes.title
                    }
                }
                Item {
                    id: pageArea
                    anchors {
                        left: sidebar.right
                        right: parent.right
                        top: pageTitle.bottom
                        topMargin: 8
                        bottom: parent.bottom
                    }
                }
            }
        }

        // One page for both layouts: switching the design moves it instead of reloading it
        Loader {
            id: pageLoader
            readonly property Item slot: (Appearance.apple ? appleLayout.item : materialLayout.item)?.pageSlot ?? null
            parent: slot ?? layoutRoot
            visible: slot !== null
            anchors.fill: parent
            opacity: 1.0

            active: Config.ready
            Component.onCompleted: {
                source = root.pages[root.currentPage].component
            }

            Connections {
                target: root
                function onCurrentPageChanged() {
                    switchAnim.complete();
                    switchAnim.start();
                }
            }

            SequentialAnimation {
                id: switchAnim

                NumberAnimation {
                    target: pageLoader
                    properties: "opacity"
                    from: 1
                    to: 0
                    duration: 100
                    easing.type: Appearance.animation.elementMoveExit.type
                    easing.bezierCurve: Appearance.animationCurves.emphasizedFirstHalf
                }
                ParallelAnimation {
                    PropertyAction {
                        target: pageLoader
                        property: "source"
                        value: root.pages[root.currentPage].component
                    }
                    PropertyAction {
                        target: pageLoader
                        property: "anchors.topMargin"
                        value: Appearance.reduceMotion ? 0 : 20
                    }
                }
                ParallelAnimation {
                    NumberAnimation {
                        target: pageLoader
                        properties: "opacity"
                        from: 0
                        to: 1
                        duration: 200
                        easing.type: Appearance.animation.elementMoveEnter.type
                        easing.bezierCurve: Appearance.animationCurves.emphasizedLastHalf
                    }
                    NumberAnimation {
                        target: pageLoader
                        properties: "anchors.topMargin"
                        to: 0
                        duration: 200
                        easing.type: Appearance.animation.elementMoveEnter.type
                        easing.bezierCurve: Appearance.animationCurves.emphasizedLastHalf
                    }
                }
            }
        }
    }
}
