import QtQuick
import "SDateMath.js" as M

/**
 * DatePicker("Дата", selection:, in: minimumDate...maximumDate, displayedComponents:)
 * datePickerStyle: automatic/stepperField, field, compact, graphical, wheel
 */
Item {
    id: root
    property string title
    property date selection: new Date()
    property string displayedComponents: "date" // date, hourAndMinute, both
    property string datePickerStyle: "automatic"
    property var minimumDate // undefined: no limit
    property var maximumDate
    property var locale: Qt.locale("uk_UA")
    property int hourCycle: 24 // 12 or 24
    property int minuteInterval: 1
    property string controlSize: "regular"
    property color tint: Theme.accent
    readonly property alias popup: popup
    property alias opaque: popup.opaque // Of the popup, over a window of glass
    readonly property alias view: body.item
    signal edited(date value)

    readonly property bool tall: datePickerStyle === "graphical" || datePickerStyle === "wheel"
    function put(value: date): void {
        const v = M.clamp(value, minimumDate, maximumDate);
        if (v.getTime() === selection.getTime()) return;
        Theme.write(root, "selection", v);
        edited(v);
    }
    opacity: enabled || (parent && !parent.enabled) ? 1 : Theme.disabledOpacity
    implicitWidth: column.implicitWidth
    implicitHeight: column.implicitHeight

    Grid {
        id: column
        columns: root.tall ? 1 : 2
        columnSpacing: 8
        rowSpacing: 8
        verticalItemAlignment: Grid.AlignVCenter
        SText { visible: root.title !== ""; text: root.title; font.pixelSize: Theme.metrics(root.controlSize).font; emphasized: root.tall }
        Loader { id: body; sourceComponent: root.datePickerStyle === "graphical" ? graphical : root.datePickerStyle === "wheel" ? wheel : field }
    }
    Component {
        id: field
        SDateField {
            readonly property bool compact: root.datePickerStyle === "compact"
            function openFor(kind: string, keyboard: bool): void {
                const time = kind === "hour" || kind === "minute" || kind === "period";
                if (popup.shown && popup.time === time) return popup.close();
                popup.time = time;
                popup.open();
                if (keyboard) popup.contentItem.forceActiveFocus(Qt.TabFocusReason);
            }
            selection: root.selection; displayedComponents: root.displayedComponents; locale: root.locale; hourCycle: root.hourCycle
            minuteInterval: root.minuteInterval; minimumDate: root.minimumDate; maximumDate: root.maximumDate
            controlSize: root.controlSize; tint: root.tint; label: root.title
            stepper: root.datePickerStyle === "automatic" || root.datePickerStyle === "stepperField"
            highlighted: popup.shown
            onPicked: value => root.put(value)
            onFieldPressed: kind => { if (compact) openFor(kind, false); }
            onPopupRequested: if (compact) openFor(currentKind, true)
        }
    }
    Component {
        id: calendar
        SCalendarGrid {
            property date before
            focus: true
            selected: [root.selection]; cursor: root.selection; locale: root.locale; tint: root.tint
            minimumDate: root.minimumDate; maximumDate: root.maximumDate
            label: root.title || Theme.tr("Календар")
            onBegan: day => { before = root.selection; root.put(M.withDay(root.selection, day)); }
            onMoved: day => root.put(M.withDay(root.selection, day))
            onCanceled: root.put(before)
            onCursorMoved: day => root.put(day)
            onActivated: popup.close()
        }
    }
    Component {
        id: clock
        Column {
            property alias face: face
            spacing: 10
            SDateClock {
                id: face
                focus: true
                selection: root.selection; locale: root.locale; tint: root.tint; minuteInterval: root.minuteInterval
                minimumDate: root.minimumDate; maximumDate: root.maximumDate
                onPicked: value => root.put(value)
            }
            SDateField { // Exact time by keyboard. In the popup the field is already outside
                visible: root.datePickerStyle === "graphical"
                anchors.horizontalCenter: parent.horizontalCenter
                displayedComponents: "hourAndMinute"; label: Theme.tr("Час")
                selection: root.selection; locale: root.locale; hourCycle: root.hourCycle; tint: root.tint; minuteInterval: root.minuteInterval
                minimumDate: root.minimumDate; maximumDate: root.maximumDate
                onPicked: value => root.put(value)
            }
        }
    }
    Component {
        id: graphical
        Row {
            property alias days: gridLoader.item
            property alias time: clockLoader.item
            spacing: 24
            Loader { id: gridLoader; active: root.displayedComponents !== "hourAndMinute"; visible: active; sourceComponent: calendar }
            Loader { id: clockLoader; active: root.displayedComponents !== "date"; visible: active; sourceComponent: clock }
        }
    }
    Component {
        id: wheel
        SDateWheel {
            selection: root.selection; displayedComponents: root.displayedComponents; locale: root.locale; hourCycle: root.hourCycle
            minuteInterval: root.minuteInterval; minimumDate: root.minimumDate; maximumDate: root.maximumDate
            onPicked: value => root.put(value)
        }
    }
    SDatePopup {
        id: popup
        property bool time: false
        source: body
        Loader { active: popup.visible; focus: true; sourceComponent: popup.time ? clock : calendar }
    }
}
