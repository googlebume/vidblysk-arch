pragma ComponentBehavior: Bound
import QtQuick
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets

Item {
    id: root

    signal clicked(event: var)
    property alias iconText: fabWidget.iconText
    default property alias fabData: fabWidget.data
    property bool enableShadow: true
    property color colGlass: Appearance.colors.colLayer0

    anchors {
        verticalCenter: parent.verticalCenter
    }
    implicitWidth: fabWidget.implicitWidth
    implicitHeight: fabWidget.implicitHeight
    Loader {
        active: root.enableShadow
        anchors.fill: parent
        sourceComponent: StyledRectangularShadow {
            target: fabWidget
            anchors.fill: undefined // The loader sizes it
            radius: fabWidget.buttonRadius
        }
    }
    FloatingActionButton {
        id: fabWidget
        onClicked: e => root.clicked(e)
        baseSize: 48
        colBackground: Appearance.apple ? root.colGlass : Appearance.colors.colTertiaryContainer
        colBackgroundHover: Appearance.apple ? ColorUtils.mix(root.colGlass, Appearance.colors.colOnLayer0, 0.9) : Appearance.colors.colTertiaryContainerHover
        colRipple: Appearance.apple ? ColorUtils.mix(root.colGlass, Appearance.colors.colOnLayer0, 0.8) : Appearance.colors.colTertiaryContainerActive
        colOnBackground: Appearance.colors.colOnTertiaryContainer
    }
    Loader {
        active: Appearance.apple
        anchors.fill: parent
        sourceComponent: GlassRim {
            radius: fabWidget.buttonRadius
        }
    }
}