import QtQuick
import QtQuick.Layouts

/**
 * Column whose rows can open and close with a Reveal. The gaps are margins of the rows and not `spacing`:
 * a layout cannot take back a part of its spacing, so the rows would jump by a gap at the end.
 */
ColumnLayout {
    id: root
    property real gap: 14
    spacing: 0
    onVisibleChildrenChanged: {
        arrange();
        Qt.callLater(arrange); // A Repeater moves its new rows to their places only after this
    }
    onGapChanged: arrange()

    function arrange(): void {
        let above = 0; // How far the rows above are open: the first one has no gap
        for (const child of children) {
            if (!child.visible || child instanceof Repeater) continue;
            const open = child.reveal?.open ?? 1;
            const margin = gap * Math.max(0, Math.min(open, above));
            if (child.Layout.topMargin !== margin) child.Layout.topMargin = margin;
            above = Math.max(above, open);
        }
    }
}
