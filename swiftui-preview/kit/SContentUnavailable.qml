import QtQuick

/**
 * ContentUnavailableView(title, systemImage:, description:) with actions below. variant: "" or search
 * ContentUnavailableView.search(text:) is `variant: "search"; searchText: "…"`. Centers in its parent space, wraps when it is narrow.
 */
Item {
    id: root
    property string variant: ""
    property string searchText: ""
    property string title: variant === "search" ? (searchText !== "" ? Theme.tr("Немає результатів для «%1»").arg(searchText) : Theme.tr("Немає результатів")) : ""
    property string icon: variant === "search" ? "search" : ""
    property string description: variant === "search" ? Theme.tr("Перевірте написання або спробуйте інший запит.") : ""
    default property alias actions: buttons.data
    readonly property bool small: height > 0 && height < 170 * Theme.textScale
    implicitWidth: 320
    implicitHeight: column.implicitHeight + 32
    Accessible.role: Accessible.StaticText
    Accessible.name: title + (description !== "" ? ". " + description : "")
    Column {
        id: column
        anchors.centerIn: parent
        width: Math.min(parent.width - 24, 340 * Theme.textScale)
        spacing: root.small ? 4 : 8
        SIcon { visible: root.icon !== ""; anchors.horizontalCenter: parent.horizontalCenter; name: root.icon; size: root.small ? 30 : 46; weight: 400; color: Theme.label2 }
        SText { width: parent.width; text: root.title; style: root.small ? "title3" : "title2"; emphasized: true; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; maximumLineCount: 3; elide: Text.ElideRight }
        SText { visible: text !== ""; width: parent.width; text: root.description; level: "secondary"; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap }
        Item { visible: buttons.shown.length > 0; width: 1; height: 4 }
        Grid { // Side by side, or one under another when it is narrow
            id: buttons
            readonly property var shown: Array.from(children).filter(c => c.visible)
            readonly property real total: { let w = 0; for (const c of shown) w += c.width + spacing; return w - spacing; }
            visible: children.length > 0 // Not `shown`: hidden here, they would all count as hidden
            anchors.horizontalCenter: parent.horizontalCenter
            columns: total > column.width ? 1 : Math.max(1, shown.length)
            horizontalItemAlignment: Grid.AlignHCenter
            spacing: 8
        }
    }
}
