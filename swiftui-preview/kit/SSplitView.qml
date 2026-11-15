import QtQuick

/**
 * HSplitView and, with `vertical`, VSplitView. Children are SSplitPane; a split may lie inside a pane.
 * The divider: drag (pushes the next panes too), double click folds or unfolds the pane beside, arrows, Home, End, Return with the keyboard.
 */
FocusScope {
    id: root
    default property alias content: holder.data
    property bool vertical: false
    property string dividerStyle: "thin" // thin, thick
    readonly property var panes: Array.from(holder.children).filter(c => c instanceof SSplitPane && c.visible)
    readonly property real line: dividerStyle === "thick" ? 7 : 1
    readonly property real total: Math.max(0, (vertical ? height : width) - line * Math.max(0, panes.length - 1))
    property bool sizing: false
    readonly property var sizes: fit(panes.map(p => p.wanted), total)
    signal moved

    /** Real sizes: the wanted ones, brought to the limits and to the total */
    function fit(wanted: var, all: real): var {
        const n = panes.length;
        if (!n || all <= 0) return [];
        const s = wanted.map((w, i) => panes[i].collapsed ? 0 : bound(i, w >= 0 ? w : panes[i].ideal >= 0 ? panes[i].ideal : all / n));
        const order = s.map((v, i) => i).filter(i => !panes[i].collapsed).sort((a, b) => panes[b].layoutPriority - panes[a].layoutPriority || b - a);
        let rest = all - s.reduce((a, b) => a + b, 0);
        for (const i of order) { const to = bound(i, s[i] + rest); rest -= to - s[i]; s[i] = to; if (Math.abs(rest) < 0.01) break; }
        if (rest !== 0 && order.length) s[order[0]] = Math.max(0, s[order[0]] + rest); // Nobody can: there must be no hole
        return s;
    }
    function bound(i: int, v: real): real { return Math.max(panes[i].minimum, Math.min(panes[i].maximum, v)); }
    /** Moves divider `i` from the sizes `from` by `delta`. Panes at their limit push the next ones */
    function shift(i: int, delta: real, from: var): void {
        const s = from.slice(), before = [], after = [];
        for (let k = i; k >= 0; k--) before.push(k);
        for (let k = i + 1; k < s.length; k++) after.push(k);
        const [grow, shrink] = delta >= 0 ? [before, after] : [after, before], want = Math.abs(delta), open = k => !panes[k].collapsed;
        const can = Math.min(want, grow.filter(open).reduce((a, k) => a + Math.max(0, panes[k].maximum - s[k]), 0), shrink.filter(open).reduce((a, k) => a + Math.max(0, s[k] - panes[k].minimum), 0));
        let left = can;
        for (const k of grow.filter(open)) { const d = Math.min(left, Math.max(0, panes[k].maximum - s[k])); s[k] += d; left -= d; }
        left = can;
        for (const k of shrink.filter(open)) { const d = Math.min(left, Math.max(0, s[k] - panes[k].minimum)); s[k] -= d; left -= d; }
        s.forEach((v, k) => { if (open(k)) panes[k].wanted = v; });
        moved();
    }
    function collapse(i: int, value: bool): void {
        const p = panes[i];
        if (!p || !p.collapsible || p.collapsed === value) return;
        glide.restart();
        sizes.forEach((v, k) => { if (!panes[k].collapsed) panes[k].wanted = v; });
        p.collapsed = value;
        moved();
    }
    function foldable(i: int): int { return panes[i]?.collapsible ? i : panes[i + 1]?.collapsible ? i + 1 : -1; }
    Timer { id: glide; interval: 700 * Theme.slow } // Sizes fly only after a command, never behind the pointer

    Item { id: holder; anchors.fill: parent; clip: true }
    Repeater {
        id: frames
        model: root.panes
        Item {
            id: frame
            required property var modelData
            required property int index
            property real extent: root.sizes[index] ?? 0
            readonly property real start: { frames.count; let at = 0; for (let k = 0; k < index; k++) at += (frames.itemAt(k)?.extent ?? 0) + root.line; return at; }
            Behavior on extent { enabled: glide.running && !root.sizing && !Theme.reduceMotion; SSpring { response: 0.36; dampingFraction: 0.95 } }
            // A pane that folds is cut, not squeezed
            readonly property real own: modelData.collapsed || extent < modelData.minimum ? Math.max(extent, Math.min(modelData.minimum, root.total)) : extent
            Binding { target: frame.modelData; property: root.vertical ? "y" : "x"; value: frame.start + (frame.index === 0 ? frame.extent - frame.own : 0) }
            Binding { target: frame.modelData; property: root.vertical ? "x" : "y"; value: 0 }
            Binding { target: frame.modelData; property: root.vertical ? "height" : "width"; value: frame.own }
            Binding { target: frame.modelData; property: root.vertical ? "width" : "height"; value: root.vertical ? root.width : root.height }
            Binding { target: frame.modelData; property: "opacity"; value: frame.extent < 0.5 ? 0 : 1 }
            Binding { target: frame.modelData; property: "enabled"; value: !frame.modelData.collapsed }
            Binding { target: frame.modelData; property: "clip"; value: true }
        }
    }
    Repeater {
        model: Math.max(0, root.panes.length - 1)
        Item {
            id: divider
            required property int index
            readonly property int fold: root.foldable(index)
            property bool byKeyboard: false
            readonly property real at: frames.count < 0 ? 0 : (frames.itemAt(index)?.start ?? 0) + (frames.itemAt(index)?.extent ?? 0)
            x: root.vertical ? 0 : at; y: root.vertical ? at : 0
            width: root.vertical ? root.width : root.line; height: root.vertical ? root.line : root.height
            activeFocusOnTab: true
            onActiveFocusChanged: byKeyboard = activeFocus
            Accessible.role: Accessible.Splitter
            Accessible.name: Theme.tr("Межа: ") + (root.panes[index]?.title || Theme.tr("панель ") + (index + 1))
            Accessible.focusable: true
            Rectangle { anchors.fill: parent; color: root.dividerStyle === "thick" ? Theme.fill : Theme.separator }
            Rectangle { // Shows that it can be taken
                anchors.centerIn: parent
                width: root.vertical ? 34 : 4; height: root.vertical ? 4 : 34; radius: 2
                color: divider.activeFocus && divider.byKeyboard ? Theme.accent : Theme.mix(Theme.windowBg, Theme.label, 0.55)
                opacity: area.pressed || (divider.activeFocus && divider.byKeyboard) ? 1 : area.containsMouse || root.dividerStyle === "thick" ? 0.7 : 0
                Behavior on opacity { NumberAnimation { duration: Theme.duration(140) } }
                SFocusRing { shown: divider.activeFocus && divider.byKeyboard }
            }
            MouseArea {
                id: area
                property real grab
                property var from
                anchors.fill: parent
                anchors.margins: -4
                hoverEnabled: true
                preventStealing: true
                cursorShape: root.vertical ? Qt.SplitVCursor : Qt.SplitHCursor
                function place(e: var): real { const p = mapToItem(root, e.x, e.y); return root.vertical ? p.y : p.x; }
                onPressed: e => { grab = place(e); from = root.sizes.slice(); glide.stop(); divider.forceActiveFocus(Qt.MouseFocusReason); divider.byKeyboard = false; }
                onPositionChanged: e => {
                    if (!pressed) return;
                    const delta = place(e) - grab, i = divider.index;
                    if (Math.abs(delta) > 2) root.sizing = true;
                    // Past a half of the smallest size the pane folds, on the way back it opens
                    for (const [k, d] of [[i, delta], [i + 1, -delta]]) if (root.panes[k].collapsible) {
                        const size = from[k] + d;
                        if (!root.panes[k].collapsed && size < root.panes[k].minimum * 0.5) { root.sizing = false; root.collapse(k, true); return; }
                        if (root.panes[k].collapsed && size > root.panes[k].minimum * 0.5) { root.sizing = false; root.collapse(k, false); from = root.sizes.slice(); grab = place(e); return; }
                        if (root.panes[k].collapsed) return;
                    }
                    root.shift(i, delta, from);
                }
                onReleased: root.sizing = false
                onCanceled: root.sizing = false
                onDoubleClicked: if (divider.fold >= 0) root.collapse(divider.fold, !root.panes[divider.fold].collapsed)
            }
            Keys.onPressed: e => {
                const less = root.vertical ? Qt.Key_Up : Qt.Key_Left, more = root.vertical ? Qt.Key_Down : Qt.Key_Right, step = e.modifiers & Qt.ShiftModifier ? 50 : 10;
                byKeyboard = true;
                e.accepted = true;
                if (e.key === less || e.key === more || e.key === Qt.Key_Home || e.key === Qt.Key_End) {
                    if (step === 50 || e.key === Qt.Key_Home || e.key === Qt.Key_End) glide.restart();
                    root.shift(index, e.key === less ? -step : e.key === more ? step : e.key === Qt.Key_Home ? -100000 : 100000, root.sizes);
                } else if ([Qt.Key_Return, Qt.Key_Enter, Qt.Key_Space].includes(e.key) && fold >= 0) root.collapse(fold, !root.panes[fold].collapsed);
                else e.accepted = false;
            }
        }
    }
}
