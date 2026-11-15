import QtQuick

/**
 * LazyVGrid(columns:), with `horizontal` LazyHGrid(rows:). columns: [{ adaptive: 80, maximum: 120 }, { fixed: 60 }, { flexible: 40, maximum: 200 }].
 * Cells are made only near what is seen in `scroll`. The delegate gets `modelData` and `index` if it has them.
 */
Item {
    id: root
    property var columns: [{ adaptive: 80 }]
    property bool horizontal: false
    property var model: 0 // A number or an array
    property Component delegate
    property real cellLength: 80 // The other size of a cell: height for LazyVGrid
    property real spacing: 8
    property real lineSpacing: spacing
    property SScrollView scroll: null
    property bool animated: true
    readonly property int count: typeof model === "number" ? model : model?.length ?? 0
    readonly property real across: horizontal ? height : width
    /** [{ at, size }] of every track */
    readonly property var tracks: {
        const out = [], fixed = columns.reduce((a, c) => a + (c.fixed ?? 0), 0), loose = columns.filter(c => c.fixed === undefined).length;
        const share = Math.max(1, (across - fixed - spacing * (columns.length - 1)) / Math.max(1, loose));
        let at = 0;
        for (const c of columns) {
            if (c.adaptive !== undefined) {
                const n = Math.max(1, Math.floor((share + spacing) / (c.adaptive + spacing))), size = Math.min(c.maximum ?? Infinity, (share - spacing * (n - 1)) / n);
                for (let i = 0; i < n; i++) { out.push({ at, size }); at += size + spacing; }
            } else { const size = c.fixed ?? Math.max(c.flexible ?? 10, Math.min(c.maximum ?? Infinity, share)); out.push({ at, size }); at += size + spacing; }
        }
        return out;
    }
    readonly property int perLine: tracks.length
    readonly property int lines: Math.ceil(count / Math.max(1, perLine))
    readonly property real length: Math.max(0, lines * (cellLength + lineSpacing) - lineSpacing)
    readonly property real seenFrom: scroll ? (horizontal ? scroll.contentOffsetX - scroll.placeOf(root).x : scroll.contentOffsetY - scroll.placeOf(root).y) - cellLength * 2 : -Infinity
    readonly property real seenTo: scroll ? seenFrom + (horizontal ? scroll.width : scroll.height) + cellLength * 4 : Infinity
    readonly property int firstMade: Math.max(0, isFinite(seenFrom) ? Math.floor(seenFrom / (cellLength + lineSpacing)) * perLine : 0)
    readonly property int lastMade: Math.min(count - 1, isFinite(seenTo) ? Math.ceil(seenTo / (cellLength + lineSpacing)) * perLine - 1 : count - 1)
    implicitWidth: horizontal ? length : 300
    implicitHeight: horizontal ? 200 : length
    height: implicitHeight
    Repeater {
        model: root.count
        Loader {
            id: cell
            required property int index
            readonly property var track: root.tracks[index % root.perLine] ?? { at: 0, size: 10 }
            readonly property real place: Math.floor(index / root.perLine) * (root.cellLength + root.lineSpacing)
            property bool settled: false
            active: index >= root.firstMade && index <= root.lastMade
            sourceComponent: root.delegate
            x: root.horizontal ? place : track.at; y: root.horizontal ? track.at : place
            width: root.horizontal ? root.cellLength : track.size; height: root.horizontal ? track.size : root.cellLength
            onLoaded: { if ("index" in item) item.index = index; if ("modelData" in item) item.modelData = typeof root.model === "number" ? index : root.model[index]; Qt.callLater(() => settled = true); }
            Behavior on x { enabled: root.animated && cell.settled && !Theme.reduceMotion; SSpring { response: 0.42; dampingFraction: 0.88 } }
            Behavior on y { enabled: root.animated && cell.settled && !Theme.reduceMotion; SSpring { response: 0.42; dampingFraction: 0.88 } }
        }
    }
}
