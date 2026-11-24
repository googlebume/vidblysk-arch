import QtQuick
import QtQuick.Layouts
import qs.kit
import qs.modules.common
import qs.modules.common.functions

/** A sheet inside of its panel: dims the rest, closes with Escape or a click beside it. */
Rectangle {
    id: root
    property bool show: false
    default property alias contentData: contentColumn.data
    property real backgroundHeight: dialogBackground.implicitHeight
    property real backgroundWidth: 350
    property point from: Qt.point(-1, -1) // Where the pointer opened it. Without one the drop grows in the middle
    property bool abrupt: false // Its panel closes too, then it only fades
    readonly property bool flows: flow.on && !abrupt
    signal dismiss
    Keys.onEscapePressed: event => {
        if (root.show || !root.flows) root.dismiss();
        else event.accepted = false;
    }

    color: show ? Appearance.colors.colScrim : ColorUtils.transparentize(Appearance.colors.colScrim)
    radius: Appearance.rounding.screenRounding - Appearance.sizes.hyprlandGapsOut + 1
    visible: show || (flows ? flow.held : dialogBackground.opacity > 0)
    clip: flows // Drop and shadow stay inside of the panel
    Behavior on color { SFade {} }

    MouseArea { // Clicking outside the dialog should dismiss
        anchors.fill: parent
        enabled: root.show || !root.flows
        acceptedButtons: Qt.AllButtons
        hoverEnabled: true
        onPressed: root.dismiss()
    }
    PanelFlow {
        id: flow
        visible: !root.abrupt
        target: dialogBackground
        kind: "dialog"
        shown: root.show || root.abrupt
        color: Appearance.m3colors.m3surfaceContainerHigh
        opaque: true
        spot: {
            const w = button.width, h = button.height, near = (v, size, own) => Math.max(0, Math.min(size - own, v - own / 2));
            return root.from.x < 0 ? Qt.rect((width - w) / 2, (height - h) / 2, w, h) : Qt.rect(near(root.from.x, width, w), near(root.from.y, height, h), w, h);
        }
    }
    Rectangle {
        id: dialogBackground
        readonly property real padding: Math.max(12, Appearance.rounding.large)
        anchors.centerIn: parent
        implicitWidth: root.backgroundWidth
        implicitHeight: contentColumn.implicitHeight + padding * 2
        height: Math.max(root.backgroundHeight, implicitHeight)
        radius: Appearance.rounding.large
        color: root.flows ? "transparent" : Appearance.m3colors.m3surfaceContainerHigh // Opaque: it lies on the panel's own content
        border.width: root.flows ? 0 : 1
        border.color: Appearance.colors.colLayer0Border
        opacity: root.flows ? flow.contentOpacity : root.show ? 1 : 0
        transform: flow.contentTransform
        scale: root.show || root.flows || Theme.reduceMotion ? 1 : 0.96
        Behavior on opacity { enabled: !root.flows; NumberAnimation { duration: Theme.duration(160); easing.type: Easing.OutCubic } }
        Behavior on scale { enabled: !root.flows; SSpring { response: 0.32; dampingFraction: 0.8; epsilon: 0.001 } }
        Accessible.role: Accessible.Dialog

        MouseArea { // So clicking inside the dialog won't dismiss
            anchors.fill: parent
            enabled: root.show || !root.flows
            acceptedButtons: Qt.AllButtons
            hoverEnabled: true
        }
        ColumnLayout {
            id: contentColumn
            anchors.fill: parent
            anchors.margins: dialogBackground.padding
            spacing: 16
        }
    }
}
