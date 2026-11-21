pragma ComponentBehavior: Bound
import qs.services
import qs.kit
import "../../../../kit/SDateMath.js" as M
import QtQuick

/**
 * A month over the whole width of the panel. SCalendarGrid of the kit has square days of one size, here the columns share the width.
 * Months slide and can be redirected on the way. Arrows: day and week. Page Up, Page Down, wheel: month, with Shift: year.
 * Home, End: ends of the month. T: today.
 */
FocusScope {
    id: root
    readonly property var locale: Qt.locale(Translation.languageCode)
    readonly property int firstDay: locale.firstDayOfWeek % 7
    readonly property int month: Math.round(glide.target) // Counted from year 0
    readonly property int todayKey: M.key(DateTime.clock.date)
    property date cursor: new Date() // Day of the keyboard
    property bool byKeyboard: false
    property bool choosingMonth: false

    readonly property real columnWidth: width / 7
    readonly property real pitch: width + 12
    readonly property real leastRow: Math.round(24 * Math.max(1, Theme.textScale))
    readonly property real rowHeight: Math.max(leastRow, Math.min(Math.max(30, columnWidth), Math.floor((height - days.y) / 6)))
    implicitWidth: leastRow * 7
    implicitHeight: days.y + leastRow * 6

    function show(index: int, settle: bool): void {
        const to = Math.max(12, Math.min(119999, index));
        if (to === glide.target && !settle) return;
        if (Math.abs(to - glide.value) > 2) glide.value = to - Math.sign(to - glide.value); // A far jump is one slide
        glide.go(to);
    }
    function walk(day: date): void {
        byKeyboard = true;
        cursor = day;
    }
    function titleOf(index: int): string {
        return locale.standaloneMonthName(M.mod(index, 12), Locale.LongFormat).replace(/^./, c => c.toUpperCase()) + " " + Math.floor(index / 12);
    }
    function toToday(): void { show(M.monthIndex(DateTime.clock.date), false); }
    onCursorChanged: show(M.monthIndex(cursor), false)
    Component.onCompleted: glide.set(M.monthIndex(cursor))

    Keys.onPressed: event => { // From the list of tabs and from the buttons, the days have their own keys
        const by = event.key === Qt.Key_PageDown ? 1 : event.key === Qt.Key_PageUp ? -1 : 0;
        if (!by || event.modifiers !== Qt.NoModifier) return;
        show(month + by, false);
        event.accepted = true;
    }
    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        property real turned: 0
        onWheel: event => {
            if (event.angleDelta.y === 0 || root.choosingMonth) return;
            turned = Math.sign(event.angleDelta.y) === Math.sign(turned) ? turned + event.angleDelta.y : event.angleDelta.y;
            if (Math.abs(turned) < 120) return; // A touchpad sends many small steps
            root.show(root.month - Math.sign(turned), false);
            turned = 0;
        }
    }
    SDateGlide { id: glide; response: 0.42; onJumped: appear.restart() }
    NumberAnimation { id: appear; target: view; property: "opacity"; from: 0; to: 1; duration: Theme.duration(200) }

    Item {
        id: header
        width: parent.width
        height: Math.round(28 * Math.max(1, Theme.textScale))
        SControl {
            id: heading
            x: -6
            width: Math.min(titleText.implicitWidth + chevron.width + 14, header.width + 6 - (steps.visible ? steps.width : 0))
            height: parent.height
            label: Translation.tr("%1, select a month and year").arg(titleText.text)
            role: Accessible.ButtonDropDown
            onClicked: root.choosingMonth = !root.choosingMonth
            plate: Rectangle {
                parent: heading
                anchors.fill: parent
                radius: Theme.radius.small
                color: heading.down ? Theme.fillPressed : heading.hovered ? Theme.fill2 : Qt.alpha(Theme.fill2, 0)
                SFocusRing { shown: heading.focusVisible; gap: -2 }
            }
            SText {
                id: titleText
                x: 6
                width: heading.width - chevron.width - 14
                anchors.verticalCenter: parent.verticalCenter
                text: root.titleOf(root.month)
                emphasized: true
                elide: Text.ElideRight
            }
            SIcon {
                id: chevron
                anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
                name: "chevron_right"
                color: Theme.accent
                weight: 600
                size: Theme.textSize("body") + 3
                rotation: root.choosingMonth ? 90 : 0
                Behavior on rotation { SSpring { response: 0.3 } }
            }
        }
        Row {
            id: steps
            anchors.right: parent.right
            visible: !root.choosingMonth
            StepButton { icon: "chevron_left"; label: Translation.tr("Previous month"); onTriggered: root.show(root.month - 1, false) }
            StepButton { icon: "fiber_manual_record"; controlSize: "mini"; label: Translation.tr("Today"); onTriggered: root.toToday() }
            StepButton { icon: "chevron_right"; label: Translation.tr("Next month"); onTriggered: root.show(root.month + 1, false) }
        }
    }
    component StepButton: SButton {
        width: header.height - 2
        height: header.height
        buttonStyle: "borderless"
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
                width: root.columnWidth
                horizontalAlignment: Text.AlignHCenter
                text: root.locale.standaloneDayName((index + root.firstDay) % 7, Locale.ShortFormat)
                style: "caption"
                emphasized: true
                level: "secondary"
            }
        }
    }

    Item {
        id: days
        y: week.y + week.height + 3
        width: parent.width
        height: root.rowHeight * 6
        focus: true
        activeFocusOnTab: !root.choosingMonth
        enabled: !root.choosingMonth
        opacity: root.choosingMonth ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: Theme.duration(140) } }
        onActiveFocusChanged: root.byKeyboard = activeFocus && !mouse.pressed
        Accessible.role: Accessible.Table
        Accessible.name: `${Translation.tr("Calendar")}, ${titleText.text}`
        Accessible.description: root.cursor.toLocaleDateString(root.locale, "dddd, d MMMM yyyy")
        Accessible.focusable: true
        Keys.onPressed: event => {
            const day = root.cursor, far = event.modifiers & Qt.ShiftModifier ? 12 : 1;
            if (event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier)) return;
            if (event.key === Qt.Key_Left) root.walk(M.addDays(day, -1));
            else if (event.key === Qt.Key_Right) root.walk(M.addDays(day, 1));
            else if (event.key === Qt.Key_Up) root.walk(M.addDays(day, -7));
            else if (event.key === Qt.Key_Down) root.walk(M.addDays(day, 7));
            else if (event.key === Qt.Key_PageUp) root.walk(M.addMonths(day, -far));
            else if (event.key === Qt.Key_PageDown) root.walk(M.addMonths(day, far));
            else if (event.key === Qt.Key_Home) root.walk(M.addDays(day, 1 - day.getDate()));
            else if (event.key === Qt.Key_End) root.walk(M.addDays(day, M.daysIn(day.getFullYear(), day.getMonth()) - day.getDate()));
            else if (event.key === Qt.Key_T || event.text.toLowerCase() === "е") { // The same key on both layouts
                root.walk(new Date());
                root.toToday();
            } else return;
            event.accepted = true;
        }

        Item {
            id: view
            anchors { fill: parent; margins: -6 } // Room for the focus ring, which the clip would cut
            clip: true
            Repeater {
                model: 3
                Item { // Three pages go round: a slide rebuilds only the page that comes in
                    id: sheet
                    required property int index
                    readonly property int base: Math.round(glide.value)
                    readonly property int shownMonth: base - 1 + M.mod(index - base, 3)
                    readonly property int year: Math.floor(shownMonth / 12)
                    readonly property int monthOfYear: shownMonth - year * 12
                    readonly property int lead: M.mod(M.make(year, monthOfYear, 1).getDay() - root.firstDay, 7)
                    x: 6 + (shownMonth - glide.value) * root.pitch
                    y: 6
                    visible: Math.abs(shownMonth - glide.value) < 1
                    Repeater {
                        model: 42
                        Item {
                            id: day
                            required property int index
                            readonly property date date: M.make(sheet.year, sheet.monthOfYear, 1 - sheet.lead + index)
                            readonly property int key: M.key(date)
                            readonly property bool outside: date.getMonth() !== sheet.monthOfYear
                            readonly property bool isToday: key === root.todayKey && !outside
                            readonly property bool hot: mouse.containsMouse && mouse.hoverKey === key
                            x: index % 7 * root.columnWidth
                            y: Math.floor(index / 7) * root.rowHeight
                            width: root.columnWidth
                            height: root.rowHeight
                            Accessible.role: Accessible.Cell
                            Accessible.name: date.toLocaleDateString(root.locale, "dddd, d MMMM yyyy")
                            Accessible.selected: isToday
                            Accessible.ignored: outside
                            Rectangle {
                                anchors.centerIn: parent
                                width: Math.min(day.width, day.height) - 2
                                height: width
                                radius: width / 2
                                color: day.isToday ? (day.hot && mouse.pressed ? Theme.mix(Theme.accent, Theme.dark ? "#ffffff" : "#000000", 0.2) : Theme.accent)
                                    : day.hot ? (mouse.pressed ? Theme.fillPressed : Theme.fill2) : "transparent"
                                SFocusRing { shown: root.byKeyboard && days.activeFocus && !day.outside && day.key === M.key(root.cursor); gap: 1 }
                            }
                            SText {
                                anchors.centerIn: parent
                                text: day.date.getDate()
                                emphasized: day.isToday
                                font.features: ({ tnum: 1 })
                                color: day.isToday ? Theme.onColor(Theme.accent) : day.outside ? Theme.label3 : Theme.label
                            }
                        }
                    }
                }
            }
        }
        MouseArea {
            id: mouse
            property int hoverKey: 0
            function dateAt(x: real, y: real): var { // Of the month on show. null: outside
                const column = Math.floor(x / root.columnWidth), row = Math.floor(y / root.rowHeight);
                if (column < 0 || column > 6 || row < 0 || row > 5) return null;
                const year = Math.floor(root.month / 12), month = root.month - year * 12;
                return M.make(year, month, 1 - M.mod(M.make(year, month, 1).getDay() - root.firstDay, 7) + row * 7 + column);
            }
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onPressed: event => { // A day of another month goes to that month
                const date = dateAt(event.x, event.y);
                days.forceActiveFocus(Qt.MouseFocusReason);
                root.byKeyboard = false;
                if (!date) return;
                hoverKey = M.key(date);
                root.cursor = date;
            }
            onPositionChanged: event => {
                const date = dateAt(event.x, event.y);
                hoverKey = date ? M.key(date) : 0;
            }
        }
        WheelHandler { // Two fingers sideways on a touchpad: the month follows them
            orientation: Qt.Horizontal
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: event => {
                if (event.pixelDelta.x === 0) return root.show(root.month - Math.sign(event.angleDelta.x), false);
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
            onTriggered: root.show(Math.round(glide.value + Math.max(-0.6, Math.min(0.6, speed * 0.2))), true)
        }
    }

    Loader { // Month and year on two drums
        anchors.horizontalCenter: days.horizontalCenter
        y: week.y + (days.height + week.height - height) / 2
        active: root.choosingMonth || opacity > 0
        opacity: root.choosingMonth ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.duration(140) } }
        sourceComponent: SDateWheel {
            displayedComponents: "monthAndYear"
            locale: root.locale
            selection: M.make(Math.floor(root.month / 12), M.mod(root.month, 12), 1)
            onPicked: value => root.show(M.monthIndex(value), false)
        }
    }
}
