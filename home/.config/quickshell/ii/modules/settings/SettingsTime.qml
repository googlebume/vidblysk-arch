import QtQuick
import QtQuick.Layouts
import qs.kit
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import "../common/widgets/dim.js" as Dim

/**
 * A time of the day, "HH:mm". Digits and arrows change the active part, a click opens the clock face.
 * Only a real time can be chosen, so there is no error to show. Shown in the format of the clock of the shell.
 */
RowLayout {
    id: root
    property bool shown: true // Opens and closes smoothly, unlike `visible`
    readonly property Reveal reveal: Reveal { row: root; shown: root.shown }
    property string title
    property string value
    signal edited(string newValue)
    Layout.fillWidth: true
    Layout.leftMargin: 8
    spacing: 10
    opacity: Dim.opacity(this, Theme.disabledOpacity)

    function show(): void { // Not a binding: the picker assigns `selection` itself
        const [, hours, minutes] = value.match(/^(\d{1,2}):(\d{2})$/) ?? [0, 0, 0];
        picker.selection = new Date(2000, 0, 1, hours, minutes); // A day without a change of the clocks
    }
    onValueChanged: show()
    Component.onCompleted: show()

    StyledText {
        Layout.fillWidth: true
        wrapMode: Text.WordWrap
        text: root.title
        color: Appearance.colors.colOnSecondaryContainer
    }
    SDatePicker {
        id: picker
        displayedComponents: "hourAndMinute"
        datePickerStyle: "compact"
        locale: Qt.locale(Translation.languageCode)
        hourCycle: /ap/i.test(Config.options.time.format) ? 12 : 24
        Accessible.name: root.title
        onEdited: time => root.edited(Qt.formatTime(time, "HH:mm"))
    }
}
