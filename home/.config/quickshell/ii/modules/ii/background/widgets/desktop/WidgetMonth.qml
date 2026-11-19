// Not bound: Names and Day are also made by CalendarContent.qml
import qs.kit
import "../../../../../kit/SDateMath.js" as M
import QtQuick

/** Days of one month with the names of the week days above. Fills its size. */
Item {
    id: root
    required property date today
    required property int firstDay // 0: Sunday
    required property var locale
    property color secondary: Theme.label2
    property color tint: Theme.accent // Of today
    property bool weekend: true // Paler
    property Item glassOn: null // The WidgetContent, for today in liquid glass
    property real nameSize: 11
    property real daySize: Theme.textSize("title3")
    readonly property int dayKey: M.key(today)
    readonly property int year: today.getFullYear()
    readonly property int month: today.getMonth()
    readonly property int lead: M.mod(M.make(year, month, 1).getDay() - firstDay, 7)
    readonly property int weeks: Math.ceil((lead + M.daysIn(year, month)) / 7)

    component Names: Row {
        id: names
        required property var locale
        required property int firstDay
        required property color color
        required property real textSize
        property real cellWidth
        Repeater {
            model: 7
            SText {
                required property int index
                width: names.cellWidth
                horizontalAlignment: Text.AlignHCenter
                text: names.locale.standaloneDayName((index + names.firstDay) % 7, Locale.ShortFormat).replace(/^./, c => c.toUpperCase())
                font.pixelSize: names.textSize
                weight: 600
                color: names.color
            }
        }
    }
    component Day: Item {
        id: cell
        required property date date
        required property bool isToday
        required property color secondary
        property color tint: Theme.accent
        property bool weekend: true
        property Item glassOn: null
        property real textSize: Theme.textSize("title3")
        property real inset: 4
        Loader {
            active: cell.isToday
            anchors.centerIn: parent
            width: Math.round(Math.min(cell.width, cell.height) - cell.inset)
            height: width
            sourceComponent: cell.glassOn?.backdrop && Theme.liquidGlass ? drop : disc
        }
        Component { id: disc; Rectangle { radius: width / 2; color: cell.tint } }
        Component {
            id: drop
            SLiquidTrack {
                backdrop: cell.glassOn.backdrop
                fraction: 1
                animateChanges: false
                paints: [cell.tint]
                WidgetVivid { widget: cell.glassOn; anchors.fill: parent }
            }
        }
        SText {
            anchors.centerIn: parent
            text: cell.date.getDate()
            style: "title3"
            font.pixelSize: cell.textSize
            emphasized: cell.isToday
            font.features: ({ tnum: 1 })
            color: cell.isToday ? Theme.onColor(cell.tint) : cell.weekend && cell.date.getDay() % 6 === 0 ? cell.secondary : Theme.label
        }
    }

    Names { id: heading; locale: root.locale; firstDay: root.firstDay; color: root.secondary; textSize: root.nameSize; cellWidth: root.width / 7 }
    Item {
        id: days
        anchors { top: heading.bottom; topMargin: root.daySize > 13 ? Math.round(4 * Theme.textScale) : 1; bottom: parent.bottom; left: parent.left; right: parent.right }
        Repeater {
            model: M.daysIn(root.year, root.month)
            Day {
                required property int index
                readonly property int place: root.lead + index
                width: days.width / 7
                height: days.height / root.weeks
                x: place % 7 * width
                y: Math.floor(place / 7) * height
                date: M.make(root.year, root.month, index + 1)
                isToday: M.key(date) === root.dayKey
                secondary: root.secondary
                tint: root.tint
                weekend: root.weekend
                glassOn: root.glassOn
                textSize: root.daySize
                inset: root.daySize > 13 ? 4 : 0
            }
        }
    }
}
