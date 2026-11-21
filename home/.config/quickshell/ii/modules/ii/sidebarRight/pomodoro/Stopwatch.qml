import qs.kit
import qs.modules.common.widgets
import qs.services
import QtQuick
import Quickshell

Item {
    id: root
    readonly property bool hasLaps: TimerService.stopwatchLaps.length > 0
    function two(n: real): string { return Math.floor(n).toString().padStart(2, "0"); }
    function format(time: real): string { return `${two(time / 6000)}:${two(time / 100 % 60)}`; } // Hundredths of a second

    Row {
        id: elapsed
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.hasLaps ? 0 : (controls.y - height) / 2
        Behavior on y { SSpring { response: 0.35 } }
        Accessible.role: Accessible.StaticText
        Accessible.name: whole.text
        SText { id: whole; text: root.format(TimerService.stopwatchTime); font { pixelSize: 38 * Theme.textScale; features: ({ tnum: 1 }) } }
        SText { anchors.baseline: whole.baseline; text: `,${root.two(TimerService.stopwatchTime % 100)}`; style: "largeTitle"; level: "secondary"; font.features: ({ tnum: 1 }) }
    }
    StyledListView { // Laps, the last one on top
        id: laps
        anchors { top: parent.top; topMargin: elapsed.height + 6; bottom: controls.top; bottomMargin: 10; left: parent.left; right: parent.right; leftMargin: 16; rightMargin: 16 }
        visible: root.hasLaps
        spacing: 0
        clip: true
        popin: false
        model: ScriptModel {
            values: TimerService.stopwatchLaps.map((v, i, arr) => arr[arr.length - 1 - i])
        }
        delegate: Item {
            id: lap
            required property int index
            required property var modelData
            readonly property int number: TimerService.stopwatchLaps.length - index
            readonly property real own: modelData - (number > 1 ? TimerService.stopwatchLaps[number - 2] : 0)
            width: laps.width
            implicitHeight: 28
            Rectangle { visible: lap.index > 0; width: parent.width; height: 1; color: Theme.separator }
            SText { x: 4; anchors.verticalCenter: parent.verticalCenter; text: `${lap.number}.`; level: "secondary" }
            SText { x: 40; anchors.verticalCenter: parent.verticalCenter; text: `${root.format(lap.modelData)},${root.two(lap.modelData % 100)}`; font.features: ({ tnum: 1 }) }
            SText {
                anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
                text: `+${lap.own >= 6000 ? root.format(lap.own) : root.two(lap.own / 100)},${root.two(lap.own % 100)}`
                style: "subheadline"
                level: "secondary"
                font.features: ({ tnum: 1 })
            }
        }
    }
    Row {
        id: controls
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 4 }
        spacing: 10
        SButton {
            width: Math.max(96, implicitWidth)
            controlSize: "large"
            borderShape: "capsule"
            buttonStyle: TimerService.stopwatchRunning ? "bordered" : "borderedProminent"
            text: TimerService.stopwatchRunning ? Translation.tr("Pause") : TimerService.stopwatchTime === 0 ? Translation.tr("Start") : Translation.tr("Resume")
            onTriggered: TimerService.toggleStopwatch()
        }
        SButton {
            width: Math.max(96, implicitWidth)
            controlSize: "large"
            borderShape: "capsule"
            text: TimerService.stopwatchRunning ? Translation.tr("Lap") : Translation.tr("Reset")
            intent: TimerService.stopwatchRunning ? "" : "destructive"
            enabled: TimerService.stopwatchTime > 0 || root.hasLaps
            onTriggered: TimerService.stopwatchRunning ? TimerService.stopwatchRecordLap() : TimerService.stopwatchReset()
        }
    }
}
