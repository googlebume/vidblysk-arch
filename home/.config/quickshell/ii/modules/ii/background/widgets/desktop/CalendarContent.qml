pragma ComponentBehavior: Bound
import qs.services
import qs.kit
import qs.modules.common
import "../../../../../kit/SDateMath.js" as M
import QtQuick

/** Today, its week or its month. SCalendarGrid of the kit is for choosing: it has buttons, three pages of days and one size of them. */
WidgetContent {
    id: root
    readonly property var locale: Qt.locale(Translation.languageCode)
    readonly property int dayKey: M.key(DateTime.clock.date) // Changes once a day, the clock every minute
    readonly property date today: { dayKey; return new Date(); }
    readonly property int firstDay: ({ monday: 1, sunday: 0 })[options.firstDay] ?? locale.firstDayOfWeek % 7
    function capital(text: string): string { return text.replace(/^./, c => c.toUpperCase()); }

    readonly property color tint: options.color === "red" ? Theme.dangerFill : options.color === "mono" ? Theme.label : Theme.accent // dangerFill is deep enough for white text
    readonly property Item glassOn: options.glass ? root : null
    // What was chosen, as far as there is room for it
    readonly property real unit: Theme.textScale
    readonly property string view: {
        const month_ = width >= 124 * unit && height >= 124 * unit, week_ = width >= 124 * unit && height >= 42 * unit;
        if (options.view === "month" && month_) return "month";
        if ((options.view === "week" || options.view === "month") && week_) return "week";
        if (options.view) return "day";
        return month_ && height >= 210 * unit ? "month" : week_ && width >= 210 * unit ? "week" : "day";
    }
    fluid: true

    summary: today.toLocaleDateString(locale, "dddd, d MMMM yyyy")

    Loader {
        anchors.fill: parent
        sourceComponent: root.view === "month" ? month : root.view === "week" ? week : day
    }
    Component {
        id: day
        Item {
            id: sheet
            readonly property bool low: height < 110 * root.unit // Only the number, or beside it the names
            readonly property bool wide: low && width >= 110 * root.unit
            SText {
                id: weekday
                visible: !sheet.low
                width: parent.width
                text: root.capital(root.locale.standaloneDayName(root.today.getDay(), Locale.LongFormat))
                style: "title3"
                emphasized: true
                fontSizeMode: Text.HorizontalFit
                minimumPixelSize: 11
            }
            SText {
                id: number
                x: sheet.low && !sheet.wide ? (parent.width - width) / 2 : -3
                anchors.verticalCenter: parent.verticalCenter
                text: root.today.getDate()
                color: root.options.color === "mono" ? Theme.label : Theme.mix(root.tint, Theme.label, Theme.dark ? 0.35 : 0.3) // 4.5 : 1 also over a wallpaper
                font.pixelSize: Math.round(Math.min(64 * Theme.textScale, sheet.low ? sheet.height : sheet.height * 0.5, sheet.width * 0.8))
                font.letterSpacing: -2
                weight: 600
            }
            SText {
                visible: !sheet.low
                anchors.bottom: parent.bottom
                width: parent.width
                text: root.capital(root.locale.standaloneMonthName(root.today.getMonth(), Locale.LongFormat))
                style: "title3"
                color: root.secondary
                fontSizeMode: Text.HorizontalFit
                minimumPixelSize: 11
            }
            Column {
                visible: sheet.wide
                anchors { left: number.right; leftMargin: 10; right: parent.right; verticalCenter: parent.verticalCenter }
                SText { width: parent.width; text: weekday.text; emphasized: true; elide: Text.ElideRight }
                SText { width: parent.width; text: root.capital(root.locale.standaloneMonthName(root.today.getMonth(), Locale.LongFormat)); font.pixelSize: root.smallText; color: root.secondary; elide: Text.ElideRight }
            }
        }
    }
    Component {
        id: week
        Item {
            id: strip
            SText {
                id: heading
                visible: strip.height >= 96 * root.unit
                width: parent.width
                text: root.capital(root.today.toLocaleDateString(root.locale, strip.width < 200 * root.unit ? "ddd, d MMM" : "dddd, d MMMM"))
                style: "title2"
                emphasized: true
                elide: Text.ElideRight
            }
            WidgetMonth.Names { id: weekNames; locale: root.locale; firstDay: root.firstDay; color: root.secondary; textSize: root.smallText; y: heading.visible ? (heading.height + weekDays.y - height) / 2 : 0; cellWidth: strip.width / 7 }
            Row {
                id: weekDays
                y: heading.visible ? parent.height - height : weekNames.height + (parent.height - weekNames.height - height) / 2
                Repeater {
                    model: 7
                    WidgetMonth.Day {
                        required property int index
                        isToday: M.key(date) === root.dayKey
                        secondary: root.secondary
                        tint: root.tint
                        weekend: root.options.weekend
                        glassOn: root.glassOn
                        width: strip.width / 7
                        height: Math.min(Math.round(50 * Theme.textScale), strip.height - weekNames.height, Math.max(24 * root.unit, width + 6))
                        textSize: Math.min(Theme.textSize("title3"), width * 0.62)
                        inset: width < 32 ? 0 : 4
                        date: M.addDays(root.today, index - M.mod(root.today.getDay() - root.firstDay, 7))
                    }
                }
            }
        }
    }
    Component {
        id: month
        Item {
            id: page
            readonly property bool small: height < 210 * root.unit || width < 210 * root.unit
            SText {
                id: title
                width: parent.width
                text: `${root.capital(root.locale.standaloneMonthName(root.today.getMonth(), Locale.LongFormat))}${page.width < 170 * root.unit ? "" : ` ${root.today.getFullYear()}`}`
                font.pixelSize: page.small ? Theme.textSize("callout") : Theme.textSize("title2")
                emphasized: true
                elide: Text.ElideRight
            }
            WidgetMonth {
                anchors { top: title.bottom; topMargin: page.small ? 0 : Math.round(8 * Theme.textScale); bottom: parent.bottom; left: parent.left; right: parent.right }
                today: root.today
                firstDay: root.firstDay
                locale: root.locale
                secondary: root.secondary
                nameSize: page.width < 170 * root.unit ? 9 : root.smallText
                daySize: page.small ? Math.min(Theme.textSize("callout"), Math.max(10, page.width / 13)) : Math.min(Theme.textSize("title"), Math.max(Theme.textSize("title3"), Math.min(page.width / 20, page.height / 18)))
                tint: root.tint
                weekend: root.options.weekend
                glassOn: root.glassOn
            }
        }
    }
}
