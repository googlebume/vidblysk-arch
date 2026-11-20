import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.kit

RowLayout {
    id: root
    required property string icon
    required property string label
    required property string value
    spacing: 5

    SIcon {
        name: root.icon
        size: Appearance.font.pixelSize.large
        color: Theme.label2
    }
    SText { text: root.label }
    SText {
        Layout.fillWidth: true
        Layout.leftMargin: 12
        horizontalAlignment: Text.AlignRight
        visible: root.value !== ""
        level: "secondary"
        font.features: ({ tnum: 1 }) // The numbers change while one looks at them
        text: root.value
    }
}
