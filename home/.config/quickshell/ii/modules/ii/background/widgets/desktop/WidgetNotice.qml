import qs.kit
import QtQuick

/** What a desktop widget says when it has nothing to show. SContentUnavailable of the kit is too pale and too wide for one. */
Column {
    id: root
    required property WidgetContent widget
    // Not `secondary`: over a see-through background it falls below 4.5 : 1 here and there
    property string icon
    property string title
    property string note
    anchors.centerIn: parent
    width: parent.width
    spacing: Math.round(4 * Theme.textScale)
    SIcon { anchors.horizontalCenter: parent.horizontalCenter; name: root.icon; size: Math.round(24 * Theme.textScale); filled: true; renderType: Text.NativeRendering; color: Theme.label }
    SText { width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; maximumLineCount: 3; elide: Text.ElideRight; text: root.title; emphasized: true }
    SText {
        visible: text !== ""
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        maximumLineCount: 2
        elide: Text.ElideRight
        text: root.note
        font.pixelSize: root.widget.smallText
        color: Theme.label
    }
}
