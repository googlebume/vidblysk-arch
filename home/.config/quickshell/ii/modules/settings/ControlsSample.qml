import QtQuick
import Quickshell.Widgets
import qs.services
import qs.modules.common
import qs.kit

/**
 * Real components over the wallpaper, so that a slider of ControlsConfig.qml shows what it does while it moves.
 * What is chosen here changes nothing but the sample.
 */
Item {
    id: root
    property bool compact: false // Only the first row, for a low window
    implicitHeight: rows.height + rows.y * 2

    ClippingRectangle { // Seen through the glass, so it must not hold the controls
        id: picture
        anchors.fill: parent
        radius: Theme.radius.card
        color: Theme.groupedBg
        WallpaperPreview { anchors.fill: parent }
        Rectangle { // As much as a panel covers, or a light wallpaper eats the white labels
            anchors.fill: parent
            color: Qt.alpha(Theme.windowBg, Theme.dark ? 0.45 : 0.3)
        }
    }
    Rectangle {
        anchors.fill: parent
        radius: picture.radius
        color: "transparent"
        border.width: 1
        border.color: Theme.separator
    }

    Column {
        id: rows
        x: 14
        y: 14
        width: root.width - 28
        spacing: 12

        Flow {
            width: parent.width
            spacing: 12
            SButton {
                text: Translation.tr("Button")
                buttonStyle: "glass"
                controlSize: "large"
                backdrop: picture
            }
            SButton {
                text: Translation.tr("Main button")
                buttonStyle: "glassProminent"
                controlSize: "large"
                backdrop: picture
            }
            SToggle {
                height: 34
                toggleStyle: "switch"
                design: "glass"
                text: Translation.tr("Switch")
                labelsHidden: true
                isOn: true
                backdrop: picture
            }
            SSlider {
                width: 150
                height: 34
                design: "glass"
                text: Translation.tr("Slider")
                labelsHidden: true
                value: 0.55
                backdrop: picture
            }
            Item {
                width: 120
                height: 34
                STextField { // Shows the corners: the ones around are capsules
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    title: Translation.tr("Field")
                    prompt: title
                }
            }
        }
        Flow {
            visible: !root.compact
            width: parent.width
            spacing: 12
            FontMetrics { id: metrics; font.family: Theme.fontFamily; font.pixelSize: Theme.metrics("regular").font; font.weight: 500 }
            SPicker {
                // Counted here: segments report their width in small steps, and until the last one their labels are cut
                width: (Math.ceil(options.reduce((widest, name) => Math.max(widest, metrics.advanceWidth(name)), 0 * metrics.height)) + 2 + Theme.metrics("regular").padding * 2) * options.length + 6
                pickerStyle: "segmented"
                design: "glass"
                options: [Translation.tr("Day"), Translation.tr("Week"), Translation.tr("Month")]
                selection: options[1]
                backdrop: picture
            }
            SPopUpButton {
                buttonStyle: "glass"
                controlSize: "large"
                title: Translation.tr("Menu")
                options: [Translation.tr("By name"), Translation.tr("By date"), Translation.tr("By size")]
                selection: options[0]
                backdrop: picture
            }
            SButton {
                id: opener
                text: Translation.tr("Dialog…")
                buttonStyle: "glass"
                controlSize: "large"
                backdrop: picture
                onTriggered: dialog.active = true
            }
        }
        Row {
            visible: !root.compact
            width: parent.width
            spacing: 12
            SControl { // A jump from side to side shows the spring alone, without the pointer
                id: track
                property bool far: false
                width: parent.width - menuPlate.width - parent.spacing
                height: 40
                label: Translation.tr("Show the motion")
                onClicked: far = !far
                Rectangle {
                    anchors.fill: parent
                    radius: height / 2
                    color: Qt.alpha(Theme.raisedBg, 1 - Appearance.glassTransparency) // As a panel, see the slider “Transparency level”
                    border.width: 1
                    border.color: Theme.separator
                }
                SText {
                    anchors.centerIn: parent
                    text: Theme.reduceMotion ? Translation.tr("The motion is reduced") : Translation.tr("Click to see the motion")
                    style: "callout"
                }
                Rectangle {
                    id: ball
                    y: 4
                    width: 56
                    height: 32
                    x: track.far ? track.width - width - 26 : 26 // Room to swing past the place
                    radius: Math.min(height / 2, Theme.radius.card)
                    color: Theme.accent
                    Behavior on x { SSpring { response: 0.5; dampingFraction: 0.62 } }
                    SGlassRim { opacity: Math.min(1, Theme.glassRim) }
                }
                SFocusRing { shown: track.focusVisible; radius: track.height / 2 }
            }
            Rectangle { // Menus and dialogs are denser than panels while the glass is nearly solid
                id: menuPlate
                width: 96
                height: track.height
                radius: Theme.radius.card
                // As Theme.glassFillThick is in the shell. Here menus are solid, see KitLook.qml
                readonly property real fill: Appearance.kitLook.glassFill
                color: Qt.alpha(Theme.raisedBg, Theme.increaseContrast || Theme.reduceTransparency ? 1 : Math.min(1, fill + 0.06 * Math.max(0, Math.min(1, (fill - 0.84) * 10))))
                border.width: 1
                border.color: Theme.separator
                SText {
                    anchors.centerIn: parent
                    text: Translation.tr("Menu")
                    style: "callout"
                }
            }
        }
    }

    Loader { // Exists only while it is open
        id: dialog
        active: false
        sourceComponent: SAlert {
            source: opener
            title: Translation.tr("A small dialog")
            message: Translation.tr("The dialog comes out of the button and goes back into it. The buttons do not change anything.")
            showsIcon: false
            actions: [{ text: Translation.tr("Cancel"), role: "cancel" }, { text: Translation.tr("OK") }]
            Component.onCompleted: present()
            onClosed: dialog.active = false
        }
    }
}
