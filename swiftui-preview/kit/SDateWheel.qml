import QtQuick
import "SDateMath.js" as M

/** DatePicker().datePickerStyle(.wheel). displayedComponents "monthAndYear" is the month chooser of the calendar. */
Item {
    id: root
    property date selection: new Date()
    property string displayedComponents: "date" // date, hourAndMinute, both, monthAndYear
    property var locale: Qt.locale("uk_UA")
    property int hourCycle: 24
    property int minuteInterval: 1
    property var minimumDate
    property var maximumDate
    signal picked(date value)

    readonly property bool hasDate: displayedComponents !== "hourAndMinute"
    readonly property bool hasTime: displayedComponents === "hourAndMinute" || displayedComponents === "both"
    readonly property int firstYear: minimumDate ? minimumDate.getFullYear() : 1900
    readonly property int lastYear: maximumDate ? maximumDate.getFullYear() : 2100
    readonly property int year: selection.getFullYear()
    readonly property int month: selection.getMonth()
    readonly property real unit: Math.max(1, Theme.textScale)
    function put(v: var): void { picked(M.clamp(v, minimumDate, maximumDate)); }
    function allowed(v: var): bool { return M.dayAllowed(v, minimumDate, maximumDate); }

    implicitWidth: drums.implicitWidth
    implicitHeight: drums.implicitHeight
    Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: Math.round(28 * root.unit); radius: Theme.radius.control; color: Theme.fill }
    Row {
        id: drums
        SDateWheelColumn {
            visible: root.hasDate && root.displayedComponents !== "monthAndYear"
            label: Theme.tr("День"); wraps: true
            width: 44 * root.unit
            count: M.daysIn(root.year, root.month)
            index: root.selection.getDate() - 1
            textAt: i => String(i + 1)
            allowedAt: i => root.allowed(M.make(root.year, root.month, i + 1))
            onPicked: i => root.put(M.setField(root.selection, "day", i + 1, 24))
        }
        SDateWheelColumn {
            visible: root.hasDate
            label: Theme.tr("Місяць"); wraps: true
            width: 112 * root.unit
            count: 12
            index: root.month
            textAt: i => root.displayedComponents === "monthAndYear" ? root.locale.standaloneMonthName(i, Locale.LongFormat) : root.locale.monthName(i, Locale.LongFormat)
            allowedAt: i => M.monthAllowed(root.year * 12 + i, root.minimumDate, root.maximumDate)
            onPicked: i => root.put(M.setField(root.selection, "month", i + 1, 24))
        }
        SDateWheelColumn {
            visible: root.hasDate
            label: Theme.tr("Рік")
            width: 64 * root.unit
            count: root.lastYear - root.firstYear + 1
            index: root.year - root.firstYear
            textAt: i => String(root.firstYear + i)
            onPicked: i => root.put(M.setField(root.selection, "year", root.firstYear + i, 24))
        }
        SDateWheelColumn {
            visible: root.hasTime
            label: Theme.tr("Година"); wraps: true
            width: 48 * root.unit
            count: root.hourCycle === 12 ? 12 : 24
            index: root.hourCycle === 12 ? root.selection.getHours() % 12 : root.selection.getHours()
            textAt: i => root.hourCycle === 12 ? String(i || 12) : M.pad(i, 2)
            onPicked: i => root.put(M.setField(root.selection, "hour", root.hourCycle === 12 ? (i || 12) : i, root.hourCycle))
        }
        SDateWheelColumn {
            visible: root.hasTime
            label: Theme.tr("Хвилина"); wraps: true
            width: 48 * root.unit
            count: Math.floor(60 / root.minuteInterval)
            index: Math.floor(root.selection.getMinutes() / root.minuteInterval)
            textAt: i => M.pad(i * root.minuteInterval, 2)
            onPicked: i => root.put(M.setField(root.selection, "minute", i * root.minuteInterval, 24))
        }
        SDateWheelColumn {
            visible: root.hasTime && root.hourCycle === 12
            label: Theme.tr("Половина дня")
            width: 48 * root.unit
            count: 2
            index: root.selection.getHours() < 12 ? 0 : 1
            textAt: i => i ? root.locale.pmText : root.locale.amText
            onPicked: i => root.put(M.step(root.selection, "period", 1, 1))
        }
    }
}
