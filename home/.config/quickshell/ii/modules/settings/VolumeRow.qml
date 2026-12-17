import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Pipewire
import qs.services
import qs.modules.common
import qs.modules.common.widgets

/**
 * Mute button, name, volume slider of a PipeWire node: a device or an app
 */
RowLayout {
    id: root
    required property PwNode node
    property string icon: "volume_up"
    property string mutedIcon: "volume_off"
    property string label
    readonly property bool muted: node?.audio?.muted ?? false
    property real volume: Audio.level(node)
    Behavior on volume {
        enabled: !slider.pressed
        NumberAnimation { duration: Appearance.reduceMotion ? 0 : Appearance.duration(220); easing.type: Easing.OutCubic }
    }
    readonly property real sliderWidth: width < 500 ? 170 : 260
    Layout.fillWidth: true
    Layout.leftMargin: 8
    Layout.rightMargin: 8
    spacing: 10
    enabled: !!node?.audio
    opacity: enabled ? 1 : 0.4
    PwObjectTracker {
        objects: [root.node]
    }
    RippleButton {
        implicitWidth: 28
        implicitHeight: 28
        padding: 0
        buttonRadius: 14
        Accessible.name: root.muted ? Translation.tr("Unmute") : Translation.tr("Mute")
        onClicked: root.node.audio.muted = !root.node.audio.muted
        contentItem: MaterialSymbol {
            horizontalAlignment: Text.AlignHCenter
            text: root.muted ? root.mutedIcon : root.icon
            iconSize: 19
            color: root.muted ? Appearance.colors.colSubtext : Appearance.colors.colOnLayer1
        }
        StyledToolTip {
            text: root.muted ? Translation.tr("Unmute") : Translation.tr("Mute")
        }
    }
    StyledText {
        Layout.fillWidth: true
        elide: Text.ElideRight
        wrapMode: Text.WordWrap
        maximumLineCount: 2
        textFormat: Text.PlainText
        text: root.label
        color: Appearance.colors.colOnLayer1
    }
    StyledSlider {
        id: slider
        Layout.fillWidth: false
        Layout.preferredWidth: root.sliderWidth
        configuration: StyledSlider.Configuration.XS
        stopIndicatorValues: []
        opacity: root.muted ? 0.5 : 1
        Accessible.name: root.label
        value: root.volume
        onMoved: {
            Audio.setLevel(root.node, value);
            value = Qt.binding(() => root.volume);
        }
    }
    StyledText {
        Layout.preferredWidth: 44
        horizontalAlignment: Text.AlignRight
        text: `${Math.round(root.volume * 100)}%`
        color: Appearance.colors.colSubtext
    }
}
