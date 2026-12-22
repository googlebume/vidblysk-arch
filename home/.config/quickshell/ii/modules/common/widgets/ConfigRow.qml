import QtQuick
import QtQuick.Layouts
import qs.modules.common

// Side by side; in the Apple design one setting per line, like the grouped forms of macOS
GridLayout {
    id: root
    property bool uniform: false
    property bool stacked: Appearance.apple
    property real spacing: stacked ? 14 : 4
    readonly property Item formContent: stacked ? root : null // See ContentSection
    columns: stacked ? 1 : -1
    rowSpacing: spacing
    columnSpacing: spacing
    uniformCellWidths: uniform
}
