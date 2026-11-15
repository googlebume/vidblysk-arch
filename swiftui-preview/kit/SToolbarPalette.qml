import QtQuick

/** The sheet of "Customize Toolbar…": every item, the default set, label style. Items are dragged to the bar and out of it. */
Item {
    id: root
    property SToolbar toolbar
    implicitHeight: column.implicitHeight + 28
    MouseArea { anchors.fill: parent; cursorShape: Qt.ArrowCursor; hoverEnabled: true; onWheel: e => e.accepted = true } // The window below is not reachable
    SGlass { anchors.fill: parent; radius: Theme.radius.sheet }
    Rectangle { anchors.fill: parent; radius: Theme.radius.sheet; color: Theme.raisedBg; border.width: 1; border.color: Theme.separator }
    Column {
        id: column
        x: 16; y: 14
        width: parent.width - 32
        spacing: 12
        SText { text: Theme.tr("Перетягніть потрібне на панель. Щоб прибрати, витягніть з панелі."); emphasized: true; width: parent.width; wrapMode: Text.WordWrap }
        Flow {
            width: parent.width
            spacing: 6
            Repeater {
                // Fixed list: it must not be made again while one of its items is dragged
                model: [...root.toolbar.items].filter(i => i.customizationBehavior !== "disabled" && i.spacer === "").concat([{ spacer: "fixed", text: Theme.tr("Проміжок") }, { spacer: "flexible", text: Theme.tr("Гнучкий проміжок") }])
                Item {
                    id: sample
                    required property var modelData
                    readonly property bool used: modelData.spacer === "" ? root.toolbar.current.includes(modelData.itemId) : root.toolbar.spareSpacer(modelData.spacer) === null
                    width: Math.max(64, name.implicitWidth + 12); height: 36 + 6 + name.implicitHeight
                    opacity: used ? 0.35 : 1
                    Accessible.role: Accessible.Button
                    Accessible.name: modelData.text
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 38; height: 36; radius: 18
                        color: area.containsMouse && !sample.used ? Theme.fillHover : Theme.fill
                        SIcon { anchors.centerIn: parent; size: 19; name: sample.modelData.spacer === "flexible" ? "arrow_range" : sample.modelData.spacer === "fixed" ? "space_bar" : sample.modelData.placement === "search" ? "search" : sample.modelData.icon || "text_fields" }
                    }
                    SText { id: name; text: sample.modelData.text || Theme.tr("Пошук"); style: "caption"; level: "secondary"; anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter }
                    MouseArea {
                        id: area
                        anchors.fill: parent
                        hoverEnabled: true
                        enabled: !sample.used || pressed
                        preventStealing: true
                        cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                        onPressed: e => root.toolbar.dragStart(sample.modelData.spacer ? root.toolbar.spareSpacer(sample.modelData.spacer) : sample.modelData, mapToItem(root.toolbar, e.x, e.y), true)
                        onPositionChanged: e => { if (pressed) root.toolbar.dragMove(mapToItem(root.toolbar, e.x, e.y)); }
                        onReleased: root.toolbar.dragEnd()
                        onCanceled: root.toolbar.dragCancel()
                    }
                }
            }
        }
        Rectangle { width: parent.width; height: 1; color: Theme.separator }
        Flow {
            width: parent.width
            spacing: 8
            SPicker {
                pickerStyle: "segmented"
                options: [{ text: Theme.tr("Іконка й текст"), tag: "titleAndIcon" }, { text: Theme.tr("Лише іконка"), tag: "iconOnly" }, { text: Theme.tr("Лише текст"), tag: "titleOnly" }]
                Binding on selection { value: root.toolbar.toolbarLabelStyle }
                onPicked: tag => root.toolbar.toolbarLabelStyle = tag
            }
            SButton { text: Theme.tr("Типовий набір"); onTriggered: root.toolbar.reset() }
            SButton { text: Theme.tr("Готово"); buttonStyle: "borderedProminent"; onTriggered: root.toolbar.customizing = false }
        }
    }
}
