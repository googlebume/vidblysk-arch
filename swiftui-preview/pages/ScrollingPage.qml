import QtQuick
import "../kit"

SPage {
    id: page
    title: "ScrollView"
    lead: "Колесо, два пальці, клавіші: Пробіл, Page Up, Page Down, Home, End, стрілки. З ⌘ стрілки ведуть до краю."

    component Line: Rectangle {
        required property int index
        width: parent?.width ?? 0; height: 44; radius: Theme.radius.control
        color: Theme.fill2
        SText { x: 12; anchors.verticalCenter: parent.verticalCenter; text: "Рядок " + (parent.index + 1) }
    }
    component Card: Rectangle {
        required property int index
        width: 150; height: 110; radius: Theme.radius.card
        readonly property string tone: ["red", "orange", "yellow", "green", "mint", "teal", "blue", "indigo", "purple", "pink"][index % 10]
        color: Theme.system(tone)
        SText { anchors.centerIn: parent; text: parent.index + 1; style: "title"; emphasized: true; color: Theme.onColor(parent.color) }
    }
    component Port: SScrollView { id: port_; width: Math.min(270, page.width - 130); height: 230; background: Theme.windowBg; contentMargins: ({ top: 8, bottom: 8 }); property real startAt: 0; Timer { interval: 120; running: port_.startAt > 0; onTriggered: port_.scrollToPoint(0, port_.startAt, false) } }

    SExample {
        title: ".scrollIndicators(…)"
        note: "Смуга з’являється під час руху, ширшає під вказівником і зникає. Натискання на доріжку гортає сторінку, з ⌥ стрибає на місце."
        Repeater {
            model: [["automatic", "automatic: поверх вмісту"], ["visible", "visible: завжди, на своєму місці"], ["hidden", "hidden"]]
            SState { id: st; required property var modelData; caption: modelData[1]
                Port { id: port; scrollIndicators: st.modelData[0]; Column { x: 8; width: parent.width - 16; spacing: 6; Repeater { model: 24; Line {} } } Component.onCompleted: Qt.callLater(scrollIndicatorsFlash) } }
        }
        SState { caption: ".scrollDisabled(true)"; Port { height: 100; scrollDisabled: true; Column { x: 8; width: parent.width - 16; spacing: 6; Repeater { model: 6; Line {} } } } }
    }
    SExample {
        title: ".scrollPosition(…), ScrollViewReader, .onScrollGeometryChange, .onScrollPhaseChange"
        Column {
            width: parent.width; spacing: 10
            Flow {
                width: parent.width; spacing: 8
                SButton { text: "Угору"; icon: "vertical_align_top"; onTriggered: reader.scrollToEdge("top") }
                SButton { text: "До 20, центр"; onTriggered: reader.scrollTo(readerList.children[19], 0.5, true) }
                SButton { text: "До 40, знизу"; onTriggered: reader.scrollTo(readerList.children[39], 1, true) }
                SButton { text: "Униз"; icon: "vertical_align_bottom"; onTriggered: reader.scrollToEdge("bottom") }
                SButton { text: "Показати смуги"; onTriggered: reader.scrollIndicatorsFlash() }
            }
            SScrollView {
                id: reader
                width: parent.width; height: 210; background: Theme.windowBg; contentMargins: ({ top: 8, bottom: 8 })
                Column { id: readerList; x: 8; width: parent.width - 16; spacing: 6; Repeater { model: 60; Line { opacity: 0.35 + 0.65 * reader.visibleFraction(this) } } }
            }
        }
        result: `contentOffset.y: ${Math.round(reader.contentOffsetY)} з ${Math.round(reader.vertical.maximum)}, фаза: ${reader.scrollPhase}`
    }
    SExample {
        title: ".scrollTargetBehavior(.paging), .scrollTargetBehavior(.viewAligned)"
        note: "Де б не закінчився рух, він зупиниться на межі сторінки або картки. Картки можна тягнути."
        Column {
            width: parent.width; spacing: 14
            SScrollView {
                id: pager
                width: parent.width; height: 130; axes: "horizontal"; scrollTargetBehavior: "paging"; dragWithMouse: true; scrollIndicators: "hidden"
                Row { height: parent.height; Repeater { model: 5; Item { required property int index; width: pager.width; height: 130; Card { anchors.fill: parent; anchors.margins: 4; index: parent.index + 3 } } } }
            }
            SPageControl { anchors.horizontalCenter: parent.horizontalCenter; count: 5; backgroundStyle: "prominent"; progress: pager.width > 0 ? pager.contentOffsetX / pager.width : 0; currentPage: Math.max(0, Math.min(4, Math.round(progress))); onPicked: p => pager.scrollToPoint(p * pager.width, 0, true) }
            SScrollView {
                id: aligned
                width: parent.width; height: 118; axes: "horizontal"; scrollTargetBehavior: "viewAligned"; scrollTargetLayout: alignedRow; dragWithMouse: true
                contentMargins: ({ leading: 16, trailing: 16 })
                Row { id: alignedRow; spacing: 12; Repeater { model: 14; Card {} } }
            }
        }
    }
    SExample {
        title: ".scrollTransition { content, phase in … }"
        note: "Картка знає, наскільки вона вийшла за край."
        SScrollView {
            id: flowing
            width: parent.width; height: 170; axes: "horizontal"; dragWithMouse: true; scrollIndicators: "hidden"
            contentMargins: ({ leading: 20, trailing: 20 })
            Row {
                y: 20; spacing: 14
                Repeater {
                    model: 16
                    Item {
                        id: place
                        required property int index
                        readonly property real phase: flowing.transitionPhase(place)
                        width: 170; height: 130
                        Card { anchors.fill: parent; index: place.index; opacity: 1 - Math.abs(place.phase) * 0.7
                            scale: Theme.reduceMotion ? 1 : 1 - Math.abs(place.phase) * 0.25
                            transform: Rotation { origin.x: 85; origin.y: 65; axis { x: 0; y: 1; z: 0 } angle: Theme.reduceMotion ? 0 : place.phase * -40 } }
                    }
                }
            }
        }
    }
    SExample {
        title: ".scrollEdgeEffectStyle(.soft / .hard), .safeAreaBar(edge:)"
        note: "Вміст іде під панель. soft: він поступово розмивається, hard: рівна плашка з лінією."
        Repeater {
            model: ["soft", "hard", "hidden"]
            SState {
                id: edgeState
                required property string modelData
                caption: "." + modelData
                Port {
                    id: edged
                    scrollEdgeEffectStyle: edgeState.modelData
                    contentMargins: ({ top: 0, bottom: 4 })
                    topBar: Item { implicitHeight: 46; SText { anchors.centerIn: parent; text: "Фото"; style: "headline" } }
                    bottomBar: Item { implicitHeight: 46; SButton { anchors.centerIn: parent; text: "Поділитися"; icon: "ios_share"; buttonStyle: "glass"; backdrop: edged.viewport } }
                    Grid { x: 6; width: parent.width - 12; columns: 3; spacing: 4; Repeater { model: 36; Card { width: (parent.width - 8) / 3; height: width; radius: 6 } } }
                    startAt: 40
                }
            }
        }
    }
    SExample {
        title: "LazyVStack(pinnedViews: .sectionHeaders)"
        note: "Заголовок тримається зверху, доки його не виштовхне наступний."
        Port {
            id: names
            height: 260; contentMargins: ({ bottom: 8 })
            Column { width: parent.width; Repeater { model: ["А", "Б", "В", "Г"]; SScrollSection { id: part; required property string modelData; scroll: names; title: modelData
                Column { x: 8; width: parent.width - 16; spacing: 4; topPadding: 4; bottomPadding: 8; Repeater { model: ({ "А": ["Андрій", "Анна", "Артем", "Аліна"], "Б": ["Богдан", "Борис"], "В": ["Валерія", "Віктор", "Віра", "Василь", "Влада"], "Г": ["Галина", "Гнат", "Григорій"] })[part.modelData]; Rectangle { required property string modelData; width: parent.width; height: 36; color: "transparent"; SText { x: 6; anchors.verticalCenter: parent.verticalCenter; text: parent.modelData } } } } } } }
            startAt: 90
        }
        Column {
            spacing: 8
            SText { text: ".defaultScrollAnchor(.bottom)"; emphasized: true }
            SText { text: "Нове повідомлення лишає розмову внизу."; level: "secondary"; style: "callout" }
            SScrollView {
                width: 280; height: 170; background: Theme.windowBg; defaultScrollAnchor: 1; contentMargins: ({ top: 8, bottom: 8 })
                Column { x: 8; width: parent.width - 16; spacing: 6
                    Repeater { model: ListModel { id: chat; ListElement { mine: false; words: "Ти вже вдома?" } ListElement { mine: true; words: "Ще ні, за пів години" } ListElement { mine: false; words: "Добре, чекаю" } ListElement { mine: true; words: "Щось купити?" } }
                        Item { required property bool mine; required property string words; width: parent.width; height: bubble.height
                            Rectangle { id: bubble; anchors.right: parent.mine ? parent.right : undefined; width: said.implicitWidth + 24; height: said.implicitHeight + 14; radius: Math.min(16, height / 2); color: parent.mine ? Theme.accent : Theme.fill; SText { id: said; anchors.centerIn: parent; text: parent.parent.words; color: parent.parent.mine ? Theme.accentInk : Theme.label } } } } }
            }
            SButton { text: "Надіслати"; icon: "send"; intent: "info"; onTriggered: chat.append({ mine: chat.count % 2 === 0, words: ["Хліб і каву", "Гаразд", "І щось солодке", "Уже біжу"][chat.count % 4] }) }
        }
    }
    SExample {
        title: ".refreshable { … }"
        note: "Потягни список донизу за край (двома пальцями або мишею тут) чи натисни ⌘R."
        Port {
            id: fresh
            property int times: 0
            refreshable: true; dragWithMouse: true
            onRefreshRequested: work.restart()
            Timer { id: work; interval: 1500; onTriggered: { fresh.times++; fresh.refreshing = false; } }
            Column { x: 8; width: parent.width - 16; spacing: 6; Repeater { model: 12; Line {} } }
        }
        Column { spacing: 8; SButton { text: "Оновити"; icon: "refresh"; working: fresh.refreshing; onTriggered: fresh.refresh() } SText { text: "Оновлено разів: " + fresh.times; level: "secondary" } }
    }
    SExample {
        title: "ScrollView([.horizontal, .vertical]), zoom"
        note: "Тягни, щоб рухати. Щипок або ⌘ і колесо змінюють масштаб навколо вказівника, подвійне натискання наближає. Клавіші ⌘+, ⌘−, ⌘0."
        SScrollView {
            id: map
            width: parent.width; height: 280; axes: "both"; dragWithMouse: true
            minimumZoom: 1; maximumZoom: 5
            background: Theme.windowBg
            Item {
                width: Math.max(map.width, 900); height: 520
                Rectangle { anchors.fill: parent; gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: Theme.mix(Theme.teal, Theme.contentBg, 0.4) } GradientStop { position: 1; color: Theme.mix(Theme.green, Theme.contentBg, 0.4) } } }
                Repeater { model: 24; Rectangle { required property int index; x: (index * 137) % 860; y: (index * 89) % 480; width: 18 + index * 5 % 40; height: width; radius: width / 2; color: Theme.system(["red", "orange", "yellow", "purple", "blue"][index % 5]); opacity: 0.85; SText { anchors.centerIn: parent; text: parent.index + 1; style: "caption"; color: Theme.onColor(parent.color) } } }
            }
        }
        Row { spacing: 8; SButton { icon: "remove"; label: "Зменшити"; enabled: map.zoomScale > 1.01; onTriggered: map.zoomTo(map.zoomScale / 1.5, map.width / 2, map.height / 2, true) } SButton { icon: "add"; label: "Збільшити"; enabled: map.zoomScale < 4.99; onTriggered: map.zoomTo(map.zoomScale * 1.5, map.width / 2, map.height / 2, true) } SText { text: Math.round(map.zoomScale * 100) + " %"; anchors.verticalCenter: parent.verticalCenter; level: "secondary" } }
    }
    SExample {
        title: "Вкладене прокручування, .scrollBounceBehavior(…), .contentMargins(…)"
        note: "Рядки гортаються вбік, усе разом вниз. Внутрішній список на своєму кінці віддає рух зовнішньому, але лише для нового жесту."
        Port {
            id: outerScroll
            width: Math.min(420, page.width - 130); height: 300; contentMargins: ({ top: 10, bottom: 10 })
            Column {
                width: parent.width; spacing: 10
                Repeater { model: 3; SScrollView { id: shelf; required property int index; width: parent.width; height: 100; axes: "horizontal"; contentMargins: ({ leading: 12, trailing: 12 }); dragWithMouse: true
                    Row { spacing: 8; Repeater { model: 12; Card { width: 120; height: 92 } } } } }
                SScrollView { x: 12; width: parent.width - 24; height: 130; background: Theme.fill2; Column { width: parent.width; spacing: 4; Repeater { model: 10; Line { height: 34 } } } }
                Line { index: 0; x: 12; width: parent.width - 24 }
            }
        }
        SState { caption: "bounce .always, вміст уміщується"; Port { width: 190; height: 150; scrollBounceBehavior: "always"; dragWithMouse: true; Column { x: 8; width: parent.width - 16; spacing: 6; Repeater { model: 2; Line {} } } } }
        SState { caption: "contentMargins 40, смуга без відступу"; Port { width: 190; height: 150; contentMargins: ({ top: 40, bottom: 40, leading: 20, trailing: 20 }); Column { width: parent.width; spacing: 6; Repeater { model: 8; Line {} } } } }
    }
}
