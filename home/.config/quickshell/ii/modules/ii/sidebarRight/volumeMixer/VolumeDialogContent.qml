import qs.kit
import qs.services
import qs.modules.common.widgets
import qs.modules.ii.sidebarRight
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Pipewire

ColumnLayout {
    id: root
    required property bool isSink
    readonly property list<var> appPwNodes: isSink ? Audio.outputAppNodes : Audio.inputAppNodes
    readonly property list<var> devices: isSink ? Audio.outputDevices : Audio.inputDevices
    readonly property bool hasApps: appPwNodes.length > 0
    spacing: 12

    DialogListFrame {
        StyledListView {
            anchors.fill: parent
            topMargin: 8
            bottomMargin: 8
            leftMargin: 12
            rightMargin: 12
            clip: true
            spacing: 8
            animateAppearance: false
            model: ScriptModel {
                values: root.appPwNodes
            }
            delegate: VolumeMixerEntry {
                required property var modelData
                width: ListView.view.width - 24
                node: modelData
            }
        }
        SContentUnavailable {
            anchors.fill: parent
            visible: !root.hasApps
            icon: "widgets"
            title: Translation.tr("No app is playing sound")
        }
    }

    SPopUpButton {
        opaque: true // The menu lies over the panel itself
        Layout.fillWidth: true
        controlSize: "large"
        title: root.isSink ? Translation.tr("Output") : Translation.tr("Input")
        placeholder: Translation.tr("No devices")
        enabled: root.devices.length > 0
        options: root.devices.map(node => ({ text: Audio.friendlyDeviceName(node), value: node.id }))
        selection: (root.isSink ? Pipewire.defaultAudioSink : Pipewire.defaultAudioSource)?.id
        onActivated: id => {
            const node = root.devices.find(device => device.id === id);
            if (root.isSink) Audio.setDefaultSink(node);
            else Audio.setDefaultSource(node);
        }
        // The choice writes `selection` itself when the service answers later
        readonly property var actual: (root.isSink ? Pipewire.defaultAudioSink : Pipewire.defaultAudioSource)?.id
        onActualChanged: selection = actual
    }
}
