import QtQuick
import "SDateMath.js" as M

/**
 * A month of days, the shared part of DatePicker and MultiDatePicker. Months slide and can be redirected on the way.
 * It only reports: the owner keeps `selected` (list of dates) and moves `cursor`.
 * Arrows: day and week. Page Up, Page Down: month, with Shift: year. Home, End: ends of the month. T: today. Space, Return: choose.
 */
FocusScope {
    id: root
    property var selected: []
    property date cursor: new Date()
    property var minimumDate
    property var maximumDate
    property var locale: Qt.locale("uk_UA")
    property color tint: Theme.accent
    property string label: Theme.tr("Календар")
    property date today: new Date()
    property bool choosingMonth: false
    signal began(date day) // Pointer down on a day
    signal moved(date day) // Dragged to another day
    signal ended
    signal canceled // Released outside: put back what was
    signal cursorMoved(date day) // Keyboard
    signal activated(date day) // Space, Return

    readonly property real cell: Math.round(30 * Math.max(1, Theme.textScale))
    readonly property real pitch: cell * 7 + 12
    readonly property int month: Math.round(glide.target) // Counted from year 0
    readonly property int firstDay: locale.firstDayOfWeek % 7
    readonly property var selectedKeys: { const s = {}; for (const d of selected) s[M.key(d)] = true; return s; }
    readonly property alias sliding: glide.moving
    property bool byKeyboard: false

    function show(index: int, settle: var): void {
        const to = Math.max(minimumDate ? M.monthIndex(minimumDate) : 12, Math.min(maximumDate ? M.monthIndex(maximumDate) : 119999, index));
        if (to === glide.target && !settle) return;
        if (Math.abs(to - glide.value) > 2) glide.value = to - Math.sign(to - glide.value); // A far jump is one slide
        glide.go(to);
    }
    function walk(day: var): void { byKeyboard = true; const d = M.clamp(day, minimumDate, maximumDate); cursorMoved(d); show(M.monthIndex(d)); }
    function titleOf(index: int): string { return locale.standaloneMonthName(M.mod(index, 12), Locale.LongFormat).replace(/^./, c => c.toUpperCase()) + " " + Math.floor(index / 12); }
    onCursorChanged: show(M.monthIndex(cursor))
    onVisibleChanged: if (visible) today = new Date()
    Component.onCompleted: glide.set(M.monthIndex(cursor))

    implicitWidth: cell * 7
    implicitHeight: days.y + days.height

    SDateGlide { id: glide; response: 0.42; onJumped: appear.restart() }
    NumberAnimation { id: appear; target: view; property: "opacity"; from: 0; to: 1; duration: Theme.duration(200) }

    Item {
        id: header
        width: parent.width
        height: Math.round(28 * Math.max(1, Theme.textScale))
        SControl {
            id: heading
            width: headingRow.width + 12
            height: parent.height
            x: -6
            label: titleText.text + Theme.tr(", вибрати місяць і рік")
            role: Accessible.ButtonDropDown
            onClicked: root.choosingMonth = !root.choosingMonth
            Rectangle { anchors.fill: parent; radius: Theme.radius.small; color: heading.down ? Theme.fillPressed : heading.hovered ? Theme.fill2 : "transparent"; SFocusRing { shown: heading.focusVisible; gap: -2 } }
            Row {
                id: headingRow
                x: 6
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2
                SText { id: titleText; text: root.titleOf(root.month); emphasized: true }
                SIcon {
                    name: "chevron_right"; color: root.tint; weight: 600
                    size: Theme.textSize("body") + 3
                    rotation: root.choosingMonth ? 90 : 0
                    Behavior on rotation { SSpring { response: 0.3 } }
                }
            }
        }
        Row {
            anchors.right: parent.right
            visible: !root.choosingMonth
            Repeater {
                model: [["chevron_left", Theme.tr("Попередній місяць"), -1], ["fiber_manual_record", Theme.tr("Сьогодні"), 0], ["chevron_right", Theme.tr("Наступний місяць"), 1]]
                SButton {
                    required property var modelData
                    readonly property int by: modelData[2]
                    width: header.height - 2; height: header.height
                    buttonStyle: "borderless"
                    controlSize: by ? "regular" : "mini"
                    icon: modelData[0]; label: modelData[1]
                    enabled: M.monthAllowed(by ? root.month + by : M.monthIndex(root.today), root.minimumDate, root.maximumDate)
                    onTriggered: root.show(by ? root.month + by : M.monthIndex(root.today))
                }
            }
        }
    }
    Row {
        id: week
        y: header.height + 2
        opacity: root.choosingMonth ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: Theme.duration(140) } }
        Repeater {
            model: 7
            SText {
                required property int index
                width: root.cell
                horizontalAlignment: Text.AlignHCenter
                text: root.locale.standaloneDayName((index + root.firstDay) % 7, Locale.ShortFormat)
                style: "caption"; emphasized: true; level: "secondary"
            }
        }
    }
    Item {
        id: days
        y: week.y + week.height + 3
        width: root.cell * 7
        height: root.cell * 6
        focus: true
        activeFocusOnTab: root.enabled && !root.choosingMonth
        enabled: !root.choosingMonth
        opacity: root.choosingMonth ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: Theme.duration(140) } }
        onActiveFocusChanged: root.byKeyboard = activeFocus && !mouse.pressed
        Accessible.role: Accessible.Table
        Accessible.name: root.label + ", " + titleText.text
        Accessible.description: root.cursor.toLocaleDateString(root.locale, "dddd, d MMMM yyyy")
        Accessible.focusable: true
        Keys.onPressed: event => {
            const c = root.cursor, far = event.modifiers & Qt.ShiftModifier ? 12 : 1;
            if (event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier)) return;
            if (event.key === Qt.Key_Left) root.walk(M.addDays(c, -1));
            else if (event.key === Qt.Key_Right) root.walk(M.addDays(c, 1));
            else if (event.key === Qt.Key_Up) root.walk(M.addDays(c, -7));
            else if (event.key === Qt.Key_Down) root.walk(M.addDays(c, 7));
            else if (event.key === Qt.Key_PageUp) root.walk(M.addMonths(c, -far));
            else if (event.key === Qt.Key_PageDown) root.walk(M.addMonths(c, far));
            else if (event.key === Qt.Key_Home) root.walk(M.addDays(c, 1 - c.getDate()));
            else if (event.key === Qt.Key_End) root.walk(M.addDays(c, M.daysIn(c.getFullYear(), c.getMonth()) - c.getDate()));
            else if (event.key === Qt.Key_T || event.text.toLowerCase() === "е") root.walk(M.withDay(c, root.today)); // The same key on both layouts
            else if (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) { if (!event.isAutoRepeat) root.activated(c); }
            else return;
            event.accepted = true;
        }
        Item {
            id: view
            x: -6; y: -6 // Room for the focus ring, which the clip would cut
            width: parent.width + 12; height: parent.height + 12
            clip: true
            Repeater {
                model: 3
                Item { // Three pages go round: a slide rebuilds only the page that comes in
                    id: sheet
                    required property int index
                    readonly property int base: Math.round(glide.value)
                    readonly property int k: base - 1 + M.mod(index - base, 3)
                    readonly property int year: Math.floor(k / 12)
                    readonly property int monthOfYear: k - year * 12
                    readonly property int lead: M.mod(M.make(year, monthOfYear, 1).getDay() - root.firstDay, 7)
                    x: 6 + (k - glide.value) * root.pitch
                    y: 6
                    visible: Math.abs(k - glide.value) < 1
                    Repeater {
                        model: 42
                        Item {
                            id: day
                            required property int index
                            readonly property var date: M.make(sheet.year, sheet.monthOfYear, 1 - sheet.lead + index)
                            readonly property int key: M.key(date)
                            readonly property bool outside: date.getMonth() !== sheet.monthOfYear
                            readonly property bool allowed: M.dayAllowed(date, root.minimumDate, root.maximumDate)
                            readonly property bool chosen: root.selectedKeys[key] === true && !outside
                            readonly property bool isToday: key === M.key(root.today)
                            readonly property bool hot: allowed && mouse.hoverKey === key && root.enabled
                            x: index % 7 * root.cell; y: Math.floor(index / 7) * root.cell
                            width: root.cell; height: root.cell
                            Accessible.role: Accessible.Cell
                            Accessible.name: date.toLocaleDateString(root.locale, "dddd, d MMMM yyyy") + (isToday ? Theme.tr(", сьогодні") : "")
                            Accessible.selectable: allowed
                            Accessible.selected: chosen
                            Accessible.ignored: outside
                            Accessible.onPressAction: if (allowed) { root.began(date); root.ended(); }
                            Rectangle {
                                anchors.fill: parent; anchors.margins: 1
                                radius: width / 2
                                color: day.chosen ? (day.hot && mouse.pressed ? Theme.mix(root.tint, Theme.dark ? "#ffffff" : "#000000", 0.2) : root.tint)
                                    : day.hot ? (mouse.pressed ? Theme.fillPressed : Theme.fill2) : "transparent"
                                border.width: Theme.increaseContrast && day.isToday && !day.chosen ? 1.5 : 0
                                border.color: root.tint
                                SFocusRing { shown: root.byKeyboard && days.activeFocus && !day.outside && day.key === M.key(root.cursor); gap: 1 }
                            }
                            SText {
                                anchors.centerIn: parent
                                text: day.date.getDate()
                                emphasized: day.chosen || day.isToday
                                font.features: ({ tnum: 1 })
                                font.strikeout: !day.allowed && !day.outside && Theme.increaseContrast
                                color: day.chosen ? Theme.onColor(root.tint) : !day.allowed ? Theme.label4 : day.outside ? Theme.label3 : day.isToday ? root.tint : Theme.label
                            }
                        }
                    }
                }
            }
        }
        MouseArea {
            id: mouse
            property int hoverKey: 0
            property bool can: true // The day under the pointer
            cursorShape: hoverKey === 0 ? Qt.ArrowCursor : can ? Qt.PointingHandCursor : Qt.ForbiddenCursor
            property int lastKey: 0
            function dateAt(x: real, y: real): var {
                const px = x + glide.value * root.pitch, k = Math.floor((px + 6) / root.pitch), col = Math.floor((px - k * root.pitch) / root.cell), row = Math.floor(y / root.cell);
                if (x < 0 || y < 0 || x >= width || y >= height || col < 0 || col > 6) return null;
                const y0 = Math.floor(k / 12), m0 = k - y0 * 12;
                return M.make(y0, m0, 1 - M.mod(M.make(y0, m0, 1).getDay() - root.firstDay, 7) + row * 7 + col);
            }
            anchors.fill: parent
            hoverEnabled: true
            preventStealing: true
            onExited: hoverKey = 0
            onPressed: event => {
                const d = dateAt(event.x, event.y);
                days.forceActiveFocus(Qt.MouseFocusReason);
                root.byKeyboard = false;
                lastKey = 0;
                if (!d || !M.dayAllowed(d, root.minimumDate, root.maximumDate)) return;
                lastKey = hoverKey = M.key(d);
                root.began(d);
            }
            onPositionChanged: event => {
                const d = dateAt(event.x, event.y);
                hoverKey = d ? M.key(d) : 0;
                can = d !== null && M.dayAllowed(d, root.minimumDate, root.maximumDate);
                // A day of the next month starts a slide: the page moves under a still pointer
                if (!pressed || !lastKey || !d || hoverKey === lastKey || glide.moving || !M.dayAllowed(d, root.minimumDate, root.maximumDate)) return;
                lastKey = hoverKey;
                root.moved(d);
            }
            onReleased: event => { if (lastKey) (event.x < -12 || event.y < -12 || event.x > width + 12 || event.y > height + 12) ? root.canceled() : root.ended(); lastKey = 0; }
            onCanceled: { if (lastKey) root.canceled(); lastKey = 0; }
        }
        WheelHandler { // Two fingers sideways on a touchpad: the month follows them
            orientation: Qt.Horizontal
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: event => {
                if (event.pixelDelta.x === 0) return root.show(root.month - Math.sign(event.angleDelta.x));
                const at = glide.value - event.pixelDelta.x / root.pitch;
                glide.grab();
                glide.value = at;
                swipe.speed = -event.pixelDelta.x / root.pitch * 60;
                swipe.restart();
            }
        }
        Timer {
            id: swipe
            property real speed: 0
            interval: 70
            onTriggered: {
                root.show(Math.round(glide.value + Math.max(-0.6, Math.min(0.6, speed * 0.2))), true);
            }
        }
    }
    Loader { // Month and year on two drums
        id: chooser
        anchors.horizontalCenter: days.horizontalCenter
        y: week.y + (days.height + week.height - height) / 2
        active: root.choosingMonth || opacity > 0
        opacity: root.choosingMonth ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.duration(140) } }
        sourceComponent: SDateWheel {
            displayedComponents: "monthAndYear"
            locale: root.locale
            minimumDate: root.minimumDate
            maximumDate: root.maximumDate
            selection: M.make(Math.floor(root.month / 12), M.mod(root.month, 12), 1)
            onPicked: value => root.show(M.monthIndex(value))
        }
    }
    SForbiddenArea {}
}
