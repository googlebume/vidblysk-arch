import qs.services
import qs.modules.common
import QtQuick
import QtQuick.Layouts

// Date and time of the lock screen in Apple mode
ColumnLayout {
    id: root
    property color colText: Appearance.colors.colOnLayer0
    spacing: -6

    ClockText {
        text: DateTime.longDate
        color: root.colText
        horizontalAlignment: Text.AlignHCenter
        font {
            family: Appearance.font.family.main
            pixelSize: 24
            weight: Font.DemiBold
            variableAxes: Appearance.font.variableAxes.title
        }
    }
    ClockText {
        text: DateTime.time
        color: root.colText
        horizontalAlignment: Text.AlignHCenter
        font {
            family: Appearance.font.family.main
            pixelSize: 128
            weight: Font.Light
            variableAxes: ({ "wght": 330 })
        }
    }
}
