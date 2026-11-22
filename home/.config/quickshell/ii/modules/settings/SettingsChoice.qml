pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.modules.common.widgets
import qs.kit

/**
 * One of a few values: segments, or a menu when there are too many of them or no room for one line.
 * Only reports a value that differs from the current one.
 */
ContentSubsection {
    id: root
    property var options: [] // [{ displayName, value, icon? }]
    property var currentValue
    signal selected(var newValue)
    readonly property int current: options.findIndex(option => option.value == currentValue)

    // Counted here: segments report their width in small steps, and until the last one their labels are cut
    readonly property var m: Theme.metrics("regular")
    readonly property real segments: options.reduce((widest, option) => Math.max(widest, metrics.advanceWidth(option.displayName ?? "")
        + (option.icon ? m.icon + 2 + (option.displayName ? m.gap : 0) : 0)), metrics.font.pixelSize * 0) // Reading the font makes it follow the text size
    readonly property real segmentsWidth: (Math.ceil(segments) + 2 + m.padding * 2) * options.length + 4
    readonly property bool menu: options.length > 7 || (width > 0 && segmentsWidth + 16 > width) // Not a menu before the width is known: the layout would arrange everything twice
    FontMetrics { id: metrics; font.family: Theme.fontFamily; font.pixelSize: root.m.font; font.weight: 500 }

    Loader {
        readonly property real naturalWidth: root.menu ? 260 : root.segmentsWidth
        Layout.leftMargin: 8
        Layout.rightMargin: 8
        Layout.fillWidth: true
        Layout.minimumWidth: 0 // Or the segments would make the page wider instead of turning into a menu
        Layout.preferredWidth: naturalWidth
        Layout.maximumWidth: naturalWidth
        Layout.preferredHeight: root.m.height
        active: root.width > 0 // Before that it can't be known which one fits
        sourceComponent: root.menu ? popUp : segmented
    }
    Component {
        id: segmented
        SPicker {
            pickerStyle: "segmented"
            text: root.title
            labelsHidden: true
            options: root.options.map((option, index) => ({ text: option.displayName ?? "", icon: option.icon ?? "", tag: index }))
            selection: root.current
            onPicked: index => {
                root.selected(root.options[index].value);
                selection = Qt.binding(() => root.current);
            }
        }
    }
    Component {
        id: popUp
        SettingsMenu {
            choices: root.options
            current: root.current
            title: root.title
            onPicked: index => root.selected(root.options[index].value)
        }
    }
}
