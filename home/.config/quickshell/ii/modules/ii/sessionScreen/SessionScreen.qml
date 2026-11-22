import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.kit
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

Scope {
    id: root
    property var focusedScreen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name)
    property bool lingers: false // The window is needed until the drop is gone

    function vanish(): void { // At once, without the way back
        lingers = false;
        GlobalStates.sessionOpen = false;
    }

    Loader {
        id: sessionLoader
        active: GlobalStates.sessionOpen || root.lingers
        onActiveChanged: {
            if (sessionLoader.active)
                SessionWarnings.refresh();
        }

        Connections {
            target: GlobalStates
            function onScreenLockedChanged() {
                if (GlobalStates.screenLocked) {
                    root.vanish();
                }
            }
        }

        sourceComponent: PanelWindow { // Session menu
            id: sessionRoot
            visible: sessionLoader.active
            property string subtitle

            function hide() {
                GlobalStates.sessionOpen = false;
            }

            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "quickshell:session"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: flow.leaving ? WlrKeyboardFocus.None : WlrKeyboardFocus.Exclusive
            color: flow.on ? "transparent" : Appearance.glass.session.color
            mask: flow.leaving ? nowhere : null
            Region { id: nowhere }
            Component.onDestruction: root.lingers = false

            anchors {
                top: true
                left: true
                right: true
            }

            implicitWidth: root.focusedScreen?.width ?? 0
            implicitHeight: root.focusedScreen?.height ?? 0

            Item { // Its outline stays outside of the screen
                id: whole
                anchors { fill: parent; margins: -2 }
            }
            PanelFlow {
                id: flow
                target: whole
                kind: "screen"
                shown: GlobalStates.sessionOpen
                color: Appearance.glass.session.color
                radius: 0
                depth: 1
                edge: "middle"
                onHeldChanged: root.lingers = held
            }
            MouseArea {
                id: sessionMouseArea
                anchors.fill: parent
                onClicked: {
                    sessionRoot.hide();
                }
            }

            function run(action: string): void {
                Session[action]();
                root.vanish();
            }

            component Action: SessionActionButton {
                required property var modelData
                buttonIcon: modelData.icon
                buttonText: modelData.text
                intent: Theme.intentOfItem(modelData)
                onClicked: sessionRoot.run(modelData.action)
            }

            FocusScope {
                id: keys
                anchors.fill: parent
                focus: true
                opacity: flow.contentOpacity
                transform: flow.contentTransform
                Keys.onEscapePressed: sessionRoot.hide()
                Component.onCompleted: mainActions.itemAt(0)?.forceActiveFocus()

                // Arrows: along the row and from there down to the rare actions
                Keys.onPressed: event => {
                    const row = [], rare = [];
                    for (let i = 0; i < mainActions.count; i++) row.push(mainActions.itemAt(i));
                    if (moreActions.expanded) for (let i = 0; i < rareActions.count; i++) rare.push(rareActions.itemAt(i));
                    rare.push(moreButton);
                    const all = row.concat(rare), at = all.findIndex(b => b.activeFocus);
                    const to = event.key === Qt.Key_Left ? Math.max(0, at - 1) : event.key === Qt.Key_Right ? Math.min(all.length - 1, at + 1)
                        : event.key === Qt.Key_Down ? (at < row.length ? all.length - 1 : at) : event.key === Qt.Key_Up ? (at >= row.length ? row.length - 1 : at) : -1;
                    if (to < 0) return;
                    all[to].forceActiveFocus(Qt.TabFocusReason);
                    event.accepted = true;
                }

                ColumnLayout { // Content column
                    id: contentColumn
                    anchors.centerIn: parent
                    spacing: 15

                    SText {
                        Layout.alignment: Qt.AlignHCenter
                        style: "largeTitle"
                        emphasized: true
                        text: Translation.tr("Session")
                    }
                    SText {
                        Layout.alignment: Qt.AlignHCenter
                        horizontalAlignment: Text.AlignHCenter
                        level: "secondary"
                        text: Translation.tr("Use the arrow keys to move. Press Enter to select.\nPress Esc or click anywhere to cancel.")
                    }

                    RowLayout {
                        Layout.alignment: Qt.AlignHCenter
                        spacing: 40
                        Layout.topMargin: 20
                        Layout.bottomMargin: 47 // Labels are under the buttons

                        Repeater {
                            id: mainActions
                            model: [
                                { action: "lock", icon: "lock", text: Translation.tr("Lock") },
                                { action: "suspend", icon: "dark_mode", text: Translation.tr("Sleep") },
                                { action: "logout", intent: "destructive", icon: "logout", text: Translation.tr("Sign out") },
                                { action: "reboot", intent: "destructive", icon: "restart_alt", text: Translation.tr("Restart") },
                                { action: "poweroff", intent: "destructive", icon: "power_settings_new", text: Translation.tr("Shut down") }
                            ]
                            Action {}
                        }
                    }
                }

                ColumnLayout { // Why it is better to wait
                    anchors {
                        top: contentColumn.bottom
                        topMargin: 10
                        horizontalCenter: contentColumn.horizontalCenter
                    }
                    spacing: 10
                    Warning {
                        shown: SessionWarnings.downloadRunning
                        icon: "download"
                        text: Translation.tr("A download is possibly in progress. Examine the Downloads folder.")
                    }
                    Warning {
                        shown: SessionWarnings.packageManagerRunning
                        icon: "deployed_code_update"
                        text: Translation.tr("The package manager is in use")
                    }
                }

                RowLayout { // Rare and risky actions, away from the main row so they can't be hit by accident
                    id: moreActions
                    property bool expanded: false
                    anchors {
                        right: parent.right
                        bottom: parent.bottom
                        rightMargin: 40
                        bottomMargin: 80
                    }
                    spacing: 62 // Their names are wider than they

                    Repeater {
                        id: rareActions
                        model: [
                            { action: "launchTaskManager", icon: "browse_activity", text: Translation.tr("Task manager") },
                            { action: "hibernate", icon: "downloading", text: Translation.tr("Hibernate") },
                            { action: "rebootToFirmware", intent: "destructive", icon: "settings_applications", text: Translation.tr("Restart to firmware settings") }
                        ]
                        Action {
                            visible: moreActions.expanded
                            size: 60
                        }
                    }
                    SessionActionButton {
                        id: moreButton
                        size: 60
                        buttonIcon: moreActions.expanded ? "close" : "more_horiz"
                        buttonText: moreActions.expanded ? Translation.tr("Close") : Translation.tr("More actions")
                        onClicked: moreActions.expanded = !moreActions.expanded
                    }
                }
            }
        }
    }

    component Warning: Rectangle {
        id: warning
        property bool shown: false
        property string icon
        property string text
        Layout.alignment: Qt.AlignHCenter
        visible: shown
        radius: Theme.radius.card
        color: Qt.alpha(Theme.orange, 0.18)
        border.width: Theme.increaseContrast ? 1 : 0
        border.color: Theme.orange
        implicitWidth: row.implicitWidth + 28
        implicitHeight: row.implicitHeight + 20
        Accessible.role: Accessible.AlertMessage
        Accessible.name: text
        Row {
            id: row
            anchors.centerIn: parent
            spacing: 8
            SIcon { anchors.verticalCenter: parent.verticalCenter; name: warning.icon; filled: true; size: 16; color: Theme.orange }
            SText { anchors.verticalCenter: parent.verticalCenter; text: warning.text }
        }
    }

    IpcHandler {
        target: "session"

        function toggle(): void {
            GlobalStates.sessionOpen = !GlobalStates.sessionOpen;
        }

        function close(): void {
            GlobalStates.sessionOpen = false;
        }

        function open(): void {
            GlobalStates.sessionOpen = true;
        }
    }

    GlobalShortcut {
        name: "sessionToggle"
        description: "Toggles session screen on press"

        onPressed: {
            GlobalStates.sessionOpen = !GlobalStates.sessionOpen;
        }
    }

    GlobalShortcut {
        name: "sessionOpen"
        description: "Opens session screen on press"

        onPressed: {
            GlobalStates.sessionOpen = true;
        }
    }

    GlobalShortcut {
        name: "sessionClose"
        description: "Closes session screen on press"

        onPressed: {
            GlobalStates.sessionOpen = false;
        }
    }
}
