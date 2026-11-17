import QtQuick
/** A caption under a component: `SState { caption: "disabled"; SButton { … } }` */
Column {
    property string caption
    default property alias content: holder.data
    spacing: 6
    Item { id: holder; implicitWidth: childrenRect.width; implicitHeight: childrenRect.height }
    SText { text: parent.caption; style: "caption"; level: "secondary" }
}
