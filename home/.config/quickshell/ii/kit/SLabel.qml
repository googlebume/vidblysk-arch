import QtQuick

/** Label(title, systemImage:). labelStyle: automatic/titleAndIcon, titleOnly, iconOnly. The icon scales with the text */
Item {
    id: root
    property string text
    property string icon
    property string subtitle
    property string labelStyle: "automatic"
    property string style: "body" // Text style of the font
    property bool emphasized: false
    property color ink: Theme.label
    property color iconColor: ink
    property bool filled: false
    readonly property bool showsIcon: labelStyle !== "titleOnly" && icon !== ""
    readonly property bool showsTitle: labelStyle !== "iconOnly"
    readonly property real iconSize: Math.round(Theme.textSize(style) * 1.3)
    readonly property real start: showsIcon ? iconSize + Math.round(Theme.textSize(style) * 0.45) : 0
    implicitWidth: showsTitle ? start + Math.max(title.implicitWidth, below.visible ? below.implicitWidth : 0) : iconSize
    implicitHeight: showsTitle ? texts.implicitHeight : iconSize
    opacity: enabled || (parent && !parent.enabled) ? 1 : Theme.disabledOpacity
    Accessible.role: Accessible.StaticText
    Accessible.name: text
    Accessible.description: subtitle
    SIcon { visible: root.showsIcon; y: root.showsTitle ? (title.height - height) / 2 : 0; name: root.icon; size: root.iconSize; filled: root.filled; color: root.iconColor }
    Column {
        id: texts
        x: root.start
        width: root.width - x
        visible: root.showsTitle
        SText { id: title; width: Math.min(implicitWidth, parent.width); text: root.text; style: root.style; emphasized: root.emphasized; color: root.ink; elide: Text.ElideRight; Accessible.ignored: true }
        SText { id: below; visible: text !== ""; width: parent.width; text: root.subtitle; style: "subheadline"; level: "secondary"; wrapMode: Text.WordWrap; Accessible.ignored: true }
    }
}
