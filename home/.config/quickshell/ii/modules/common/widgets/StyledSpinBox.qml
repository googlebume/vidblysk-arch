import qs.modules.common
import qs.modules.common.functions
import QtQuick
import QtQuick.Controls

/**
 * Material 3 styled SpinBox component. In the Apple mode, a text field with a SwiftUI Stepper on its right.
 */
SpinBox {
    id: root

    property real baseHeight: Appearance.apple ? Appearance.sizes.controlHeight : 35
    property real radius: Appearance.apple ? Appearance.rounding.verysmall : Appearance.rounding.small
    property real innerButtonRadius: Appearance.apple ? 0 : Appearance.rounding.unsharpen
    readonly property real stepperWidth: 24
    editable: true

    opacity: root.enabled ? 1 : 0.4

    states: State {
        when: Appearance.apple
        PropertyChanges {
            root.rightInset: root.stepperWidth + 6 // The background is only behind the number
            root.leftPadding: 8
            root.rightPadding: root.rightInset + 8
            root.topPadding: 0
            root.bottomPadding: 0
        }
    }

    background: Rectangle {
        color: Appearance.colors.colLayer2
        radius: root.radius
        border.width: Appearance.apple ? 1 : 0
        border.color: Appearance.colors.colSeparator

        GlassRim {
            strength: Appearance.m3colors.darkmode ? 0.25 : 0.45
        }
        FocusRing {
            shown: root.activeFocus
        }
    }

    contentItem: Item {
        implicitHeight: root.baseHeight
        implicitWidth: Math.max(labelText.implicitWidth, 40)

        StyledTextInput {
            id: labelText
            anchors.centerIn: parent
            text: root.value // displayText would make the numbers weird like 1,000 instead of 1000
            color: Appearance.colors.colOnLayer2
            font.family: Appearance.font.family.numbers
            font.variableAxes: Appearance.font.variableAxes.numbers
            font.pixelSize: Appearance.font.pixelSize.small
            validator: root.validator
            onTextChanged: {
                root.value = parseFloat(text);
            }
        }
    }

    // The stepper answers as one piece of glass
    readonly property bool stepping: up.pressed || down.pressed
    onSteppingChanged: {
        if (!stepping) return Liquid.release(stepper);
        Liquid.press(stepper, stepper.width / 2, stepper.height * (up.pressed ? 0.2 : 0.8));
    }
    Item {
        id: stepper
        readonly property real radius: root.radius
        visible: Appearance.apple
        z: 1
        x: root.width - width
        anchors.verticalCenter: parent.verticalCenter
        width: root.stepperWidth
        height: root.baseHeight
        GlassRim {
            radius: root.radius
            strength: Appearance.m3colors.darkmode ? 0.3 : 0.45
        }
    }

    down.indicator: Rectangle {
        anchors {
            verticalCenter: parent.verticalCenter
            verticalCenterOffset: Appearance.apple ? height / 2 : 0
        }
        x: Appearance.apple ? root.width - width : 0
        implicitHeight: Appearance.apple ? root.baseHeight / 2 : root.baseHeight
        implicitWidth: Appearance.apple ? root.stepperWidth : root.baseHeight
        topLeftRadius: Appearance.apple ? 0 : root.radius
        bottomLeftRadius: root.radius
        topRightRadius: root.innerButtonRadius
        bottomRightRadius: Appearance.apple ? root.radius : root.innerButtonRadius

        color: Appearance.apple ? (root.down.pressed ? Appearance.colors.colFillActive : root.down.hovered ? Appearance.colors.colFillHover : Appearance.colors.colFill) :
            root.down.pressed ? Appearance.colors.colLayer2Active : 
            root.down.hovered ? Appearance.colors.colLayer2Hover : 
            ColorUtils.transparentize(Appearance.colors.colLayer2)
        Behavior on color {
            animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
        }

        MaterialSymbol {
            anchors.centerIn: parent
            text: Appearance.apple ? "keyboard_arrow_down" : "remove"
            iconSize: Appearance.apple ? 16 : 20
            opacity: (Appearance.apple && root.value === root.from) ? 0.4 : 1
            color: Appearance.colors.colOnLayer2
        }
    }

    up.indicator: Rectangle {
        anchors {
            verticalCenter: parent.verticalCenter
            verticalCenterOffset: Appearance.apple ? -height / 2 : 0
            right: parent.right
        }
        implicitHeight: Appearance.apple ? root.baseHeight / 2 : root.baseHeight
        implicitWidth: Appearance.apple ? root.stepperWidth : root.baseHeight
        topRightRadius: root.radius
        bottomRightRadius: Appearance.apple ? 0 : root.radius
        topLeftRadius: Appearance.apple ? root.radius : root.innerButtonRadius
        bottomLeftRadius: root.innerButtonRadius

        color: Appearance.apple ? (root.up.pressed ? Appearance.colors.colFillActive : root.up.hovered ? Appearance.colors.colFillHover : Appearance.colors.colFill) :
            root.up.pressed ? Appearance.colors.colLayer2Active : 
            root.up.hovered ? Appearance.colors.colLayer2Hover : 
            ColorUtils.transparentize(Appearance.colors.colLayer2)
        Behavior on color {
            animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
        }

        MaterialSymbol {
            anchors.centerIn: parent
            text: Appearance.apple ? "keyboard_arrow_up" : "add"
            iconSize: Appearance.apple ? 16 : 20
            opacity: (Appearance.apple && root.value === root.to) ? 0.4 : 1
            color: Appearance.colors.colOnLayer2
        }
    }
}
