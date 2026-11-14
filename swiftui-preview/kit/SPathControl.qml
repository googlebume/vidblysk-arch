import QtQuick

/**
 * NSPathControl. pathStyle: standard (breadcrumbs), popUp (one button with a menu of parents).
 * path: [{ id, title, icon }] from the root to the item. When there is no room, names between the first and the last hide and only
 * icons stay; the pointer or the keyboard over such a part shows its name. If even icons do not fit, the middle becomes "…" with a menu.
 * Keyboard: Left, Right, Home, End, Enter. A click tells `activated(index)`.
 */
FocusScope {
    id: root
    property var path: []
    property string pathStyle: "standard"
    property string controlSize: "regular"
    readonly property var m: Theme.metrics(controlSize)
    property bool bordered: false
    property int current: -1 // Under the keyboard
    property int peek: -1 // Shows its name because of hover
    signal activated(int index)
    readonly property real pad: bordered ? 8 : 0
    readonly property real arrowWidth: 16
    readonly property int focusedPart: activeFocus && keyed ? current : -1
    property bool keyed: false
    implicitWidth: pathStyle === "popUp" ? pop.implicitWidth : fullWidth + pad * 2
    implicitHeight: pathStyle === "popUp" ? pop.implicitHeight : m.height
    activeFocusOnTab: pathStyle === "standard"
    opacity: enabled || (parent && !parent.enabled) ? 1 : Theme.disabledOpacity
    Accessible.role: Accessible.List
    Accessible.name: path.map(p => p.title).join(", ")
    onActiveFocusChanged: { if (activeFocus) { if (current < 0 || current >= path.length) current = path.length - 1; } else keyed = false; }
    onFocusChanged: if (focus) keyed = true
    onPathChanged: { current = Math.min(current, path.length - 1); peek = -1; }

    FontMetrics { id: metrics; font.family: Theme.fontFamily; font.pixelSize: root.m.font }
    readonly property var wide: { const f = metrics.font; return path.map(p => m.icon + m.gap + Math.ceil(metrics.advanceWidth(p.title)) + 10); }
    readonly property real slim: m.icon + 8
    readonly property real fullWidth: wide.reduce((a, b) => a + b, 0) + Math.max(0, path.length - 1) * arrowWidth
    /** For every part: 2 name and icon, 1 icon, 0 hidden behind "…" */
    readonly property var modes: {
        const n = path.length, modes = path.map(() => 2), room = width - pad * 2, open = focusedPart >= 0 ? focusedPart : peek;
        let need = fullWidth;
        for (let i = 1; i < n - 1 && need > room; i++) { modes[i] = 1; need -= wide[i] - slim; }
        // The room that is left goes back to short names
        for (let i = n - 2; i > 0; i--) if (modes[i] === 1 && need + wide[i] - slim <= room) { modes[i] = 2; need += wide[i] - slim; }
        if (need > room && n > 3) {
            need += slim + arrowWidth;
            for (let i = 1; i < n - 1 && need > room; i++) { modes[i] = 0; need -= slim + arrowWidth; }
        }
        if (need > room && n > 1) { modes[0] = 1; need -= wide[0] - slim; }
        if (n > 3 && need - wide[n - 1] + slim > room) { modes[0] = 0; need -= slim + arrowWidth; }
        // The part under the pointer shows its name and the last one shrinks, so nothing moves away from the pointer
        if (open >= 0 && open < n - 1 && modes[open] === 1) {
            let least = need - wide[n - 1] + wide[open];
            if (least > room && focusedPart > 0 && modes[0] === 2) { modes[0] = 1; least -= wide[0] - slim; }
            if (least <= room) modes[open] = 2;
        }
        return modes;
    }
    readonly property int hiddenCount: modes.filter(v => v === 0).length
    readonly property real rest: { let w = 0; for (let i = 0; i < path.length - 1; i++) if (modes[i]) w += (modes[i] === 2 ? wide[i] : slim) + arrowWidth; return w + (hiddenCount ? slim + arrowWidth : 0); }
    Keys.onPressed: event => {
        keyed = true;
        event.accepted = true;
        const next = (from, step) => { let i = from; while (i >= 0 && i < path.length && modes[i] === 0) i += step; return Math.max(0, Math.min(path.length - 1, i)); };
        if (event.key === Qt.Key_Left) current = next(current - 1, -1);
        else if (event.key === Qt.Key_Right) current = next(current + 1, 1);
        else if (event.key === Qt.Key_Home) current = 0;
        else if (event.key === Qt.Key_End) current = path.length - 1;
        else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) { if (!event.isAutoRepeat && current >= 0) activated(current); }
        else event.accepted = false;
    }
    SListMenu { id: menu; label: Theme.tr("Шлях") }
    function items(from: int, to: int, checked: int): var {
        const list = [];
        for (let i = to; i >= from; i--) { const at = i; list.push({ text: path[i].title, icon: path[i].icon ?? "folder", checked: checked >= 0 ? i === checked : undefined, action: () => root.activated(at) }); }
        return list;
    }

    Rectangle {
        anchors.fill: parent
        visible: root.pathStyle === "standard" && root.bordered
        radius: Theme.radius.small
        color: Theme.controlBg
        border.width: 1; border.color: Theme.controlBorder
    }
    Row {
        visible: root.pathStyle === "standard"
        x: root.pad
        height: parent.height
        Repeater {
            model: root.pathStyle === "standard" ? root.path.length : 0
            Row {
                id: part
                required property int index
                readonly property var item: root.path[index] ?? ({ title: "" })
                readonly property int mode: root.modes[index] ?? 2
                readonly property bool last: index === root.path.length - 1
                height: root.height
                Row { // "…" stands before the first shown part after the hidden ones
                    height: parent.height
                    visible: root.hiddenCount > 0 && part.index === 1
                    SControl {
                        id: dots
                        width: root.slim; height: parent.height
                        focusable: false
                        label: Theme.tr("Приховані частини шляху")
                        onClicked: menu.open(dots, root.items(root.modes[0] ? 1 : 0, root.modes[0] ? root.hiddenCount : root.hiddenCount - 1, -1), "below")
                        Rectangle { anchors.fill: parent; anchors.topMargin: 3; anchors.bottomMargin: 3; radius: Theme.radius.small; color: dots.down ? Theme.fillPressed : dots.hovered ? Theme.fill2 : "transparent" }
                        SIcon { anchors.centerIn: parent; name: "more_horiz"; size: root.m.icon; color: Theme.label2 }
                    }
                    SIcon { width: root.arrowWidth; anchors.verticalCenter: parent.verticalCenter; name: "chevron_right"; size: root.m.icon - 2; color: Theme.label3 }
                }
                SControl {
                    id: crumb
                    visible: part.mode > 0
                    height: parent.height
                    focusable: false
                    enabled: part.item.enabled !== false
                    // The last one takes the room that is left and elides
                    width: part.mode === 2 ? (part.last ? Math.max(root.slim, Math.min(root.wide[part.index] ?? 0, root.width - root.pad * 2 - root.rest)) : root.wide[part.index] ?? 0) : root.slim
                    Behavior on width { SSpring { response: 0.3 } }
                    clip: true
                    label: part.item.title
                    onHoveredChanged: if (hovered) root.peek = part.index; else if (root.peek === part.index) root.peek = -1
                    onClicked: { root.keyed = false; root.current = part.index; root.activated(part.index); }
                    Rectangle {
                        anchors.fill: parent; anchors.topMargin: 3; anchors.bottomMargin: 3
                        radius: Theme.radius.small
                        color: crumb.down ? Theme.fillPressed : crumb.hovered ? Theme.fill2 : "transparent"
                        border.width: root.focusedPart === part.index ? 2 : 0
                        border.color: Theme.focusRing
                    }
                    SIcon { id: glyph; x: 4; anchors.verticalCenter: parent.verticalCenter; name: part.item.icon ?? "folder"; size: root.m.icon; filled: true; color: part.item.tint ?? Theme.accent }
                    SText {
                        anchors.verticalCenter: parent.verticalCenter
                        x: glyph.x + glyph.width + root.m.gap
                        width: parent.width - x - 3
                        opacity: part.mode === 2 ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: Theme.duration(120) } }
                        text: part.item.title
                        elide: Text.ElideMiddle
                        font.pixelSize: root.m.font
                        level: part.last ? "primary" : "secondary"
                    }
                }
                SIcon { visible: !part.last && part.mode > 0; width: root.arrowWidth; anchors.verticalCenter: parent.verticalCenter; name: "chevron_right"; size: root.m.icon - 2; color: Theme.label3 }
            }
        }
    }
    SControl {
        id: pop
        readonly property var last: root.path[root.path.length - 1] ?? ({ title: "" })
        visible: root.pathStyle === "popUp"
        controlSize: root.controlSize
        width: root.width; height: root.height
        implicitHeight: m.height
        implicitWidth: m.padding + m.icon + m.gap + popText.implicitWidth + m.gap + m.icon + 8
        label: last.title
        role: Accessible.ComboBox
        onPressed: { if (menu.prepare(root.items(0, root.path.length - 1, root.path.length - 1))) menu.item.press(pop, "below"); }
        Keys.onDownPressed: menu.open(pop, root.items(0, root.path.length - 1, root.path.length - 1), "below")
        Rectangle {
            anchors.fill: parent
            radius: root.m.radius
            color: pop.down || menu.isOpen ? Theme.fillPressed : pop.hovered ? Theme.fillHover : Theme.fill
            border.width: Theme.increaseContrast ? 1 : 0; border.color: Theme.controlBorder
            SFocusRing { shown: pop.focusVisible }
        }
        SIcon { id: popIcon; x: root.m.padding - 2; anchors.verticalCenter: parent.verticalCenter; name: pop.last.icon ?? "folder"; size: root.m.icon; filled: true; color: Theme.accent }
        SText { id: popText; anchors.verticalCenter: parent.verticalCenter; x: popIcon.x + popIcon.width + root.m.gap; width: parent.width - x - root.m.icon - 10; text: pop.last.title; elide: Text.ElideMiddle; font.pixelSize: root.m.font; font.weight: 500 }
        SIcon { anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter } name: "unfold_more"; size: root.m.icon; weight: 600; color: Theme.label2 }
    }
}
