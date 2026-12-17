pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.kit

/**
 * Rows of installed apps inside a page. The page scrolls and the list is as high as all of its rows, but only those on the screen exist:
 * a few slots take the next rows as the page moves. One row can be open, its details stay while it is scrolled away.
 * Keyboard: arrows, Home, End, Page, Enter or Space opens and closes, Tab goes into the details, Escape leaves them, letters start a search.
 */
Item { // Not a FocusScope: it would hand the focus on to the details that had it last
    id: root
    required property Flickable page
    property var rows: []
    property var sourceNames: ({})
    property var sizeText: bytes => ""
    property string openId: ""
    property int current: 0
    property bool byKeyboard: false
    signal typed(string text)
    signal leavingUp // Up from the first row

    readonly property int openIndex: openId === "" ? -1 : rows.findIndex(row => row.id === openId)
    readonly property real rowHeight: Math.max(44, Math.round((Appearance.font.pixelSize.small + Appearance.font.pixelSize.smaller) * 1.3) + 14)
    readonly property list<Item> drawers: [drawerA, drawerB] // One opens while the other closes
    readonly property bool inDetails: drawerA.focused || drawerB.focused
    readonly property real offsetY: { // Place in the page. Reads every y on the way up, so that it follows them
        let y = 0;
        for (let item = root; item && item !== page.contentItem; item = item.parent) y += item.y;
        return y;
    }
    readonly property int slots: Math.min(rows.length, Math.ceil(page.height / rowHeight) + 6)
    readonly property int first: Math.max(0, Math.min(rows.length - slots, indexAt(page.contentY - offsetY) - 3))

    function date(seconds: real): string {
        return Translation.locale.toString(new Date(seconds * 1000), "d MMM yyyy");
    }
    function yOf(index: int): real {
        return index * rowHeight + heightAbove(index);
    }
    function heightAbove(index: int): real { // Of the details
        return drawers.reduce((sum, drawer) => sum + (drawer.row >= 0 && drawer.row < index ? drawer.height : 0), 0);
    }
    function indexAt(y: real): int {
        let index = Math.floor(y / rowHeight), above = 0;
        for (const drawer of [...drawers].filter(d => d.row >= 0).sort((a, b) => a.row - b.row)) {
            if (index <= drawer.row) break;
            above += drawer.height;
            index = Math.max(drawer.row, Math.floor((y - above) / rowHeight));
        }
        return index;
    }
    function show(y: real, height: real): void { // Scrolls no more than it has to
        const above = root.offsetY + y - 12, below = root.offsetY + y + height + 12 - page.height;
        if (above < page.contentY || height + 24 > page.height) page.contentY = Math.max(0, above);
        else if (below > page.contentY) page.contentY = below;
    }
    function go(index: int): void {
        if (rows.length === 0) return;
        current = Math.max(0, Math.min(rows.length - 1, index));
        byKeyboard = true;
        show(yOf(current), rowHeight);
    }
    function enter(): void {
        forceActiveFocus(Qt.TabFocusReason);
        go(0);
    }
    function toggle(index: int): void {
        const id = rows[index]?.id ?? "";
        if (!id) return;
        current = index;
        keep.stop();
        const closing = openId === id ? 0 : heightAbove(index);
        openId = openId === id ? "" : id;
        if (closing > 0) { // The details above it close: the pressed row stays under the pointer
            keep.to = Math.max(0, page.contentY - closing);
            keep.start();
        }
    }
    onOpenIdChanged: {
        const target = openId === "" ? null : drawers.find(d => d.rowId === openId) ?? drawers.find(d => d.rowId === "") ?? drawers.find(d => d.reveal < 1) ?? drawerA;
        for (const drawer of drawers) if (drawer !== target) drawer.shut();
        target?.open(openId);
        if (openId !== "") Qt.callLater(InstalledApps.forget, openId); // Later: it changes the rows, which may be what closed this one
    }
    Connections {
        target: InstalledApps
        function onGoneChanged() { // Its buttons are gone too, the keyboard stays in the list
            if (InstalledApps.gone && root.inDetails) root.forceActiveFocus(Qt.TabFocusReason);
        }
    }
    onRowsChanged: {
        current = Math.max(0, Math.min(current, rows.length - 1));
        if (openId !== "" && openIndex < 0) openId = "";
        Qt.callLater(() => page?.returnToBounds());
    }

    NumberAnimation { // An animation, because the page would glide to a value that is only set
        id: keep
        target: root.page
        property: "contentY"
        duration: root.pace // Together with the drawer that closes
        easing.type: Easing.OutCubic
    }
    readonly property int pace: Theme.reduceMotion ? 0 : Theme.duration(180)

    Layout.fillWidth: true
    implicitHeight: rows.length * rowHeight + heightAbove(rows.length)
    activeFocusOnTab: true
    Accessible.role: Accessible.List
    Accessible.name: Translation.tr("Installed apps")
    Accessible.focusable: true
    onActiveFocusChanged: if (!activeFocus) byKeyboard = false

    readonly property bool focused: activeFocus
    readonly property Item focusItem: Window.activeFocusItem
    onFocusItemChanged: {
        if (focusItem === root && !slotsPressed) {
            const shown = current >= first && current < first + slots;
            if (!shown) current = Math.max(0, indexAt(page.contentY - offsetY) + 1);
            byKeyboard = true;
            show(yOf(current), rowHeight);
        } else if (inDetails) Qt.callLater(showFocus);
    }
    function showFocus(): void { // Later: only then the control knows that the keyboard came to it
        if (!inDetails || !focusItem?.byKeyboard) return;
        show(focusItem.mapToItem(root, 0, 0).y, focusItem.height);
    }
    property bool slotsPressed: false

    Keys.onPressed: event => {
        if (event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier) || rows.length === 0) return;
        if (inDetails) {
            if (event.key !== Qt.Key_Escape) return;
            event.accepted = true;
            forceActiveFocus(Qt.TabFocusReason);
            go(openIndex);
            return;
        }
        const screen = Math.max(1, Math.floor(page.height / rowHeight) - 1);
        const next = ({
            [Qt.Key_Down]: current + 1, [Qt.Key_Up]: current - 1, [Qt.Key_Home]: 0, [Qt.Key_End]: rows.length - 1,
            [Qt.Key_PageDown]: current + screen, [Qt.Key_PageUp]: current - screen
        })[event.key];
        event.accepted = true;
        if (event.key === Qt.Key_Up && current === 0) leavingUp();
        else if (next !== undefined) go(next);
        else if ([Qt.Key_Return, Qt.Key_Enter, Qt.Key_Space].includes(event.key)) {
            if (!event.isAutoRepeat) toggle(current);
        } else if (event.key === Qt.Key_Escape && openId !== "") openId = "";
        else if (event.text.trim() !== "" && event.text >= " " && event.key !== Qt.Key_Delete) typed(event.text);
        else event.accepted = false;
    }

    Repeater {
        model: root.slots
        SControl {
            id: slot
            required property int index
            readonly property int row: root.first + ((index - root.first) % root.slots + root.slots) % root.slots
            readonly property var app: root.rows[row] ?? null
            readonly property bool open: row === root.openIndex
            readonly property string when: app?.first ? root.date(app.first) : app?.updated ? Translation.tr("Updated %1").arg(root.date(app.updated)) : ""
            readonly property string update: InstalledApps.versions[app?.id ?? ""] !== undefined ? Translation.tr("update available") : ""
            readonly property string origin: app ? [app.repo && app.source === "repo" ? app.repo : root.sourceNames[app.source], app.title !== app.name ? app.name : "", update].filter(part => part).join(" · ") : ""
            visible: app !== null
            y: root.yOf(row)
            width: root.width
            height: root.rowHeight
            focusable: false // The list has the focus
            liquid: false
            role: Accessible.ListItem
            label: app ? [app.title, app.gone ? Translation.tr("Deleted") : origin, root.sizeText(app.size), when].filter(part => part).join(", ") : ""
            Accessible.expandable: true
            Accessible.expanded: open
            Accessible.focused: root.focused && row === root.current
            onPressed: {
                root.slotsPressed = true;
                root.forceActiveFocus(Qt.MouseFocusReason);
                root.slotsPressed = false;
                root.byKeyboard = false;
            }
            onClicked: root.toggle(row)

            SettingsRowPlate {
                owner: slot
                gap: 0
                first: slot.row === 0
                last: slot.row === root.rows.length - 1 && !root.drawers.some(d => d.row === slot.row)
            }
            Rectangle {
                visible: slot.row > 0
                x: 8
                width: parent.width - 16
                height: 1
                color: Theme.separator
            }
            FocusRing {
                shown: root.focused && root.byKeyboard && slot.row === root.current
                radius: Theme.radius.control
                anchors.margins: 4
            }
            Item {
                id: picture
                readonly property string file: slot.app?.icon ? slot.app.icon.startsWith("/") ? `file://${slot.app.icon}` : Quickshell.iconPath(slot.app.icon, true) : ""
                x: 8
                anchors.verticalCenter: parent.verticalCenter
                width: 28
                height: 28
                opacity: slot.app?.gone ? Theme.disabledOpacity : 1
                IconImage {
                    anchors.fill: parent
                    visible: picture.file !== ""
                    source: picture.file
                }
                MaterialSymbol {
                    anchors.centerIn: parent
                    visible: picture.file === ""
                    text: slot.app?.source === "npm" || slot.app?.source === "uv" ? "terminal" : slot.app?.runtime ? "layers" : "deployed_code"
                    iconSize: 22
                    color: Appearance.colors.colSubtext
                }
            }
            Column {
                anchors { left: picture.right; leftMargin: 10; right: figures.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                StyledText {
                    width: parent.width
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                    text: slot.app?.title ?? ""
                    color: slot.app?.gone ? Appearance.colors.colSubtext : Appearance.colors.colOnLayer1
                }
                StyledText {
                    width: parent.width
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                    font.pixelSize: Appearance.font.pixelSize.smaller
                    text: slot.app?.gone ? Translation.tr("Deleted") : slot.origin
                    color: Appearance.colors.colSubtext
                }
            }
            Column {
                id: figures
                anchors { right: chevron.left; rightMargin: 6; verticalCenter: parent.verticalCenter }
                StyledText {
                    anchors.right: parent.right
                    text: slot.app ? root.sizeText(slot.app.size) : ""
                    color: Appearance.colors.colOnLayer1
                }
                StyledText {
                    anchors.right: parent.right
                    font.pixelSize: Appearance.font.pixelSize.smaller
                    text: slot.when || Translation.tr("Date unknown")
                    color: Appearance.colors.colSubtext
                }
            }
            MaterialSymbol {
                id: chevron
                anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
                text: slot.open ? "keyboard_arrow_up" : "keyboard_arrow_down"
                iconSize: 18
                color: Appearance.colors.colSubtext
            }
        }
    }
    component Drawer: Item { // Clips the details while they open and close
        id: drawer
        property string rowId: ""
        property real reveal: 0
        readonly property int row: rowId === "" ? -1 : root.rows.findIndex(row => row.id === rowId)
        readonly property alias focused: details.activeFocus
        function open(id: string): void {
            if (rowId !== id) {
                motion.stop();
                reveal = 0;
                rowId = id;
            }
            motion.to = 1;
            motion.restart();
        }
        function shut(): void {
            if (rowId === "") return;
            motion.to = 0;
            motion.restart();
        }
        y: row >= 0 ? root.yOf(row) + root.rowHeight : 0
        width: root.width
        height: row >= 0 ? details.implicitHeight * reveal : 0
        clip: reveal < 1
        visible: row >= 0
        enabled: rowId === root.openId // Not while it closes
        NumberAnimation { // Goes on from where it is when the row is pressed again
            id: motion
            target: drawer
            property: "reveal"
            duration: root.pace
            easing.type: Easing.OutCubic
            onFinished: {
                if (to === 0) drawer.rowId = "";
                else if (drawer.row >= 0) root.show(root.yOf(drawer.row), Math.min(root.rowHeight + drawer.height, root.page.height - 24));
            }
        }
        Loader {
            id: details
            width: parent.width
            active: drawer.row >= 0
            sourceComponent: ProgramDetails {
                app: root.rows[drawer.row] ?? null
                sourceNames: root.sourceNames
                sizeText: root.sizeText
            }
        }
    }
    Drawer { id: drawerA }
    Drawer { id: drawerB }
}
