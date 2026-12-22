pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Pipewire
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets

ContentPage {
    id: page
    forceWidth: true

    component VolumeRow: RowLayout {
        id: volume
        required property PwNode node
        property string icon: "volume_up"
        property string mutedIcon: "volume_off"
        property string label: ""
        readonly property bool muted: node?.audio?.muted ?? false
        Layout.fillWidth: true
        Layout.leftMargin: 8
        Layout.rightMargin: 8
        spacing: 10
        enabled: node?.audio !== undefined && node?.audio !== null
        PwObjectTracker {
            objects: [volume.node]
        }
        RippleButton {
            implicitWidth: 28
            implicitHeight: 28
            padding: 0
            buttonRadius: 14
            Accessible.name: volume.muted ? "Увімкнути звук" : "Вимкнути звук"
            onClicked: volume.node.audio.muted = !volume.node.audio.muted
            contentItem: MaterialSymbol {
                horizontalAlignment: Text.AlignHCenter
                text: volume.muted ? volume.mutedIcon : volume.icon
                iconSize: 19
                color: volume.muted ? Appearance.colors.colSubtext : Appearance.colors.colOnLayer1
            }
        }
        StyledText {
            visible: volume.label.length > 0
            Layout.preferredWidth: 150
            elide: Text.ElideRight
            text: volume.label
            color: Appearance.colors.colOnLayer1
        }
        StyledSlider {
            id: slider
            configuration: StyledSlider.Configuration.XS
            opacity: volume.muted ? 0.5 : 1
            Accessible.name: volume.label || "Гучність"
            value: volume.node?.audio?.volume ?? 0
            onMoved: {
                volume.node.audio.volume = value;
                value = Qt.binding(() => volume.node?.audio?.volume ?? 0);
            }
        }
        StyledText {
            Layout.preferredWidth: 40
            horizontalAlignment: Text.AlignRight
            text: `${Math.round((volume.node?.audio?.volume ?? 0) * 100)}%`
            color: Appearance.colors.colSubtext
        }
    }
    component DevicePicker: StyledComboBox {
        id: picker
        required property list<var> devices
        required property PwNode current
        signal picked(var node)
        Layout.leftMargin: 8
        Layout.rightMargin: 8
        enabled: devices.length > 0
        model: devices.map(node => Audio.friendlyDeviceName(node))
        currentIndex: devices.findIndex(node => node.id === picker.current?.id)
        displayText: currentIndex >= 0 ? currentText : "Немає пристроїв"
        onActivated: index => {
            picker.picked(devices[index]);
            currentIndex = Qt.binding(() => devices.findIndex(node => node.id === picker.current?.id));
        }
    }

    ContentSection {
        title: "Вихід"
        icon: "volume_up"
        DevicePicker {
            devices: Audio.outputDevices
            current: Audio.sink
            onPicked: node => Audio.setDefaultSink(node)
        }
        VolumeRow {
            node: Audio.sink
        }
    }
    ContentSection {
        title: "Вхід"
        icon: "mic"
        DevicePicker {
            devices: Audio.inputDevices
            current: Audio.source
            onPicked: node => Audio.setDefaultSource(node)
        }
        VolumeRow {
            node: Audio.source
            icon: "mic"
            mutedIcon: "mic_off"
        }
    }
    ContentSection {
        title: "Програми"
        icon: "apps"
        Repeater {
            model: ScriptModel { values: Audio.outputAppNodes }
            VolumeRow {
                required property var modelData
                node: modelData
                label: Audio.appNodeDisplayName(modelData)
            }
        }
        StyledText {
            visible: Audio.outputAppNodes.length === 0
            Layout.leftMargin: 8
            text: "Зараз жодна програма не відтворює звук"
            color: Appearance.colors.colSubtext
        }
    }
    DialogButton {
        Layout.alignment: Qt.AlignRight
        buttonText: "Додаткові параметри…"
        onClicked: Launch.command(["pavucontrol"], "")
    }
}
