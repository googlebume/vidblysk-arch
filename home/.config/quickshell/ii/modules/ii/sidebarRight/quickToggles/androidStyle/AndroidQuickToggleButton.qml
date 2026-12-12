import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.models.quickToggles
import qs.modules.common.functions
import qs.modules.common.widgets

GroupButton {
    id: root
    
    // Given by the panel
    required property var panel // AndroidQuickPanel
    required property string type
    readonly property var place: panel.plan.tiles[type] ?? null // Where it belongs, see AndroidQuickPanel.arrange
    readonly property int cellSize: place?.size ?? 1
    readonly property bool expandedSize: cellSize > 1
    readonly property bool used: place?.used ?? false
    readonly property bool lifted: panel.dragging && panel.held === type
    readonly property real baseCellHeight: panel.baseCellHeight

    // Signals
    signal openMenu()

    // Declared in specific toggles
    property QuickToggleModel toggleModel
    property string name: toggleModel?.name ?? ""
    property string statusText: (toggleModel?.hasStatusText) ? (toggleModel?.statusText || (toggled ? Translation.tr("On") : Translation.tr("Off"))) : ""
    property string tooltipText: toggleModel?.tooltipText ?? ""
    property string buttonIcon: toggleModel?.icon ?? "close"
    property bool available: toggleModel?.available ?? true
    toggled: toggleModel?.toggled ?? false
    property var mainAction: toggleModel?.mainAction ?? null
    altAction: toggleModel?.hasMenu ? (() => root.openMenu()) : (toggleModel?.altAction ?? null)

    property bool bodyOpensMenu: true // Expanded: the body opens the menu and only the icon toggles

    // Edit mode state
    readonly property bool editMode: panel.editMode

    // Apple: a neutral capsule. The state shows in the icon circle and the status text.
    readonly property bool iconInCircle: Appearance.apple || (altAction && expandedSize)

    // Flies to its place on springs. They keep their speed when the place changes on the way.
    property real tileWidth: 0
    property var speed: [0, 0, 0] // x, y, width
    property bool thrown: false // Let go of a moment ago: a little bounce
    readonly property real expansion: Math.max(0, Math.min(1, (tileWidth - panel.baseCellWidth) / (panel.baseCellWidth + panel.spacing))) // 0: a cell, 1: two
    onPlaceChanged: settle()
    function settle(): void {
        if (!place) return;
        if (!clock.running && (!panel.editMode || opacity === 0) || Appearance.reduceMotion) snap();
        else clock.running = true;
    }
    function snap(): void {
        speed = [0, 0, 0];
        if (!lifted) {
            x = place.x;
            y = place.y;
        }
        if (!handle.pressed) tileWidth = place.width;
    }
    FrameAnimation {
        id: clock
        onTriggered: {
            if (!root.place) return;
            const goal = [root.place.x, root.place.y, root.place.width], now = [root.x, root.y, root.tileWidth], speed = root.speed.slice();
            const fixed = [root.lifted, root.lifted, handle.pressed]; // Follow the pointer
            const total = Math.min(frameTime, 0.05) * Appearance.motionSpeed, steps = Math.max(1, Math.ceil(total / 0.006)), dt = total / steps;
            let moving = false;
            for (let i = 0; i < 3; i++) {
                if (fixed[i]) {
                    speed[i] = 0;
                    continue;
                }
                const stiffness = root.thrown && i < 2 ? 250 : 320, damping = root.thrown && i < 2 ? 25 : 36;
                for (let s = 0; s < steps; s++) {
                    speed[i] += ((goal[i] - now[i]) * stiffness - speed[i] * damping) * dt;
                    now[i] += speed[i] * dt;
                }
                if (Math.abs(goal[i] - now[i]) > 0.1 || Math.abs(speed[i]) > 2) moving = true;
                else {
                    now[i] = goal[i];
                    speed[i] = 0;
                }
            }
            root.speed = speed;
            root.x = now[0];
            root.y = now[1];
            root.tileWidth = now[2];
            if (!moving) root.thrown = false;
            running = moving;
        }
    }

    Binding on color { // Nothing shows through a lifted tile
        when: root.lifted
        value: Qt.alpha(Appearance.m3colors.m3surfaceContainerHigh, 1)
    }
    bounce: !Appearance.apple
    width: tileWidth
    height: baseCellHeight
    z: lifted ? 3 : thrown ? 2 : clock.running ? 1 : 0
    scale: lifted ? 1.06 : editArea.pressed ? 0.97 : 1
    Behavior on scale {
        animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
    }
    StyledRectangularShadow {
        z: -2
        target: root
        visible: root.lifted
    }

    property bool shown: false
    opacity: !shown || (!used && !editMode) ? 0 : 1
    Component.onCompleted: {
        settle();
        shown = true;
    }
    Behavior on opacity {
        animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
    }

    enabled: available || editMode
    padding: 6
    horizontalPadding: padding
    verticalPadding: padding

    colBackground: Appearance.apple ? Appearance.colors.colLayer1 : Appearance.colors.colLayer2
    colBackgroundHover: Appearance.apple ? Appearance.colors.colFillHover : Appearance.colors.colLayer1Hover
    colBackgroundActive: Appearance.apple ? Appearance.colors.colFillActive : Appearance.colors.colLayer1Active
    colBackgroundToggled: Appearance.apple ? colBackground : iconInCircle ? Appearance.colors.colLayer2 : Appearance.colors.colPrimary
    colBackgroundToggledHover: Appearance.apple ? colBackgroundHover : iconInCircle ? Appearance.colors.colLayer2Hover : Appearance.colors.colPrimaryHover
    colBackgroundToggledActive: Appearance.apple ? colBackgroundActive : iconInCircle ? Appearance.colors.colLayer2Active : Appearance.colors.colPrimaryActive
    buttonRadius: (toggled && !Appearance.apple) ? Appearance.rounding.large : height / 2
    buttonRadiusPressed: Appearance.apple ? height / 2 : Appearance.rounding.normal
    property color colText: (toggled && !iconInCircle && enabled) ? Appearance.colors.colOnPrimary : ColorUtils.transparentize(Appearance.colors.colOnLayer2, enabled ? 0 : 0.7)
    property color colIcon: Appearance.apple ? ColorUtils.transparentize(toggled ? Appearance.colors.colOnPrimary : Appearance.colors.colOnSecondaryContainer, enabled ? 0 : 0.6) :
        expandedSize ? ((root.toggled) ? Appearance.colors.colOnPrimary : Appearance.colors.colOnLayer3) : colText

    onClicked: {
        if (root.editMode) editDefault(); // From the keyboard, the pointer is taken by editArea
        else if (root.expandedSize && root.altAction && root.bodyOpensMenu) root.altAction();
        else root.mainAction();
    }

    contentItem: RowLayout {
        id: contentItem
        spacing: Appearance.apple ? 8 : 4
        anchors {
            fill: parent
            leftMargin: root.horizontalPadding * root.expansion + (root.panel.baseCellWidth - iconMouseArea.width) / 2 * (1 - root.expansion)
            rightMargin: root.horizontalPadding
            topMargin: Appearance.apple ? root.verticalPadding : 0
            bottomMargin: anchors.topMargin
        }

        // Icon
        MouseArea {
            id: iconMouseArea
            hoverEnabled: true
            acceptedButtons: (root.expandedSize && root.altAction) ? Qt.LeftButton : Qt.NoButton
            Layout.alignment: Qt.AlignLeft
            Layout.fillHeight: true
            Layout.topMargin: Appearance.apple ? 0 : root.verticalPadding // Apple: the same circle in both tile sizes
            Layout.bottomMargin: Appearance.apple ? 0 : root.verticalPadding
            implicitHeight: iconBackground.implicitHeight
            implicitWidth: iconBackground.implicitWidth
            cursorShape: Qt.PointingHandCursor

            onClicked: root.mainAction()

            Rectangle {
                id: iconBackground
                anchors.fill: parent
                implicitWidth: height
                implicitHeight: Appearance.apple ? root.baseCellHeight - root.verticalPadding * 2 : 0
                radius: Appearance.apple ? height / 2 : root.radius - root.verticalPadding
                color: {
                    if (Appearance.apple) return root.toggled && root.enabled ? Appearance.colors.colPrimaryGlass : Appearance.colors.colFill;
                    const baseColor = root.toggled ? Appearance.colors.colPrimary : Appearance.colors.colLayer3
                    const transparentizeAmount = (root.altAction && root.expandedSize) ? 0 : 1
                    return ColorUtils.transparentize(baseColor, transparentizeAmount)
                }

                Behavior on radius {
                    enabled: !Appearance.apple
                    animation: Appearance.animation.elementMove.numberAnimation.createObject(this)
                }
                Behavior on color {
                    animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
                }

                MaterialSymbol {
                    anchors.centerIn: parent
                    fill: root.toggled ? 1 : 0
                    iconSize: (root.expandedSize || Appearance.apple) ? 22 : 24
                    color: root.colIcon
                    text: root.buttonIcon
                }

                // State layer
                Loader {
                    anchors.fill: parent
                    active: (root.expandedSize && root.altAction)
                    sourceComponent: Rectangle {
                        radius: iconBackground.radius
                        color: ColorUtils.transparentize(root.colIcon, iconMouseArea.containsPress ? 0.88 : iconMouseArea.containsMouse ? 0.95 : 1)
                        Behavior on color {
                            animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
                        }
                    }
                }
            }
        }

        // Text column for expanded size
        Loader {
            Layout.alignment: Qt.AlignVCenter
            Layout.fillWidth: true
            visible: root.expansion > 0.05
            opacity: Math.max(0, root.expansion * 2 - 1)
            active: visible
            sourceComponent: Column {
                spacing: Appearance.apple ? 0 : -2

                StyledText {
                    anchors {
                        left: parent.left
                        right: parent.right
                    }
                    font.pixelSize: Appearance.font.pixelSize.smallie
                    font.weight: 600
                    font.variableAxes: Appearance.apple ? Appearance.font.variableAxes.title : Appearance.font.variableAxes.main
                    color: root.colText
                    elide: Text.ElideRight
                    text: root.name
                }

                StyledText {
                    visible: root.statusText
                    anchors {
                        left: parent.left
                        right: parent.right
                    }
                    font {
                        pixelSize: Appearance.font.pixelSize.smaller
                        weight: Appearance.apple ? 400 : 100
                    }
                    color: Appearance.apple ? Appearance.colors.colSubtext : root.colText
                    elide: Text.ElideRight
                    text: root.statusText
                }
            }
        }
    }

    // Edit mode
    function editDefault(): void {
        if (used) panel.resize(type, 3 - cellSize);
        else panel.add(type);
    }
    Accessible.description: !editMode ? "" : used ? Translation.tr("Arrow keys move the tile, Enter changes its size, Delete removes it") : Translation.tr("Enter adds the tile")
    Keys.onPressed: event => {
        if (!editMode) return;
        const step = event.key === Qt.Key_Left || event.key === Qt.Key_Up ? -1 : event.key === Qt.Key_Right || event.key === Qt.Key_Down ? 1 : 0;
        if (step) panel.moveBy(type, step);
        else if ((event.key === Qt.Key_Delete || event.key === Qt.Key_Backspace) && used) panel.remove(type);
        else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) editDefault();
        else return;
        event.accepted = true;
    }

    MouseArea { // Drags the tile. A click adds one that is not in use yet.
        id: editArea
        property point grabbed // Pointer in the tile
        property point pressedAt
        property var trail: [] // The last moments of the movement: [time, x, y]
        visible: root.editMode
        anchors.fill: parent
        hoverEnabled: true
        preventStealing: true
        cursorShape: root.lifted ? Qt.ClosedHandCursor : root.used ? Qt.OpenHandCursor : Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        // At the edges of the panel the tile holds back
        function limited(value: real, size: real, full: real): real {
            const over = value < 0 ? value : Math.max(0, value + size - full);
            return over === 0 ? value : value - over + over * 30 / (30 + Math.abs(over));
        }
        function centerAt(x: real, y: real): point {
            return Qt.point(x + root.width / 2, y + root.height / 2);
        }
        onPressed: event => {
            if (event.button === Qt.RightButton) {
                if (root.used) root.panel.resize(root.type, 3 - root.cellSize);
                return;
            }
            pressedAt = mapToItem(root.panel.canvas, event.x, event.y);
            grabbed = Qt.point(pressedAt.x - root.x, pressedAt.y - root.y);
        }
        onPositionChanged: event => {
            if (!(pressedButtons & Qt.LeftButton)) return;
            const at = mapToItem(root.panel.canvas, event.x, event.y);
            if (!root.lifted) {
                if (root.panel.held || Math.hypot(at.x - pressedAt.x, at.y - pressedAt.y) < 5) return;
                trail = [];
                root.panel.hold(root.type, true);
            }
            const time = Date.now();
            trail = [...trail.filter(moment => time - moment[0] < 80), [time, at.x, at.y]];
            root.x = limited(at.x - grabbed.x, root.width, root.panel.canvas.width);
            root.y = limited(at.y - grabbed.y, root.height, root.panel.canvas.height);
            root.panel.dragTo(centerAt(root.x, root.y));
        }
        onReleased: event => {
            if (event.button !== Qt.LeftButton) return;
            if (!root.lifted) {
                if (!root.used && containsMouse) root.panel.add(root.type);
                return;
            }
            const first = trail[0], last = trail[trail.length - 1], time = (last[0] - first[0]) / 1000;
            const still = time <= 0 || Date.now() - last[0] > 60;
            const vx = still ? 0 : (last[1] - first[1]) / time, vy = still ? 0 : (last[2] - first[2]) / time;
            if (!still) root.panel.dragTo(centerAt(root.x + vx * 0.06, root.y + vy * 0.06)); // A flick carries it further
            root.thrown = true;
            root.panel.drop();
            root.speed = [vx, vy, root.speed[2]];
            root.settle();
        }
        onCanceled: {
            if (!root.lifted) return;
            root.panel.cancel();
            root.settle();
        }
    }

    MouseArea { // Grip on the right edge: one cell or two
        id: handle
        property real startWidth
        property real startX
        property bool moved: false
        visible: root.editMode && root.used && !root.lifted && root.panel.columns > 1
        anchors {
            right: parent.right
            top: parent.top
            bottom: parent.bottom
        }
        width: 18
        preventStealing: true
        cursorShape: Qt.SizeHorCursor
        onPressed: event => {
            startX = mapToItem(root.panel.canvas, event.x, 0).x;
            startWidth = root.tileWidth;
            moved = false;
            root.panel.hold(root.type, false);
        }
        onPositionChanged: event => {
            if (!pressed) return;
            const shift = mapToItem(root.panel.canvas, event.x, 0).x - startX, one = root.panel.baseCellWidth, two = one * 2 + root.panel.spacing;
            if (Math.abs(shift) > 3) moved = true;
            if (!moved) return;
            const wanted = startWidth + shift, over = wanted < one ? wanted - one : Math.max(0, wanted - two);
            root.tileWidth = wanted - over + over * 14 / (14 + Math.abs(over));
            const size = wanted > (one + two) / 2 ? 2 : 1;
            if (size !== root.cellSize) root.panel.draft = root.panel.resized(root.type, size);
        }
        onReleased: {
            if (!moved) root.panel.draft = root.panel.resized(root.type, 3 - root.cellSize);
            root.panel.drop();
            Qt.callLater(root.settle);
        }
        onCanceled: {
            root.panel.cancel();
            Qt.callLater(root.settle);
        }
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            anchors.right: parent.right
            anchors.rightMargin: 6
            width: 4
            height: 18
            radius: 2
            opacity: root.editMode ? 1 : 0
            color: handle.pressed ? Appearance.colors.colPrimary : Appearance.colors.colSubtext
        }
    }

    AbstractButton { // Removes the tile, or shows that a click adds it
        id: badge
        visible: root.editMode && !root.lifted
        enabled: root.used
        focusPolicy: Qt.NoFocus
        x: -6
        y: -6
        width: 28
        height: 28
        onClicked: root.panel.remove(root.type)
        Accessible.name: Translation.tr("Remove %1").arg(root.name)
        contentItem: Item {
            Rectangle {
                anchors.centerIn: parent
                width: 18
                height: 18
                radius: 9
                color: root.used ? (badge.down ? Appearance.colors.colFillActive : Appearance.m3colors.m3surfaceContainerHighest) : Appearance.colors.colPrimary
                border.width: root.used ? 1 : 0
                border.color: Appearance.colors.colSeparator
                MaterialSymbol {
                    anchors.centerIn: parent
                    text: root.used ? "remove" : "add"
                    iconSize: 14
                    color: root.used ? Appearance.colors.colOnLayer1 : Appearance.colors.colOnPrimary
                }
            }
        }
    }
    StyledText { // Name of a tile that is not in use
        visible: opacity > 0
        opacity: root.editMode && !root.used && !root.lifted ? 1 : 0
        Behavior on opacity {
            animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
        }
        anchors.top: parent.bottom
        anchors.topMargin: 2
        x: -3
        width: parent.width + 6
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        font.pixelSize: Appearance.font.pixelSize.smallest
        color: Appearance.colors.colSubtext
        text: root.name
    }

    StyledToolTip {
        extraVisibleCondition: root.tooltipText !== "" && !root.editMode
        text: root.tooltipText
    }
}
