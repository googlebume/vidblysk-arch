import QtQuick

/** One row of SList: selection, disclosure, icon, name, badge, separator and the swipe actions behind it. */
Item {
    id: root
    required property var list
    property var entry: null
    property real place: 0 // In the content, while the row moves too
    property bool leaving: false // Collapses after its removal. The same key may be back in another row already: this one is only a picture
    property bool lifted: false // The copy under the pointer while it is moved
    readonly property var row: entry?.row ?? ({})
    readonly property string key: entry?.key ?? ""
    readonly property bool selected: !lifted && list.selectedMap[key] === true
    readonly property bool joinedUp: selected && entry.i > 0 && list.joins(entry.i - 1, entry.i)
    readonly property bool joinedDown: selected && list.joins(entry.i, entry.i + 1)
    // While the plate flows it belongs to no row: the ink turns when it passes the middle of this one
    readonly property bool flowing: list.flow.flowing && !lifted
    readonly property bool lit: flowing ? entry !== null && list.flow.coversY(place + height / 2) : selected
    readonly property bool strong: lit && list.focused // Colored selection. Without focus it is gray
    readonly property bool hovered: list.hoverKey === key && key !== ""
    readonly property bool pressed: list.pressedKey === key && key !== ""
    readonly property bool dim: row.disabled === true
    readonly property color itemTint: row.tint ?? list.itemTint
    readonly property color ink: strong ? Theme.accentInk : Theme.label
    readonly property color ink2: strong ? Qt.alpha(Theme.accentInk, 0.8) : Theme.label2
    readonly property bool branch: Array.isArray(row.children)
    readonly property bool opened: branch && list.expandedMap[key] === true
    readonly property real indent: (entry?.depth ?? 0) * list.indentWidth
    readonly property real lead: list.insetLeft + indent + (list.outline ? list.chevronWidth : 0) // Where the content starts
    readonly property bool editing: list.editingKey === key && key !== "" && !lifted && !leaving
    readonly property real slide: list.swipedKey === key && key !== "" && !lifted ? list.swipeX : 0
    readonly property real cardRadius: list.st.card ? Theme.radius.card : 0
    readonly property bool firstInCard: list.st.card === true && entry?.first === true
    readonly property bool lastInCard: list.st.card === true && entry?.last === true
    visible: lifted || !list.hiddenMap[key]
    clip: slide !== 0

    Accessible.role: list.outline ? Accessible.TreeItem : Accessible.ListItem
    Accessible.name: [row.title ?? "", row.subtitle ?? "", row.badge !== undefined ? String(row.badge) : ""].filter(t => t !== "").join(", ")
    Accessible.selectable: list.selectionMode !== "none"
    Accessible.selected: selected
    Accessible.ignored: entry === null || lifted || leaving
    Accessible.onPressAction: { list.pick(key); list.activated(key); }

    // Swipe actions stay in place, the row slides off them
    Loader {
        active: root.slide !== 0
        x: root.slide > 0 ? 0 : root.width + root.slide
        width: Math.abs(root.slide); height: root.height
        clip: true
        sourceComponent: Item {
            id: tray
            readonly property bool leading: root.slide > 0
            readonly property var actions: leading ? root.list.swiped.leading : root.list.swiped.trailing
            readonly property real share: width / Math.max(1, actions.length)
            Repeater {
                model: tray.actions
                SControl {
                    id: act
                    required property var modelData
                    required property int index
                    readonly property bool outer: index === 0 // Next to the edge: a full swipe starts it
                    readonly property real place: tray.leading ? index : tray.actions.length - 1 - index
                    intent: modelData.intent ?? (modelData.role === "destructive" ? "destructive" : "")
                    readonly property color paint: modelData.role === "destructive" ? Theme.destructive : modelData.tint ?? (intent !== "" ? Theme.intentTone(intent) : Theme.gray)
                    readonly property color ink: Theme.onColor(paint)
                    pressColor: deep // It has its color at rest already, so the press is the same color, only deeper
                    readonly property color deep: { // Away from the ink, until the label reads well
                        const light = Theme.luminance(ink) > 0.5, own = Theme.luminance(ink) + 0.05;
                        let color = paint;
                        for (let k = 0.2; k < 0.75; k += 0.08) { color = Theme.mix(paint, light ? "#000000" : "#ffffff", k); const back = Theme.luminance(color) + 0.05; if (Math.max(own, back) / Math.min(own, back) >= 6.5) break; }
                        return color;
                    }
                    readonly property bool full: root.list.swipeFull
                    x: full ? (outer ? 0 : tray.leading ? tray.width : -tray.share) : place * tray.share
                    width: full && outer ? tray.width : tray.share
                    height: tray.height
                    focusable: false
                    label: modelData.text ?? modelData.id
                    onClicked: root.list.runSwipe(root.key, modelData)
                    Behavior on x { enabled: act.full; SSpring { response: 0.25 } }
                    Behavior on width { enabled: act.full; SSpring { response: 0.25 } }
                    plate: pane
                    Rectangle {
                        id: pane
                        anchors.fill: parent; anchors.margins: 2
                        radius: Theme.radius.small
                        color: act.down ? act.deep : act.paint
                    }
                    Column {
                        anchors.centerIn: parent
                        SIcon { anchors.horizontalCenter: parent.horizontalCenter; visible: name !== ""; name: act.modelData.icon ?? ""; size: 16 * Theme.textScale; filled: true; color: act.ink }
                        SText { anchors.horizontalCenter: parent.horizontalCenter; visible: act.height > 38 * Theme.textScale || !act.modelData.icon; text: act.modelData.text ?? ""; style: "caption"; emphasized: true; color: act.ink }
                    }
                }
            }
        }
    }
    Item {
        id: face
        x: root.slide
        width: root.width; height: root.height
        opacity: root.dim ? Theme.disabledOpacity : 1
        Rectangle { // .listRowBackground, alternating rows
            anchors.fill: parent
            topLeftRadius: root.firstInCard ? root.cardRadius : 0; topRightRadius: topLeftRadius
            bottomLeftRadius: root.lastInCard ? root.cardRadius : 0; bottomRightRadius: bottomLeftRadius
            visible: root.row.background !== undefined || (root.list.alternatingRowBackgrounds && (root.entry?.i ?? 0) % 2 === 1)
            color: root.row.background ?? Theme.alternateRow
        }
        Rectangle { // Selection. Neighbours join into one shape
            id: plate
            readonly property real r: root.list.st.selectionRadius
            anchors.fill: parent
            anchors.leftMargin: root.list.st.selectionInset; anchors.rightMargin: anchors.leftMargin
            topLeftRadius: root.joinedUp ? 0 : root.firstInCard ? root.cardRadius : r; topRightRadius: topLeftRadius
            bottomLeftRadius: root.joinedDown ? 0 : root.lastInCard ? root.cardRadius : r; bottomRightRadius: bottomLeftRadius
            color: root.lifted ? Theme.raisedBg : root.selected && !root.flowing ? (root.strong ? Theme.accent : Theme.fillPressed)
                : root.pressed ? Theme.fillHover : root.hovered && root.list.hoverEffect && !root.row.hoverEffectDisabled ? Theme.fill2 : "transparent"
            border.width: root.lifted || (Theme.increaseContrast && root.selected && !root.flowing && !root.strong && !root.joinedUp && !root.joinedDown) ? 1 : 0
            border.color: root.lifted ? Theme.separator : Theme.controlBorder
        }
        Rectangle { // The keyboard position without a selection
            anchors.fill: plate
            radius: root.list.st.selectionRadius
            color: "transparent"
            visible: root.list.byKeyboard && root.list.focused && root.list.currentKey === root.key && !root.selected && !root.lifted
            border.width: 2
            border.color: Theme.focusRing
        }
        SControl { // Disclosure triangle
            visible: root.branch
            x: root.list.insetLeft + root.indent - 3
            width: root.list.chevronWidth; height: root.height
            focusable: false
            label: root.opened ? Theme.tr("Згорнути") : Theme.tr("Розгорнути")
            onPressed: root.list.takeFocus()
            onClicked: root.list.setExpanded(root.key, !root.opened, (hand.modifiers & Qt.AltModifier) !== 0)
            SListPointer { id: hand }
            plate: spot
            Rectangle { id: spot; anchors.centerIn: parent; width: 20; height: 20; radius: Theme.radius.small; color: parent.down ? Theme.fill : "transparent" }
            SIcon {
                anchors.centerIn: parent
                name: "chevron_right"; size: 16 * Theme.textScale; weight: 600
                color: root.ink2
                rotation: root.opened ? 90 : 0
                Behavior on rotation { SSpring { response: 0.35; dampingFraction: 0.7 } }
            }
        }
        Loader { // The row of the user: gets `line`, this item
            id: custom
            active: root.list.rowDelegate !== null
            anchors.fill: parent
            sourceComponent: Item { id: slot; Component.onCompleted: root.list.rowDelegate.createObject(slot, { line: root }) }
        }
        Item {
            id: standard
            visible: !custom.active
            x: root.lead
            width: root.width - x - root.list.insetRight; height: root.height
            readonly property real gap: 7
            SIcon {
                id: icon
                visible: name !== ""
                anchors.verticalCenter: parent.verticalCenter
                name: root.row.icon ?? ""
                size: (root.row.subtitle ? 22 : 16) * Theme.textScale
                color: root.strong ? root.ink : root.itemTint
            }
            Column {
                id: words
                x: icon.visible ? icon.width + standard.gap : 0
                width: tail.x - x - standard.gap
                anchors.verticalCenter: parent.verticalCenter
                opacity: root.editing ? 0 : 1
                SText { width: parent.width; text: root.row.title ?? ""; elide: root.row.elideMiddle ? Text.ElideMiddle : Text.ElideRight; color: root.ink; emphasized: root.row.emphasized === true }
                SText { width: parent.width; visible: text !== ""; text: root.row.subtitle ?? ""; style: "subheadline"; elide: Text.ElideRight; color: root.ink2 }
            }
            Loader {
                active: root.editing && !custom.active
                x: words.x - 6; width: words.width + 6
                anchors.verticalCenter: parent.verticalCenter
                sourceComponent: SListField {
                    onCommit: text => root.list.commitName(root.key, text)
                    onCancel: root.list.endEdit()
                    error: inputItem.text.trim() === "" ? "empty" : ""
                }
                onLoaded: item.start(root.row.title ?? "") // Now, not later: the next key belongs to it
            }
            Row {
                id: tail
                x: parent.width - width
                height: parent.height
                spacing: 6
                SText { visible: text !== ""; anchors.verticalCenter: parent.verticalCenter; text: root.row.value ?? ""; color: root.ink2 }
                Rectangle { // .badge
                    id: badge
                    readonly property string prominence: root.row.badgeProminence ?? root.list.badgeProminence
                    readonly property bool loud: prominence === "increased"
                    visible: root.row.badge !== undefined && root.row.badge !== 0 && root.row.badge !== ""
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.max(height, count.implicitWidth + (loud ? 12 : 0)); height: count.implicitHeight + 3
                    radius: height / 2
                    color: !loud ? "transparent" : root.strong ? root.ink : Theme.destructive
                    SText {
                        id: count
                        anchors { verticalCenter: parent.verticalCenter; right: badge.loud ? undefined : parent.right; horizontalCenter: badge.loud ? parent.horizontalCenter : undefined }
                        text: String(root.row.badge ?? "")
                        style: "subheadline"; emphasized: badge.loud
                        font.features: ({ tnum: 1 })
                        color: badge.loud ? (root.strong ? Theme.accent : Theme.onColor(Theme.destructive)) : badge.prominence === "decreased" && !root.strong ? Theme.label3 : root.ink2
                    }
                }
                SIcon { visible: root.row.checked === true; anchors.verticalCenter: parent.verticalCenter; name: "check"; weight: 600; size: 16 * Theme.textScale; color: root.strong ? root.ink : Theme.accent }
                SIcon { visible: root.row.link === true; anchors.verticalCenter: parent.verticalCenter; name: "chevron_right"; size: 16 * Theme.textScale; color: root.strong ? root.ink : Theme.label3 }
            }
        }
        Rectangle { // Separator. Starts where the text starts
            readonly property bool wanted: root.row.separator ?? root.list.separators
            visible: wanted && !root.lifted && !root.selected && root.entry !== null && !(root.entry.last) && !root.list.isSelectedAt(root.entry.i + 1)
            x: root.row.separatorInset ?? (custom.active ? root.list.insetLeft : root.lead + words.x)
            anchors.bottom: parent.bottom
            width: parent.width - x - (root.list.st.card ? 0 : root.list.insetRight)
            height: 1
            color: root.row.separatorTint ?? root.list.separatorTint
        }
    }
}
