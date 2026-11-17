import QtQuick

/** Dots of .tabViewStyle(.page) and .indexViewStyle. A click at a side goes one page, a drag over the dots scrubs. At the ends of a long row the dots are smaller. */
SControl {
    id: root
    property int count: 0
    property int currentPage: 0
    property real progress: currentPage // A real place between two pages: the long dot follows the finger
    property string backgroundStyle: "automatic" // automatic (while in use), prominent, minimal. .indexViewStyle(.page(backgroundDisplayMode:))
    property var icons: ({}) // { 0: "near_me" }: its own picture for a page
    property Item backdrop: null
    // Between whole pages the dot runs by itself; a finger that moves `progress` is followed as it is
    readonly property SSpringValue runner: SSpringValue { response: 0.34; dampingFraction: 0.72; epsilon: 0.003 }
    readonly property real place: runner.value
    onProgressChanged: if (Math.abs(progress - runner.value) > 0.6 && visible) runner.animateTo(progress); else if (runner.running) runner.target = progress; else runner.track(progress)
    Component.onCompleted: runner.track(progress)
    plate: glass
    readonly property int most: 9
    readonly property real step: 16
    readonly property int first: Math.max(0, Math.min(count - most, Math.round(progress) - Math.floor(most / 2)))
    readonly property int seen: Math.min(count, most)
    property bool scrubbing: false
    signal picked(int page)
    function go(page: int): void { const to = Math.max(0, Math.min(count - 1, page)); if (to !== currentPage) picked(to); }
    label: Theme.tr("Сторінка ") + (currentPage + 1) + Theme.tr(" з ") + count
    role: Accessible.PageTabList
    implicitWidth: seen * step + 16
    implicitHeight: 24
    property real pressedX: 0
    onPressed: { pressedX = pressPoint.x; scrubbing = false; }
    onPressPointChanged: {
        if (!down) return;
        if (!scrubbing && Math.abs(pressPoint.x - pressedX) > 6) scrubbing = true;
        if (scrubbing) go(first + Math.floor((pressPoint.x - 8) / step));
    }
    onClicked: {
        if (scrubbing || keyDown || byKeyboard) return void (scrubbing = false);
        const at = first + Math.floor((pressPoint.x - 8) / step);
        go(at > currentPage ? currentPage + 1 : at < currentPage ? currentPage - 1 : currentPage);
    }
    onReleased: Qt.callLater(() => scrubbing = false)
    Keys.onLeftPressed: go(currentPage - 1)
    Keys.onRightPressed: go(currentPage + 1)
    SGlass {
        id: glass
        anchors.fill: parent; radius: height / 2; shadow: false
        backdrop: root.backdrop; blurRadius: 14
        readonly property bool wanted: root.backgroundStyle === "prominent" || (root.backgroundStyle === "automatic" && (root.hovered || root.down || root.focusVisible))
        opacity: wanted ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: Theme.duration(160) } }
        SFocusRing { shown: root.focusVisible; targetRadius: 12 }
    }
    Item {
        x: 8; width: root.seen * root.step; height: parent.height
        clip: root.count > root.most
        Repeater {
            model: root.count
            Item {
                id: dot
                required property int index
                readonly property real near: Math.max(0, 1 - Math.abs(root.place - index))
                readonly property string icon: root.icons[index] ?? ""
                readonly property bool small: root.count > root.most && ((index === root.first && index > 0) || (index === root.first + root.most - 1 && index < root.count - 1))
                x: (index - root.first) * root.step
                width: root.step; height: parent.height
                Behavior on x { enabled: root.count > root.most && !Theme.reduceMotion; SSpring { response: 0.3 } }
                Rectangle { anchors.centerIn: parent; visible: dot.icon === ""; width: height + 5 * dot.near; height: 7; radius: 3.5; scale: dot.small ? 0.6 : 1; color: Theme.mix(Theme.label3, Theme.label, dot.near); Behavior on scale { SSpring { epsilon: 0.001 } } }
                SIcon { anchors.centerIn: parent; visible: dot.icon !== ""; name: dot.icon; size: 12; filled: true; color: Theme.mix(Theme.label3, Theme.label, dot.near) }
            }
        }
    }
}
