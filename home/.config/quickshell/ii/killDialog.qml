//@ pragma UseQApplication
//@ pragma Env QS_NO_RELOAD_POPUP=1
//@ pragma Env QT_QUICK_CONTROLS_STYLE=Basic
//@ pragma Env QT_QUICK_FLICKABLE_WHEEL_DECELERATION=10000

// Adjust this to make the app smaller or larger
//@ pragma Env QT_SCALE_FACTOR=1

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.kit

ApplicationWindow {
    id: root
    property int conflictCount: 0
    onConflictCountChanged: {
        if (conflictCount === 0) {
            root.close();
        }
    }

    visible: true
    onClosing: {
        Qt.quit()
    }
    title: Translation.tr("Programs that conflict with the shell")

    Component.onCompleted: {
        Config.readWriteDelay = 0;
        Config.blockWrites = true;
        MaterialThemeLoader.reapplyTheme();
    }

    minimumWidth: 400
    minimumHeight: 300
    maximumWidth: 400
    maximumHeight: 300
    width: 400
    height: 300
    color: Theme.windowBg

    component ConflictingProgramGroup: Rectangle {
        id: conflictGroup
        required property list<string> programs
        required property string description
        visible: false
        onVisibleChanged: root.conflictCount += visible ? 1 : -1
        signal alwaysSelected()
        function kill(): void {
            Quickshell.execDetached(["killall", ...programs]);
            visible = false;
        }

        Layout.fillWidth: true
        implicitHeight: groupColumn.implicitHeight + 24
        radius: Theme.radius.card
        color: Theme.groupedBg
        border.width: 1
        border.color: Theme.separator

        Process {
            running: true
            command: ["pidof", ...conflictGroup.programs]
            onExited: exitCode => {
                if (exitCode === 0) conflictGroup.visible = true;
            }
        }
        ColumnLayout {
            id: groupColumn
            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                margins: 12
            }
            spacing: 3
            SText {
                text: conflictGroup.programs.join(", ")
                style: "headline"
                font.weight: Font.DemiBold // From 700 up Inter gets smeared by the renderer
            }
            SText {
                Layout.fillWidth: true
                text: conflictGroup.description
                style: "callout"
                level: "secondary"
                wrapMode: Text.Wrap
            }
            RowLayout { // The default button is the last one
                Layout.topMargin: 6
                Layout.alignment: Qt.AlignRight
                spacing: 8
                SButton {
                    text: Translation.tr("Always")
                    intent: "destructive"
                    onTriggered: {
                        conflictGroup.alwaysSelected();
                        conflictGroup.kill();
                    }
                }
                SButton {
                    text: Translation.tr("No")
                    onTriggered: conflictGroup.visible = false
                }
                SButton {
                    text: Translation.tr("Yes")
                    buttonStyle: "borderedProminent"
                    onTriggered: conflictGroup.kill()
                }
            }
        }
    }

    ColumnLayout {
        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
            margins: 12
            topMargin: 8
        }
        spacing: 10

        Item { // Titlebar
            visible: Config.options.windows.showTitlebar
            Layout.fillWidth: true
            implicitHeight: controls.height
            WindowControls {
                id: controls
                windowActive: root.active
                resizable: false
                onCloseRequested: root.close()
            }
            SText {
                readonly property real start: controls.x + controls.width + 8 // A long title does not go under the buttons
                x: Config.options.windows.centerTitle ? Math.max(start, (parent.width - implicitWidth) / 2) : start
                width: Math.min(implicitWidth, parent.width - x)
                anchors.verticalCenter: parent.verticalCenter
                elide: Text.ElideRight
                text: Translation.tr("Close these programs?")
                style: "title3"
                emphasized: true
            }
        }
        ConflictingProgramGroup {
            programs: ["kded6"]
            description: Translation.tr("This program prevents the shell from showing app icons in the menu bar")
            onAlwaysSelected: Config.options.conflictKiller.autoKillTrays = true
        }
        ConflictingProgramGroup {
            programs: ["mako", "dunst"]
            description: Translation.tr("This program prevents the shell from showing notifications")
            onAlwaysSelected: Config.options.conflictKiller.autoKillNotificationDaemons = true
        }
    }
}
