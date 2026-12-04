import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

/**
 * Material 3 button with expressive bounciness. 
 * See https://m3.material.io/components/button-groups/overview
 */
Button {
    id: root
    property bool toggled
    property string buttonText
    property real buttonRadius: Appearance?.rounding?.small ?? 8
    property real buttonRadiusPressed: Appearance?.rounding?.small ?? 6
    property var downAction // When left clicking (down)
    property var releaseAction // When left clicking (release)
    property var altAction // When right clicking
    property var middleClickAction // When middle clicking
    property bool bounce: true
    property bool liquid: true // Apple mode: swells, stretches and lights up while pressed
    property bool raised: false // Apple mode: outlined, like the selected segment of a segmented Picker
    property real baseWidth: contentItem.implicitWidth + horizontalPadding * 2
    property real baseHeight: contentItem.implicitHeight + verticalPadding * 2
    property bool enableImplicitWidthAnimation: true
    property bool enableImplicitHeightAnimation: true
    property real clickedWidth: baseWidth + (isAtSide ? 10 : 20)
    property real clickedHeight: baseHeight
    property var parentGroup: root.parent
    property int indexInParent: parentGroup?.children.indexOf(root) ?? -1
    property int clickIndex: parentGroup?.clickIndex ?? -1
    property bool isAtSide: indexInParent === 0 || indexInParent === (parentGroup?.childrenCount - 1)

    Layout.fillWidth: (clickIndex - 1 <= indexInParent && indexInParent <= clickIndex + 1)
    Layout.fillHeight: (clickIndex - 1 <= indexInParent && indexInParent <= clickIndex + 1)
    implicitWidth: (root.down && bounce && !Appearance.apple) ? clickedWidth : baseWidth
    implicitHeight: (root.down && bounce && !Appearance.apple) ? clickedHeight : baseHeight

    property color colBackground: ColorUtils.transparentize(colBackgroundHover, 1) || "transparent"
    property color colBackgroundHover: Appearance?.colors.colLayer1Hover ?? "#E5DFED"
    property color colBackgroundActive: Appearance?.colors.colLayer1Active ?? "#D6CEE2"
    property color colBackgroundToggled: Appearance?.colors.colPrimaryGlass ?? "#65558F"
    property color colBackgroundToggledHover: Appearance?.colors.colPrimaryGlassHover ?? "#77699C"
    property color colBackgroundToggledActive: Appearance?.colors.colPrimaryGlassActive ?? "#D6CEE2"

    // Pressed look. In the Apple mode it goes away while the pointer is dragged off the button.
    readonly property bool looksDown: Appearance.apple ? (root.pressed || (root.down && buttonMouseArea.containsMouse)) : root.down
    readonly property bool morphed: root.down && !Appearance.apple
    opacity: (Appearance.apple && !root.enabled && (root.parent?.enabled ?? true)) ? 0.4 : 1

    property real radius: root.morphed ? root.buttonRadiusPressed : root.buttonRadius
    property real leftRadius: root.morphed ? root.buttonRadiusPressed : root.buttonRadius
    property real rightRadius: root.morphed ? root.buttonRadiusPressed : root.buttonRadius
    property color color: (root.enabled || Appearance.apple) ? (root.toggled ? 
        (root.looksDown ? colBackgroundToggledActive : 
            root.hovered ? colBackgroundToggledHover : 
            colBackgroundToggled) :
        (root.looksDown ? colBackgroundActive : 
            root.hovered ? colBackgroundHover : 
            colBackground)) : colBackground

    onDownChanged: {
        if (root.down && !Appearance.apple) {
            if (root.parent.clickIndex !== undefined) {
                root.parent.clickIndex = parent.children.indexOf(root)
            }
        }
    }

    Behavior on implicitWidth {
        enabled: root.enableImplicitWidthAnimation
        animation: Appearance.animation.clickBounce.numberAnimation.createObject(this)
    }

    Behavior on implicitHeight {
        enabled: root.enableImplicitHeightAnimation
        animation: Appearance.animation.clickBounce.numberAnimation.createObject(this)
    }

    Behavior on leftRadius {
        animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
    }
    Behavior on rightRadius {
        animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
    }

    property alias mouseArea: buttonMouseArea
    MouseArea {
        id: buttonMouseArea
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onPressed: (event) => { 
            if(event.button === Qt.RightButton) {
                if (root.altAction) root.altAction();
                return;
            }
            if(event.button === Qt.MiddleButton) {
                if (root.middleClickAction) root.middleClickAction();
                return;
            }
            root.down = true
            if (root.liquid) Liquid.press(root, event.x, event.y);
            if (root.downAction) root.downAction();
        }
        onPositionChanged: (event) => Liquid.move(root, event.x, event.y)
        onReleased: (event) => {
            root.down = false
            Liquid.release(root);
            if (event.button != Qt.LeftButton) return;
            if (root.releaseAction) root.releaseAction();
        }
        onClicked: (event) => {
            if (event.button != Qt.LeftButton) return;
            root.click()
        }
        onCanceled: (event) => {
            root.down = false
            Liquid.release(root);
        }

        onPressAndHold: (event) => {
            if (Appearance.apple && !root.altAction) { // Still a click on release
                event.accepted = false;
                return;
            }
            altAction(); 
            root.down = false; 
            Liquid.release(root);
            root.clicked = false;
        };
    }

    property bool tabbedTo: root.focus && (focusReason === Qt.TabFocusReason || focusReason === Qt.BacktabFocusReason)
    background: Rectangle {
        id: buttonBackground
        topLeftRadius: root.leftRadius
        topRightRadius: root.rightRadius
        bottomLeftRadius: root.leftRadius
        bottomRightRadius: root.rightRadius
        implicitHeight: 50

        color: root.color
        Behavior on color {
            // Reading targetValue makes this update right before the write, so a press shows at once and eases out
            enabled: targetValue === undefined || !(Appearance.apple && root.looksDown)
            animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
        }

        border.width: Appearance.apple ? (root.raised ? 1 : 0) : root.tabbedTo ? 2 : 0
        border.color: Appearance.apple ? Appearance.colors.colSeparator : Appearance.colors.colSecondary

        Loader {
            active: Appearance.apple && root.color.a > 0.02
            anchors.fill: parent
            sourceComponent: GlassRim {
                corners: Qt.vector4d(root.leftRadius, root.rightRadius, root.rightRadius, root.leftRadius)
                strength: root.toggled ? 0.55 : Appearance.m3colors.darkmode ? 0.3 : 0.45
            }
        }
        FocusRing {
            shown: root.visualFocus
            radius: root.leftRadius
        }
    }

    contentItem: StyledText {
        text: root.buttonText
    }
}
