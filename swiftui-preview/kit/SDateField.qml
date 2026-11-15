import QtQuick
import "SDateMath.js" as M

/**
 * The textual part of DatePicker: fields of a date, one of them is active.
 * Left, Right, Tab and the separator move between fields, Up and Down change, digits type, Escape drops what is typed.
 */
Item {
    id: root
    property date selection: new Date()
    property string displayedComponents: "date" // date, hourAndMinute, both
    property var locale: Qt.locale("uk_UA")
    property int hourCycle: 24
    property int minuteInterval: 1
    property var minimumDate
    property var maximumDate
    property string controlSize: "regular"
    property color tint: Theme.accent
    property bool stepper: false
    property bool highlighted: false // The popup of the compact style is open
    property string label
    property string typed: ""
    property int current: 0
    signal picked(date value)
    signal fieldPressed(string kind)
    signal popupRequested

    readonly property var m: Theme.metrics(controlSize)
    readonly property var kindNames: ({ day: Theme.tr("день"), month: Theme.tr("місяць"), year: Theme.tr("рік"), hour: Theme.tr("година"), minute: Theme.tr("хвилина"), period: Theme.tr("половина дня") })
    readonly property var parts: {
        const o = M.order(locale.dateFormat(Locale.ShortFormat)), list = [];
        const text = t => list.push({ kind: "", text: t });
        if (displayedComponents !== "hourAndMinute")
            o.fields.forEach((f, i) => { if (i) text(o.separator); list.push({ kind: f, text: "" }); });
        if (displayedComponents === "both") text(",  ");
        if (displayedComponents !== "date") {
            list.push({ kind: "hour", text: "" }); text(":"); list.push({ kind: "minute", text: "" });
            if (hourCycle === 12) { text(" "); list.push({ kind: "period", text: "" }); }
        }
        return list;
    }
    readonly property string currentKind: parts[current]?.kind ?? ""
    readonly property string spoken: {
        const d = selection, date = d.toLocaleDateString(locale, "d MMMM yyyy"), time = d.toLocaleTimeString(locale, hourCycle === 12 ? "h:mm AP" : "HH:mm");
        return displayedComponents === "date" ? date : displayedComponents === "both" ? date + ", " + time : time;
    }
    onPartsChanged: { typed = ""; current = 0; }
    onSelectionChanged: typed = ""

    function valueText(kind: string): string {
        const d = selection, h = d.getHours();
        return kind === "day" ? M.pad(d.getDate(), 2) : kind === "month" ? M.pad(d.getMonth() + 1, 2) : kind === "year" ? M.pad(d.getFullYear(), 4)
            : kind === "hour" ? M.pad(hourCycle === 12 ? (h + 11) % 12 + 1 : h, 2) : kind === "minute" ? M.pad(d.getMinutes(), 2) : h < 12 ? locale.amText : locale.pmText;
    }
    function put(value: var): void {
        const v = M.clamp(value, minimumDate, maximumDate);
        if (v.getTime() !== selection.getTime()) picked(v);
    }
    function commit(): void {
        if (typed === "") return;
        let n = Number(typed);
        if (currentKind === "year" && typed.length <= 2) n += 2000;
        typed = "";
        const v = M.setField(selection, currentKind, n, hourCycle);
        if (v) put(v);
    }
    function type(digit: string): void {
        const l = M.limits(currentKind, hourCycle);
        if (!l) return;
        if (Number(typed + digit) > l[1]) typed = "";
        const next = typed + digit;
        typed = next;
        // Nothing more can follow: take it at once
        if (next.length === String(l[1]).length || Number(next) * 10 > l[1]) commit();
    }
    function stepped(by: int): var { return M.clamp(M.step(selection, currentKind, by, minuteInterval), minimumDate, maximumDate); }
    function step(by: int): void { commit(); put(stepped(by)); }
    function move(by: int): bool {
        commit();
        for (let i = current + by; i >= 0 && i < parts.length; i += by) if (parts[i].kind) { current = i; return true; }
        return false;
    }

    activeFocusOnTab: enabled
    opacity: enabled || (parent && !parent.enabled) ? 1 : Theme.disabledOpacity
    implicitHeight: m.height
    implicitWidth: plate.width + (stepper ? arrows.width + 4 : 0)
    onActiveFocusChanged: activeFocus ? (mouse.pressed ? 0 : current = 0) : commit()
    Accessible.role: Accessible.SpinBox
    Accessible.name: label || Theme.tr("Дата")
    Accessible.description: spoken + ", " + (kindNames[currentKind] ?? "")
    Accessible.focusable: true
    Accessible.onIncreaseAction: step(1)
    Accessible.onDecreaseAction: step(-1)

    Keys.onPressed: event => {
        const plain = !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier));
        event.accepted = true;
        if (event.key === Qt.Key_Down && event.modifiers & Qt.AltModifier || event.key === Qt.Key_F4 || event.key === Qt.Key_Space) { commit(); popupRequested(); }
        else if (!plain) event.accepted = false;
        else if (event.key === Qt.Key_Up) step(1);
        else if (event.key === Qt.Key_Down) step(-1);
        else if (event.key === Qt.Key_Right) move(1);
        else if (event.key === Qt.Key_Left) move(-1);
        else if (event.key === Qt.Key_Tab) event.accepted = move(1);
        else if (event.key === Qt.Key_Backtab) event.accepted = move(-1);
        else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) commit();
        else if (event.key === Qt.Key_Escape && typed !== "") typed = "";
        else if (event.key === Qt.Key_Escape && highlighted) popupRequested();
        else if (event.key === Qt.Key_Backspace && typed !== "") typed = typed.slice(0, -1);
        else if (/^[0-9]$/.test(event.text)) type(event.text);
        else if (/^[.,:\/\-]$/.test(event.text)) move(1);
        else if (currentKind === "period" && event.text !== "" && /^[apдп]$/i.test(event.text)) {
            const pm = /[pп]/i.test(event.text);
            if (pm !== selection.getHours() >= 12) step(1);
        } else event.accepted = false;
    }

    Rectangle {
        id: plate
        width: row.width + root.m.padding * 2 - 4
        height: root.height
        radius: Math.min(root.m.radius, height / 2)
        color: Theme.controlBg
        border.width: 1
        border.color: root.highlighted ? root.tint : mouse.containsMouse && root.enabled ? Theme.track : Theme.controlBorder
        Behavior on border.color { SFade {} }
        SFocusRing { shown: root.activeFocus; gap: -2 }
        Row {
            id: row
            anchors.centerIn: parent
            z: 1
            Repeater {
                id: cells
                model: root.parts
                Rectangle {
                    id: cell
                    required property var modelData
                    required property int index
                    readonly property bool editable: modelData.kind !== ""
                    readonly property bool active: editable && root.activeFocus && root.current === index
                    width: editable ? sizer.implicitWidth + 4 : sizer.implicitWidth
                    height: sizer.implicitHeight + 2
                    radius: 4
                    color: active && !flow.flowing ? root.tint : "transparent"
                    SText { // Holds the width while digits are typed
                        id: sizer
                        visible: false
                        text: cell.editable ? (cell.modelData.kind === "period" ? root.valueText("period") : cell.modelData.kind === "year" ? "0000" : "00") : cell.modelData.text
                        font.pixelSize: root.m.font
                        font.features: ({ tnum: 1 })
                    }
                    SText {
                        anchors.verticalCenter: parent.verticalCenter
                        x: cell.editable ? parent.width - width - 2 : 0
                        text: !cell.editable ? cell.modelData.text : cell.active && root.typed !== "" ? root.typed : root.valueText(cell.modelData.kind)
                        color: cell.active ? Theme.onColor(root.tint) : cell.editable ? Theme.label : Theme.label2
                        font.pixelSize: root.m.font
                        font.features: ({ tnum: 1 })
                    }
                }
            }
        }
        SFlowSelection { id: flow; pace: 1.4; corner: 4; color: root.tint }
        property int last: -1
        readonly property int lit: root.activeFocus ? root.current : -1
        onLitChanged: { // From the day to the month and on
            const from = cells.itemAt(last), at = c => Qt.rect(row.x + c.x, row.y + c.y, c.width, c.height);
            last = lit;
            if (!from || !cells.itemAt(lit)) return flow.stop();
            flow.go(at(from), () => { const c = cells.itemAt(plate.lit); return c ? at(c) : null; });
        }
        MouseArea {
            id: mouse
            cursorShape: Qt.IBeamCursor
            anchors.fill: parent
            hoverEnabled: true
            onPressed: event => {
                root.commit();
                let best = root.current, near = 1e9;
                for (let i = 0; i < cells.count; i++) {
                    const c = cells.itemAt(i), away = Math.abs(event.x - row.x - c.x - c.width / 2);
                    if (c.editable && away < near) { near = away; best = i; }
                }
                root.current = best;
                root.forceActiveFocus(Qt.MouseFocusReason);
                root.fieldPressed(root.currentKind);
            }
        }
    }
    SHull { id: arrowBed; visible: root.stepper; x: arrows.x; width: arrows.width; height: root.height; radius: 6; color: Theme.fill }
    Column {
        id: arrows
        visible: root.stepper
        x: plate.width + 4
        width: Math.round(root.height * 0.62)
        Repeater {
            model: [1, -1]
            SControl {
                id: arrow
                required property int modelData
                property bool fired: false
                readonly property bool useful: root.stepped(modelData).getTime() !== root.selection.getTime()
                width: arrows.width
                height: root.height / 2
                focusable: false
                enabled: useful
                label: modelData > 0 ? Theme.tr("Більше") : Theme.tr("Менше")
                onPressed: { fired = false; if (!root.activeFocus) { const keep = root.current; root.forceActiveFocus(Qt.MouseFocusReason); root.current = keep; } }
                onClicked: if (!fired) root.step(modelData)
                Timer { interval: arrow.fired ? 70 : 400; repeat: true; running: arrow.down; onTriggered: { arrow.fired = true; root.step(arrow.modelData); } }
                plate: bed
                hull: arrowBed
                Rectangle {
                    id: bed
                    anchors.fill: parent
                    radius: 6
                    color: arrow.down ? Theme.fillPressed : arrow.hovered ? Theme.fill : "transparent"
                }
                SIcon { anchors.centerIn: parent; name: arrow.modelData > 0 ? "keyboard_arrow_up" : "keyboard_arrow_down"; size: Math.min(parent.width, parent.height) }
            }
        }
    }
    SForbiddenArea {}
}
