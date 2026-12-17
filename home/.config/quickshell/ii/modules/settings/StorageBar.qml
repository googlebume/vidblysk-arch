pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.kit

/**
 * One bar for the whole disk, and under it the names and sizes of its parts: the color alone tells nothing.
 */
ColumnLayout {
    id: root
    property var parts: [] // [{ name, size, color }], the last one is the free space
    readonly property real whole: Math.max(1, parts.reduce((sum, part) => sum + part.size, 0))
    function share(part: var): string {
        const percent = part.size / whole * 100;
        return percent > 0 && percent < 1 ? Translation.tr("less than 1%") : `${Math.round(percent)}%`;
    }
    Layout.fillWidth: true
    Layout.leftMargin: 8
    Layout.rightMargin: 8
    spacing: 12

    Item {
        id: bar
        readonly property bool glassy: Theme.liquidGlass
        readonly property real gap: glassy ? 3 : 2 // The glass blurs a little
        readonly property var shown: root.parts.filter(part => part.size > 0)
        function least(index: int): real { return !glassy ? 3 : index === 0 ? 18 : 6; } // A small part is still there, also in the round end of the tube
        readonly property real room: width - gap * Math.max(0, shown.length - 1)
        readonly property var widths: {
            const small = shown.map((part, i) => part.size / root.whole * room < least(i)), sum = list => list.reduce((all, size) => all + size, 0);
            const rest = room - sum(shown.map((part, i) => small[i] ? least(i) : 0)), large = sum(shown.map((part, i) => small[i] ? 0 : part.size));
            return shown.map((part, i) => small[i] ? least(i) : part.size / Math.max(1, large) * rest);
        }
        readonly property bool hasFree: shown.length > 0 && shown[shown.length - 1] === root.parts[root.parts.length - 1]
        readonly property int filled: shown.length - (hasFree ? 1 : 0)
        function start(index: int): real { return widths.slice(0, index).reduce((sum, width) => sum + width + gap, 0); }
        Layout.fillWidth: true
        implicitHeight: glassy ? 24 : 16
        Accessible.role: Accessible.Graphic
        Accessible.name: Translation.tr("Use of the disk")
        Accessible.description: root.parts.map(part => `${part.name}: ${Storage.size(part.size)}, ${root.share(part)}`).join("; ")

        Item { // The flat bar. With liquid glass it is not shown itself: it is the picture in the tube
            id: picture
            readonly property real pad: bar.glassy ? 20 : 0 // The glass looks a little past its own edge
            visible: !bar.glassy
            x: -pad
            y: -pad
            width: bar.width + pad * 2
            height: bar.height + pad * 2
            // What only one of the two looks has is transparent in the other: `visible` changed in a hidden item does not reach its picture
            Rectangle {
                z: -100
                anchors.fill: parent
                color: !bar.glassy ? "transparent" : Theme.overPicture(Theme.track)
            }
            Repeater {
                model: bar.shown.length // Not the parts themselves: they are new after every event, and the widths would not move
                Item {
                    id: segment
                    required property int index
                    readonly property bool first: index === 0
                    readonly property bool last: index === bar.shown.length - 1
                    readonly property bool end: index === bar.filled - 1 // Of the liquid
                    readonly property real rounded: Math.min(bar.height / 2, width)
                    // In glass a part goes on under the one before it and ends at a slant: at a straight edge one would not see how the glass bends
                    readonly property real under: bar.glassy ? bar.height : 0
                    readonly property real lean: bar.glassy && !end ? -0.5 : 0
                    z: -index
                    x: picture.pad + bar.start(index) - under
                    y: picture.pad
                    width: (bar.widths[index] ?? 0) + under - (bar.glassy && end ? 4 : 0) // The end of the liquid is magnified
                    height: bar.height
                    transform: Matrix4x4 { matrix: Qt.matrix4x4(1, segment.lean, 0, -segment.lean * bar.height / 2, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }
                    Behavior on width { SSpring { epsilon: 0.1 } }
                    Behavior on x { SSpring { epsilon: 0.1 } }
                    Rectangle { // The gap
                        width: parent.width + bar.gap
                        height: parent.height
                        antialiasing: true
                        color: bar.glassy && segment.index < bar.filled - 1 ? Theme.overPicture(Theme.track) : "transparent"
                    }
                    Rectangle {
                        anchors.fill: parent
                        antialiasing: true
                        color: !bar.glassy || segment.index < bar.filled ? bar.shown[segment.index]?.color ?? "transparent" : "transparent" // The free space is the empty glass
                        topLeftRadius: !bar.glassy && segment.first ? segment.rounded : 0
                        bottomLeftRadius: topLeftRadius
                        topRightRadius: (bar.glassy ? segment.end : segment.last) ? segment.rounded : 0
                        bottomRightRadius: topRightRadius
                    }
                }
            }
        }
        Loader {
            anchors.fill: parent
            active: bar.glassy
            sourceComponent: SLiquidTrack {
                backdrop: picture
                paints: ["transparent"] // The liquid is clear, its colors are those of the picture. A track has 4 paints at most
                fraction: bar.filled === bar.shown.length ? 1 : (bar.start(bar.filled) - bar.gap) / Math.max(1, width)
                light: shine.point
                glow: shine.glow
                SGlassLight { id: shine; anchors.fill: parent }
            }
        }
        Repeater {
            model: bar.shown.length
            Item {
                id: spot
                required property int index
                readonly property var part: bar.shown[index] ?? null
                x: bar.start(index)
                width: bar.widths[index] ?? 0
                height: bar.height
                SHelpTag {
                    delay: 200
                    text: spot.part ? `${spot.part.name}: ${Storage.size(spot.part.size)}, ${root.share(spot.part)}` : ""
                }
            }
        }
    }

    GridLayout {
        id: legend
        Layout.fillWidth: true
        columns: width > 430 * Theme.textScale ? 2 : 1
        columnSpacing: 32
        rowSpacing: 6
        Repeater {
            model: root.parts.length
            RowLayout {
                id: entry
                required property int index
                readonly property var part: root.parts[index] ?? null
                Layout.fillWidth: true
                Layout.preferredWidth: 1 // Columns of the same width
                spacing: 8
                Rectangle {
                    implicitWidth: 10
                    implicitHeight: 10
                    radius: Math.min(Theme.radius.small / 2, 5)
                    color: entry.part?.color ?? "transparent"
                }
                StyledText {
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    text: entry.part?.name ?? ""
                    color: Appearance.colors.colOnLayer1
                }
                StyledText {
                    text: entry.part ? Storage.size(entry.part.size) : ""
                    font.features: ({ tnum: 1 })
                    color: Appearance.colors.colSubtext
                }
            }
        }
    }
}
