import QtQuick

/** .pickerStyle(.menu). The pop-up button is a part of the menus of the kit; without it only the chosen value is shown */
Item {
    id: root
    required property SPicker picker
    readonly property bool ready: loader.status === Loader.Ready
    implicitWidth: ready ? loader.implicitWidth : plain.implicitWidth
    implicitHeight: ready ? loader.implicitHeight : picker.m.height
    Loader {
        id: loader
        anchors.fill: parent
        Component.onCompleted: setSource("SPopUpButton.qml", { title: root.picker.text, controlSize: root.picker.controlSize })
        Binding { target: loader.item; when: root.ready; property: "options"; value: root.picker.items.map(o => ({ text: o.text, icon: o.icon, enabled: o.enabled, value: o.tag })) }
        Binding { target: loader.item; when: root.ready; property: "selection"; value: root.picker.selection }
        Binding { target: loader.item; when: root.ready; property: "opaque"; value: root.picker.opaque }
        Connections {
            target: root.ready ? loader.item : null
            ignoreUnknownSignals: true
            function onActivated(value) { root.picker.pick(root.picker.items.findIndex(o => o.tag === value)); }
        }
    }
    SText { id: plain; visible: !root.ready; anchors.verticalCenter: parent.verticalCenter; text: root.picker.items[root.picker.currentIndex]?.text ?? ""; font.pixelSize: root.picker.m.font }
}
