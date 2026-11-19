pragma ComponentBehavior: Bound
import qs
import qs.services
import qs.kit
import qs.modules.common
import QtQuick
import Quickshell

/** The time, in one of the shapes of DesktopWidgets.types.clock. */
WidgetContent {
    id: root
    readonly property string face: options.face ?? "dial"
    readonly property bool medium: size === "medium"
    readonly property bool large: size === "large"
    readonly property var locale: Translation.locale
    readonly property date now: DateTime.clock.date
    readonly property string dayText: capital(now.toLocaleDateString(locale, "dddd"))
    readonly property string dateText: now.toLocaleDateString(locale, "d MMMM")
    readonly property real dialSize: Math.min(width, height)
    function readable(c: color): color { return Theme.mix(c, Theme.label, Theme.dark ? 0.35 : 0.3); } // 4.5 : 1 also over a wallpaper
    function capital(text: string): string { return text.replace(/^./, c => c.toUpperCase()); }

    bare: face === "plain" || face === "cookie"
    fluid: ["digits", "stacked", "plain"].includes(face)
    edgeToEdge: bare || face === "marks"
    summary: [DateTime.time, now.toLocaleDateString(locale, "dddd, d MMMM")].join(", ")
    clickable: true
    onClicked: {
        Persistent.states.sidebar.bottomGroup.tab = 0; // The calendar in BottomWidgetGroup.qml
        Persistent.states.sidebar.bottomGroup.collapsed = false;
        GlobalStates.sidebarRightOpen = true;
    }

    Loader {
        anchors.fill: parent
        anchors.margins: root.bare ? 4 - root.margin : root.edgeToEdge ? -root.margin : 0
        sourceComponent: ({ dial, marks, digits, stacked, calendar, rings, cookie: bareFace, plain: bareFace })[root.face] ?? dial
    }

    // ---- Parts

    component Hand: Rectangle {
        id: hand
        required property real angle
        property real tail: width / 2 // Behind the middle
        x: parent.width / 2 - width / 2
        y: parent.height / 2 - height + tail
        radius: width / 2
        antialiasing: true
        color: Theme.label
        transform: Rotation { origin.x: hand.width / 2; origin.y: hand.height - hand.tail; angle: hand.angle }
    }
    component SecondHand: Loader { // The shell counts seconds only when the menu bar shows them
        id: second
        property real length
        anchors.fill: parent
        active: root.options.seconds ?? false
        sourceComponent: Item {
            SystemClock { id: ticks; precision: SystemClock.Seconds; enabled: second.visible }
            Hand { width: 2; height: second.length * 1.2; tail: second.length * 0.2; color: Theme.orange; angle: ticks.seconds * 6 }
            Rectangle { anchors.centerIn: parent; width: 7; height: 7; radius: 3.5; color: Theme.orange }
        }
    }
    component Dial: Item { // The clock of the date picker. Here nobody turns its hands
        id: dialItem
        property bool seconds: true
        implicitWidth: root.dialSize
        implicitHeight: root.dialSize
        SDateClock {
            anchors.fill: parent
            showsPeriod: false
            enabled: false
            opacity: 1
            selection: root.now
            locale: root.locale
            label: ""
            Accessible.ignored: true
        }
        SecondHand { active: dialItem.seconds && (root.options.seconds ?? false); length: dialItem.width * 0.4 }
    }
    component Beside: Column { // Next to something round in the medium size
        spacing: Math.round(2 * Theme.textScale)
        SText { width: parent.width; text: DateTime.time; font { pixelSize: Math.round(40 * Theme.textScale); features: ({ tnum: 1 }) } weight: 600; fontSizeMode: Text.HorizontalFit; minimumPixelSize: root.smallText }
        SText { width: parent.width; text: root.dayText; style: "title3"; emphasized: true; elide: Text.ElideRight }
        SText { width: parent.width; text: root.dateText; style: "title3"; color: root.secondary; elide: Text.ElideRight }
    }

    // ---- Shapes

    Component {
        id: dial
        Item {
            Dial { id: clockFace; x: root.medium ? 0 : (parent.width - width) / 2; anchors.verticalCenter: parent.verticalCenter }
            Loader {
                active: root.medium
                anchors { left: clockFace.right; leftMargin: root.margin; right: parent.right; verticalCenter: parent.verticalCenter }
                sourceComponent: Beside {}
            }
        }
    }
    Component {
        id: marks
        Item {
            id: plate
            readonly property real inset: Math.round(9 * Theme.textScale)
            readonly property real reach: Math.min(width, height) / 2 - inset
            Repeater { // Along the edge of the widget, whatever its shape
                model: 60
                Rectangle {
                    required property int index
                    readonly property bool hour: index % 5 === 0
                    readonly property point at: plate.edge(index * Math.PI / 30)
                    width: hour ? 3 : 1.5
                    height: Math.round((hour ? 11 : 6) * Theme.textScale)
                    radius: width / 2
                    antialiasing: true
                    color: hour ? Theme.label : root.secondary
                    opacity: hour ? 1 : 0.55
                    x: at.x - width / 2
                    y: at.y - height / 2
                    rotation: Math.atan2(at.x - plate.width / 2, plate.height / 2 - at.y) * 180 / Math.PI
                }
            }
            /** Where a ray from the middle meets the rounded edge */
            function edge(angle: real): point {
                const a = width / 2 - inset - 5, b = height / 2 - inset - 5, r = Math.max(0, root.outerRadius - inset - 5), dx = Math.sin(angle), dy = -Math.cos(angle);
                let far = Math.min(Math.abs(dx) < 1e-6 ? Infinity : a / Math.abs(dx), Math.abs(dy) < 1e-6 ? Infinity : b / Math.abs(dy));
                const cx = a - r, cy = b - r, ux = Math.abs(dx), uy = Math.abs(dy);
                if (far * ux > cx && far * uy > cy) { // In the corner: the circle around (cx, cy)
                    const along = ux * cx + uy * cy;
                    far = along + Math.sqrt(Math.max(0, along * along - cx * cx - cy * cy + r * r));
                }
                return Qt.point(width / 2 + dx * far, height / 2 + dy * far);
            }
            SText {
                visible: root.options.date ?? true
                anchors.horizontalCenter: parent.horizontalCenter
                y: parent.height / 2 + plate.reach * 0.42 - height / 2
                text: `${root.capital(root.locale.standaloneDayName(root.now.getDay(), Locale.ShortFormat))} ${root.now.getDate()}`
                font.pixelSize: root.large ? Theme.textSize("title2") : Theme.textSize("callout")
                emphasized: true
                color: root.secondary
            }
            Hand { width: root.large ? 9 : 5; height: plate.reach * 0.5; angle: (root.now.getHours() % 12) * 30 + root.now.getMinutes() / 2 }
            Hand { width: root.large ? 6 : 4; height: plate.reach * 0.8; angle: root.now.getMinutes() * 6 }
            Rectangle { anchors.centerIn: parent; width: root.large ? 14 : 9; height: width; radius: width / 2; color: Theme.label }
            SecondHand { length: plate.reach * 0.86 }
        }
    }
    component Figures: Item { // Text as large as goes into it. The curves stay sharp at any scale, and nothing is laid out again on the way
        id: figures
        property alias text: glyphs.text
        property alias color: glyphs.color
        property alias weight: glyphs.weight
        property alias shape: ruler.text // What it is measured by: the width does not jump with the minutes
        readonly property rect ink: ruler.tightBoundingRect
        readonly property real wide: ruler.advanceWidth
        readonly property real natural: wide / Math.max(1, ink.height) // Width to height
        readonly property real fit: Math.max(0.01, Math.min(width / Math.max(1, wide), height / Math.max(1, ink.height)))
        TextMetrics { id: ruler; font: glyphs.font; text: figures.text.replace(/\d/g, "0") }
        SText {
            id: glyphs
            font { pixelSize: 100; features: ({ tnum: 1 }) }
            renderType: Text.QtRendering // Not curves: where the parts of a "1" lie over each other they show a seam
            renderTypeQuality: Text.VeryHighRenderTypeQuality
            transformOrigin: Item.TopLeft
            scale: figures.fit
            x: (figures.width - implicitWidth * scale) / 2
            y: (figures.height - figures.ink.height * scale) / 2 - (baselineOffset + figures.ink.y) * scale
        }
    }
    readonly property real line: Math.ceil(Theme.textSize("title3") * 1.3)
    readonly property bool dated: options.date ?? true
    component DateColumn: Column {
        SText { width: parent.width; text: root.dayText; style: "title2"; emphasized: true; fontSizeMode: Text.HorizontalFit; minimumPixelSize: root.smallText; elide: Text.ElideRight }
        SText { width: parent.width; text: root.dateText; style: "title2"; color: root.secondary; fontSizeMode: Text.HorizontalFit; minimumPixelSize: root.smallText; elide: Text.ElideRight }
    }
    Component {
        id: digits
        Item {
            id: sheet
            readonly property var parts: DateTime.time.split(/[: ]/)
            readonly property bool tall: height > width * 1.6 // There one line would be tiny
            readonly property real ratio: tall ? 0.52 : 0.27 // Of the height of the digits to their width, about
            // Where the date goes: into the room that the digits leave
            readonly property real spare: height - width * ratio * (tall ? 2.1 : 1)
            readonly property string date: !root.dated || width < 80 * Theme.textScale ? "" : spare > root.line * 2.6 ? "around"
                : width - height / ratio > 110 * Theme.textScale && height > root.line * 2 ? "beside" : spare > root.line * 0.9 || height > root.line * 4 ? "below" : ""
            readonly property bool roomy: Math.min(width, height) > 220 * Theme.textScale
            readonly property real edge: date === "around" ? (roomy ? Math.ceil(Theme.textSize("title") * 1.3) : root.line) : 0
            readonly property real timeWidth: Math.min(height * line.natural, width - 96 * Theme.textScale - root.margin) // Beside the date
            readonly property real dateWidth: Math.min(width - timeWidth - root.margin, dateWords.implicitWidth)
            readonly property real aside: date === "beside" ? (width - timeWidth - root.margin - dateWidth) / 2 : 0 // Both stand in the middle
            TextMetrics { id: dateWords; font { family: Theme.fontFamily; pixelSize: Theme.textSize("title2"); weight: 600 } text: root.dayText.length > root.dateText.length ? root.dayText : root.dateText; readonly property real implicitWidth: Math.ceil(advanceWidth) + 6 }
            component Words: SText {
                visible: sheet.date === "around"
                width: parent.width
                style: sheet.roomy ? "title" : "title3"
                horizontalAlignment: Text.AlignHCenter
                fontSizeMode: Text.HorizontalFit
                minimumPixelSize: root.smallText
                elide: Text.ElideRight
            }
            Words { text: root.dayText; emphasized: true }
            Item {
                id: middle
                x: sheet.aside
                y: sheet.edge + (sheet.edge > 0 ? 6 : 0)
                width: sheet.date === "beside" ? sheet.timeWidth : parent.width
                height: parent.height - (sheet.date === "below" ? root.line + 4 : y * 2)
                Figures { id: line; visible: !sheet.tall; anchors.fill: parent; text: DateTime.time; weight: 600 }
                Loader {
                    active: sheet.tall
                    anchors.fill: parent
                    sourceComponent: Pair { parts: sheet.parts; color2: Theme.label; weight: 600 }
                }
            }
            Words { anchors.bottom: parent.bottom; text: root.dateText; color: root.secondary }
            Words { visible: sheet.date === "below"; anchors.bottom: parent.bottom; text: root.now.toLocaleDateString(root.locale, "ddd, d MMMM"); color: root.secondary }
            Loader {
                active: sheet.date === "beside"
                anchors.verticalCenter: parent.verticalCenter
                x: sheet.aside + sheet.timeWidth + root.margin
                width: sheet.dateWidth
                sourceComponent: DateColumn {}
            }
        }
    }
    component Pair: Item { // Hours above minutes
        id: pair
        required property var parts
        property color color2: root.readable(Theme.accent)
        property int weight: 700
        readonly property real between: Math.min(height * 0.08, width * 0.12)
        readonly property real each: Math.min((height - between) / 2, width / upper.wide * upper.ink.height)
        Figures { id: upper; y: (pair.height - pair.between) / 2 - pair.each; width: pair.width; height: pair.each; text: (pair.parts[0] ?? "").padStart(2, "0"); weight: pair.weight }
        Figures { y: (pair.height + pair.between) / 2; width: pair.width; height: pair.each; text: pair.parts[1] ?? ""; weight: pair.weight; color: pair.color2 }
    }
    Component {
        id: stacked
        Item {
            id: tower
            readonly property bool beside: root.dated && width - height * 0.8 > 110 * Theme.textScale && height > root.line * 2
            readonly property real pairWidth: beside ? height * 0.8 : width
            readonly property real dateWidth: Math.min(width - pairWidth - root.margin, 150 * Theme.textScale)
            readonly property real aside: beside ? (width - pairWidth - root.margin - dateWidth) / 2 : 0
            Pair { x: tower.aside; width: tower.pairWidth; height: parent.height; parts: DateTime.time.split(/[: ]/) }
            Loader {
                active: tower.beside
                anchors.verticalCenter: parent.verticalCenter
                x: tower.aside + tower.pairWidth + root.margin
                width: tower.dateWidth
                sourceComponent: DateColumn {}
            }
        }
    }
    Component {
        id: calendar
        Item {
            id: both
            readonly property date today: { DateTime.date; return new Date(); } // The days are made anew once a day, not every minute
            Loader {
                active: root.size === "small"
                anchors.fill: parent
                sourceComponent: Item { // No room for a month: today and the time
                    SText { id: week; width: parent.width; text: root.dayText; style: "title3"; emphasized: true; color: root.readable(Theme.accent); fontSizeMode: Text.HorizontalFit; minimumPixelSize: root.smallText }
                    SText { anchors { left: parent.left; leftMargin: -2; verticalCenter: parent.verticalCenter } text: root.now.getDate(); font.pixelSize: Math.round(52 * Theme.textScale); weight: 600 }
                    SText { anchors.bottom: parent.bottom; width: parent.width; text: DateTime.time; style: "title"; emphasized: true; font.features: ({ tnum: 1 }); fontSizeMode: Text.HorizontalFit; minimumPixelSize: root.smallText }
                }
            }
            Loader {
                active: root.medium
                anchors.fill: parent
                sourceComponent: Item {
                    Dial { id: small; anchors.verticalCenter: parent.verticalCenter }
                    WidgetMonth {
                        anchors { left: small.right; leftMargin: root.margin - 4; right: parent.right; rightMargin: -4; top: parent.top; bottom: parent.bottom }
                        today: both.today
                        glassOn: root
                        firstDay: root.locale.firstDayOfWeek % 7
                        locale: root.locale
                        secondary: root.secondary
                        nameSize: root.smallText
                        daySize: Theme.textSize("callout")
                    }
                }
            }
            Loader {
                active: root.large
                anchors.fill: parent
                sourceComponent: Item {
                    SText { id: time; text: DateTime.time; font { pixelSize: Math.round(56 * Theme.textScale); features: ({ tnum: 1 }) } weight: 600; anchors { top: parent.top; topMargin: -8; left: parent.left; leftMargin: -2 } }
                    Column {
                        anchors { left: time.right; leftMargin: root.margin; right: parent.right; verticalCenter: time.verticalCenter }
                        SText { width: parent.width; text: root.dayText; style: "title3"; emphasized: true; horizontalAlignment: Text.AlignRight; elide: Text.ElideRight }
                        SText { width: parent.width; text: root.dateText; style: "title3"; color: root.secondary; horizontalAlignment: Text.AlignRight; elide: Text.ElideRight }
                    }
                    WidgetMonth {
                        anchors { top: time.bottom; topMargin: 4; bottom: parent.bottom; left: parent.left; right: parent.right }
                        today: both.today
                        glassOn: root
                        firstDay: root.locale.firstDayOfWeek % 7
                        locale: root.locale
                        secondary: root.secondary
                        nameSize: root.smallText
                    }
                }
            }
        }
    }
    Component {
        id: rings
        Item {
            WidgetIndicator { // Hours around minutes
                id: turns
                x: root.medium ? 0 : (parent.width - width) / 2
                anchors.verticalCenter: parent.verticalCenter
                width: root.dialSize
                height: width
                shape: "ring"
                glass: true
                widget: root
                value: (root.now.getHours() % 12 * 60 + root.now.getMinutes()) / 720
                Accessible.ignored: true
                WidgetIndicator {
                    anchors.centerIn: parent
                    width: Math.round(turns.width * 0.62)
                    height: width
                    shape: "ring"
                    glass: true
                    widget: root
                    tint: Theme.green
                    value: root.now.getMinutes() / 60
                    Accessible.ignored: true
                }
                SText {
                    visible: !root.medium // There it is beside
                    anchors.centerIn: parent
                    width: turns.width * 0.37
                    horizontalAlignment: Text.AlignHCenter
                    text: DateTime.time
                    font { pixelSize: Math.round(turns.width * 0.15); features: ({ tnum: 1 }) }
                    weight: 600
                    fontSizeMode: Text.HorizontalFit
                    minimumPixelSize: 9
                }
            }
            Loader {
                active: root.medium
                anchors { left: turns.right; leftMargin: root.margin; right: parent.right; verticalCenter: parent.verticalCenter }
                sourceComponent: Beside {}
            }
        }
    }
    Component {
        id: bareFace
        Loader { // Apart: its fonts and shapes are loaded only when they are seen
            id: apart
            Component.onCompleted: setSource(Qt.resolvedUrl("ClockOnWallpaper.qml"), { cookie: root.face === "cookie", sample: root.sample })
            Binding { target: apart.item; property: "cookie"; value: root.face === "cookie" }
        }
    }
}
