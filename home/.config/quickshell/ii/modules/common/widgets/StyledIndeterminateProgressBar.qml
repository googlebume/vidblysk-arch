import qs.modules.common
import QtQuick
import QtQuick.Controls.Material
import QtQuick.Controls

ProgressBar {
    id: root
    indeterminate: true
    Material.accent: Appearance.colors.colPrimary

    // Hiding the Material parts also stops their animation
    Binding {
        target: root.contentItem
        property: "visible"
        value: false
        when: Appearance.apple
    }
    Binding {
        target: root.background
        property: "visible"
        value: false
        when: Appearance.apple && root.background !== null
    }

    Loader {
        active: Appearance.apple
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        sourceComponent: Rectangle {
            implicitHeight: 6
            radius: height / 2
            color: Appearance.colors.colFill

            Rectangle {
                id: shuttle
                width: parent.width / 4
                height: parent.height
                radius: height / 2
                color: Appearance.colors.colPrimary
                GlassRim {
                    strength: 0.7
                }

                SequentialAnimation on x {
                    running: root.visible && !Appearance.reduceMotion
                    loops: Animation.Infinite
                    NumberAnimation {
                        from: 0
                        to: root.width - shuttle.width
                        duration: 900
                        easing.type: Easing.InOutSine
                    }
                    NumberAnimation {
                        from: root.width - shuttle.width
                        to: 0
                        duration: 900
                        easing.type: Easing.InOutSine
                    }
                }
                SequentialAnimation on opacity {
                    running: root.visible && Appearance.reduceMotion
                    loops: Animation.Infinite
                    onStopped: shuttle.opacity = 1
                    NumberAnimation { from: 1; to: 0.3; duration: 900 }
                    NumberAnimation { from: 0.3; to: 1; duration: 900 }
                }
            }
        }
    }
}
