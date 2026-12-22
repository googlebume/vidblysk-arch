import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import QtQuick
import QtQuick.Layouts

RippleButton {
    id: button
    property string day
    property int isToday
    property bool bold

    Layout.fillWidth: false
    Layout.fillHeight: false
    implicitWidth: Appearance.apple ? 36 : 38
    implicitHeight: implicitWidth
    opacity: (enabled || Appearance.apple) ? 1 : 0.4 // Apple: weekday names are secondary labels, not unavailable buttons

    toggled: (isToday == 1)
    buttonRadius: Appearance.apple ? height / 2 : Appearance.rounding.small
    
    contentItem: StyledText {
        anchors.fill: parent
        text: day
        horizontalAlignment: Text.AlignHCenter
        font.pixelSize: Appearance.apple ? (button.bold ? Appearance.font.pixelSize.smaller : Appearance.font.pixelSize.small) : Appearance.font.pixelSize.small
        font.weight: bold ? Font.DemiBold : Font.Normal
        color: (Appearance.apple && button.bold) ? Appearance.colors.colSubtext : (isToday == 1) ? Appearance.m3colors.m3onPrimary : 
            (isToday == 0) ? Appearance.colors.colOnLayer1 : 
            Appearance.apple ? ColorUtils.transparentize(Appearance.colors.colSubtext, 0.4) : Appearance.colors.colOutlineVariant

        Behavior on color {
            animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
        }
    }
}

