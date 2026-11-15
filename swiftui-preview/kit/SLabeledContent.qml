import QtQuick
import "SFieldTools.js" as Tools

/**
 * LabeledContent(title, value:) { content }. A row of a form: grouped puts the content at the far side, columns lines the labels up.
 * When both do not fit in one line, the content goes under the label.
 */
Item {
    id: root
    property string title
    property string subtitle
    property string icon
    property string value
    property bool selectable: false
    property string controlSize: "regular"
    property bool labelsHidden: false
    property bool isRequired: false
    default property alias content: holder.data
    property Item form: null
    readonly property var m: Theme.metrics(controlSize)
    readonly property bool columns: form?.columns ?? false
    readonly property bool grouped: form !== null && !columns
    readonly property real titleWidth: labelsHidden ? 0 : names.natural
    readonly property real gap: 10
    readonly property real side: grouped ? 12 : 0
    readonly property real labelColumn: columns ? form.labelColumn : 0
    readonly property bool stacked: !labelsHidden && (columns ? width < labelColumn + gap + holder.implicitWidth : titleWidth + holder.implicitWidth + gap + side * 2 > width) && width > 0 && holder.implicitWidth > width * 0.45
    readonly property real available: Math.max(0, width - side * 2 - (columns && !stacked ? labelColumn + gap : 0)) // For content that wants the whole place
    Component.onCompleted: { form = Tools.ancestor(root, "isForm"); form?.addRow(root); }
    Component.onDestruction: form?.removeRow(root)

    width: parent?.width ?? implicitWidth
    implicitWidth: titleWidth + gap + holder.implicitWidth + side * 2
    implicitHeight: (stacked ? names.height + 6 + holder.height : Math.max(names.y + names.height, holder.y + holder.height) - inset) + inset * 2
    readonly property real inset: grouped ? 7 : 0
    Accessible.role: Accessible.Grouping
    Accessible.name: title + (value ? ": " + value : "")

    Row {
        id: names
        readonly property real natural: Math.max(titleText.implicitWidth, subText.visible ? Math.min(subText.implicitWidth, 260) : 0) + (mark.visible ? mark.width + spacing : 0)
        readonly property real room: root.stacked ? root.width - root.side * 2 : root.columns ? root.labelColumn : Math.max(40, root.width - root.side * 2 - holder.implicitWidth - root.gap)
        visible: !root.labelsHidden
        spacing: 7
        x: root.columns && !root.stacked ? Math.max(0, root.labelColumn - Math.min(natural, room)) : root.side
        // The label sits on the first line of the control, also when a message or a text makes it tall
        y: root.inset + (root.stacked ? 0 : Math.max(0, (Math.min(Math.max(holder.height, titleText.height), root.m.height) - (subText.visible && !root.columns ? texts.height : Math.max(titleText.height, mark.visible ? mark.height : 0))) / 2))
        SIcon { id: mark; visible: root.icon !== ""; anchors.verticalCenter: root.subtitle ? undefined : parent.verticalCenter; name: root.icon; size: Math.round(root.m.icon * 1.1); color: Theme.accent }
        Column {
            id: texts
            anchors.verticalCenter: root.subtitle ? undefined : parent.verticalCenter
            width: Math.min(names.natural, names.room) - (mark.visible ? mark.width + names.spacing : 0)
            SText { id: titleText; width: parent.width; text: root.title + (root.columns && root.title ? ":" : ""); font.pixelSize: root.m.font; wrapMode: Text.WordWrap; horizontalAlignment: root.columns && !root.stacked ? Text.AlignRight : Text.AlignLeft; Accessible.ignored: true }
            SText { id: subText; width: parent.width; visible: root.subtitle !== ""; text: root.subtitle; style: "subheadline"; level: "secondary"; wrapMode: Text.WordWrap; horizontalAlignment: titleText.horizontalAlignment }
        }
    }
    Row {
        id: holder
        spacing: 8
        x: root.stacked ? root.side : root.columns ? root.labelColumn + root.gap : Math.max(root.side, root.width - root.side - width)
        y: root.inset + (root.stacked ? names.height + 6 : Math.max(0, (Math.min(root.m.height, names.height) - height) / 2))
        SText {
            visible: root.value !== "" && !root.selectable
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, root.width * 0.6)
            text: root.value; elide: Text.ElideRight; font.pixelSize: root.m.font
            level: root.columns ? "primary" : "secondary"
            Accessible.ignored: true
        }
        Loader { active: root.selectable; visible: active; sourceComponent: SFieldSelectableText { text: root.value; font.pixelSize: root.m.font; level: root.columns ? "primary" : "secondary"; wrapMode: TextEdit.NoWrap } }
    }
}
