import QtQuick
import "SDateMath.js" as M

/** MultiDatePicker("Дати", selection:, in:). A click toggles a day, a drag paints several with the same action. */
Item {
    id: root
    SKeep { id: kept; of: root; name: "selection"; root.selection: kept.next }
    property string title
    property var selection: [] // Dates at the start of a day, in order
    property var minimumDate
    property var maximumDate
    property var locale: Qt.locale("uk_UA")
    property color tint: Theme.accent
    readonly property alias grid: grid
    signal edited(var days)

    function has(day: date): bool { return selection.some(d => M.key(d) === M.key(day)); }
    function set(day: date, chosen: bool): void {
        if (has(day) === chosen || !M.dayAllowed(day, minimumDate, maximumDate)) return;
        const rest = selection.filter(d => M.key(d) !== M.key(day));
        kept.take((chosen ? rest.concat([M.withDay(new Date(2000, 0, 1), day)]) : rest).sort((a, b) => a - b), () => edited(selection));
    }
    opacity: enabled || (parent && !parent.enabled) ? 1 : Theme.disabledOpacity
    implicitWidth: column.implicitWidth
    implicitHeight: column.implicitHeight
    Column {
        id: column
        spacing: 8
        SText { visible: root.title !== ""; text: root.title; emphasized: true }
        SCalendarGrid {
            id: grid
            property bool adding: true
            property var before: []
            selected: root.selection; locale: root.locale; tint: root.tint; label: root.title || Theme.tr("Дати")
            minimumDate: root.minimumDate; maximumDate: root.maximumDate
            onBegan: day => { before = root.selection; adding = !root.has(day); cursor = day; root.set(day, adding); }
            onMoved: day => { cursor = day; root.set(day, adding); }
            onCanceled: kept.take(before, () => root.edited(before))
            onCursorMoved: day => cursor = day
            onActivated: day => root.set(day, !root.has(day))
        }
    }
}
