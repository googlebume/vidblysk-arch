//@ pragma UseQApplication
//@ pragma Env QS_NO_RELOAD_POPUP=1
//@ pragma Env QT_QUICK_CONTROLS_STYLE=Basic
//@ pragma Env QT_QUICK_FLICKABLE_WHEEL_DECELERATION=10000

// Adjust this to make the app smaller or larger
//@ pragma Env QT_SCALE_FACTOR=1

import QtQuick
import QtQuick.Controls
import QtQuick.Window
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.settings
import qs.kit

ApplicationWindow {
    id: root
    readonly property var pages: SettingsNav.pages
    property int currentPage: Math.max(0, SettingsNav.indexOf(Quickshell.env("QS_SETTINGS_PAGE") || "design"))
    property var pendingReveal: null // Row to show once its page has loaded
    Connections {
        target: SettingsNav
        function onOpened(page, target, section) {
            const index = SettingsNav.indexOf(page);
            if (index < 0) return;
            root.pendingReveal = target ? { target: target, section: section } : null;
            if (index !== root.currentPage) root.currentPage = index;
            else if (!pageLoader.leaving) revealTimer.restart();
        }
    }
    Timer { // The rows get their places a moment after the page has loaded
        id: revealTimer
        interval: 60
        onTriggered: {
            if (root.pendingReveal) pageLoader.item?.reveal(root.pendingReveal.target, root.pendingReveal.section);
            root.pendingReveal = null;
        }
    }
    IpcHandler { // See scripts/settings.sh
        target: "settings"
        function scroll(y: real): void { // For screenshots of long pages
            if (pageLoader.item) pageLoader.item.contentY = y;
        }
        function open(page: string): void {
            SettingsNav.open(page, "", "");
            Hyprland.dispatch(`hl.dsp.focus({ window = "title:^Vidblysk Settings$" })`);
        }
    }

    visible: true
    onClosing: Qt.quit()
    title: "Vidblysk Settings"

    Component.onCompleted: MaterialThemeLoader.reapplyTheme()

    minimumWidth: 750
    minimumHeight: 500
    width: 1100
    height: 780
    // The sidebar is glass: Hyprland blurs what is behind it, the page itself is opaque
    readonly property bool glass: Appearance.appleOptions.glass !== "solid"
    color: glass ? "transparent" : Appearance.m3colors.m3background

    Item {
        id: layout
        anchors.fill: parent
        visible: Config.ready
        focus: true

        Keys.onPressed: event => {
            if (event.matches(StandardKey.Find)) {
                sidebar.focusSearch();
                event.accepted = true;
                return;
            }
            const count = root.pages.length;
            const backtab = event.key === Qt.Key_Backtab; // Arrives as Ctrl+Shift
            if (event.modifiers !== Qt.ControlModifier && !(backtab && event.modifiers === (Qt.ControlModifier | Qt.ShiftModifier))) return;
            const next = ({
                [Qt.Key_PageDown]: Math.min(root.currentPage + 1, count - 1),
                [Qt.Key_PageUp]: Math.max(root.currentPage - 1, 0),
                [Qt.Key_Tab]: (root.currentPage + 1) % count,
                [Qt.Key_Backtab]: (root.currentPage - 1 + count) % count
            })[event.key];
            if (next === undefined) return;
            root.currentPage = next;
            event.accepted = true;
        }

        Rectangle {
            visible: root.glass
            width: pageArea.x
            height: parent.height
            color: Appearance.glass.settings.color
        }
        Rectangle {
            visible: root.glass
            x: pageArea.x
            width: parent.width - x
            height: parent.height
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
        SText {
            id: pageTitle
            y: 18
            x: pageArea.x + Math.max(20, (pageArea.width - 600) / 2) + 10 // In line with the section titles of ContentPage
            text: root.pages[root.currentPage].name
            style: "title"
            font.weight: Font.DemiBold // From 700 up Inter gets smeared by the renderer
            Accessible.role: Accessible.Heading
        }
        Item {
            id: pageArea
            anchors {
                fill: parent
                leftMargin: sidebar.width + 16
                topMargin: pageTitle.y + pageTitle.height + 8
            }
            Loader { // Only the page that is open exists
                id: pageLoader
                readonly property string wanted: SettingsNav.component(root.pages[root.currentPage])
                readonly property bool leaving: wanted !== shownPage
                property string shownPage
                width: parent.width
                height: parent.height
                active: Config.ready
                source: shownPage
                Component.onCompleted: shownPage = wanted
                onWantedChanged: if (shownPage) {
                    arrive.stop();
                    leave.restart();
                }
                onLoaded: {
                    revealTimer.restart();
                    sweep.restart();
                }
                Timer { // The page before leaves up to 20 MB of garbage, and the engine is in no hurry. Waits until nothing moves
                    id: sweep
                    interval: 900
                    onTriggered: gc()
                }

                NumberAnimation {
                    id: leave
                    target: pageLoader
                    property: "opacity"
                    to: 0
                    duration: Theme.duration(100)
                    onFinished: {
                        pageLoader.shownPage = pageLoader.wanted;
                        pageLoader.y = Theme.reduceMotion ? 0 : 20;
                        arrive.start();
                    }
                }
                ParallelAnimation {
                    id: arrive
                    NumberAnimation {
                        target: pageLoader
                        property: "opacity"
                        to: 1
                        duration: Theme.duration(200)
                    }
                    SSpring {
                        target: pageLoader
                        property: "y"
                        to: 0
                    }
                }
            }
        }
    }
}
