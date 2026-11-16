import QtQuick
import "../kit"

SPage {
    id: page
    title: "Контейнери й layout"
    lead: "Рамки з ручкою праворуч можна звужувати: видно, як кожен контейнер ділить місце. Зміни йдуть пружиною, їх можна перебивати."

    /** A frame whose width is changed by the handle */
    component Stage: Item {
        id: stage
        property real share: 1
        property real least: 90
        property real tall: 120
        readonly property real room: Math.max(least, (width - 18) * share)
        default property alias content: inside.data
        width: parent.width; height: tall
        Rectangle { id: inside; width: stage.room; height: parent.height; radius: Theme.radius.control; color: Theme.fill2; border.width: 1; border.color: Theme.separator }
        MouseArea {
            id: grip
            x: stage.room; width: 18; height: parent.height
            hoverEnabled: true; preventStealing: true; cursorShape: Qt.SizeHorCursor
            onPositionChanged: e => { if (pressed) stage.share = Math.max(stage.least / (stage.width - 18), Math.min(1, (mapToItem(stage, e.x, 0).x - 9) / (stage.width - 18))); }
            Rectangle { anchors.centerIn: parent; width: 5; height: 38; radius: 3; color: grip.pressed ? Theme.accent : grip.containsMouse ? Theme.label2 : Theme.label3 }
        }
    }
    component Block: Rectangle {
        property string tone: "blue"
        property string text
        implicitWidth: 56; implicitHeight: 44
        radius: Theme.radius.control
        color: Theme.system(tone)
        SText { anchors.centerIn: parent; text: parent.text; emphasized: true; color: Theme.onColor(parent.color); width: Math.min(implicitWidth, parent.width - 6); elide: Text.ElideRight }
    }
    component Tag: Rectangle {
        property string text
        signal pressed
        implicitWidth: name.implicitWidth + 24; implicitHeight: name.implicitHeight + 12
        radius: height / 2; color: Theme.fill
        SText { id: name; anchors.centerIn: parent; text: parent.text; width: Math.min(implicitWidth, parent.width - 16); elide: Text.ElideRight }
        TapHandler { onTapped: parent.pressed() }
    }

    SExample {
        title: "AnyLayout: HStackLayout, VStackLayout, ZStackLayout, Layout"
        note: "Ті самі шість фігур, змінюється лише правило. flow і radial написані як власний Layout."
        Column {
            width: parent.width; spacing: 14
            Flow {
                width: parent.width; spacing: 12
                SPicker { id: kind; pickerStyle: "segmented"; options: ["hstack", "vstack", "zstack", "flow", "radial"]; selection: "hstack" }
                SPicker { id: line; pickerStyle: "segmented"; options: ["leading", "center", "trailing"]; selection: "center" }
                SSlider { id: gap; width: 150; from: 0; to: 30; value: 10; text: "spacing"; labelsHidden: true }
            }
            Rectangle {
                width: parent.width; height: 330; radius: Theme.radius.control; color: Theme.fill2; clip: true
                SLayout {
                    anchors.centerIn: parent
                    layout: kind.selection
                    alignment: layout === "hstack" ? ({ leading: "top", center: "center", trailing: "bottom" })[line.selection] : line.selection
                    spacing: gap.value
                    proposedWidth: layout === "flow" ? Math.min(260, page.width) : Infinity
                    width: implicitWidth; height: implicitHeight
                    Block { tone: "red"; text: "1"; implicitWidth: 44 } Block { tone: "orange"; text: "2"; implicitHeight: 60 } Block { tone: "yellow"; text: "3"; implicitWidth: 70 }
                    Block { tone: "green"; text: "4"; implicitHeight: 34 } Block { tone: "blue"; text: "5"; implicitWidth: 50 } Block { tone: "purple"; text: "6"; implicitHeight: 40 }
                }
            }
        }
    }
    SExample {
        title: "HStack, Spacer, .layoutPriority, .frame(maxWidth: .infinity)"
        note: "Коли місця мало, першим стискається те, що має найнижчий пріоритет."
        Column {
            width: parent.width; spacing: 12
            Stage {
                tall: 64; least: 200
                SLayout { x: 10; anchors.verticalCenter: parent.verticalCenter; proposedWidth: parent.width - 20; width: implicitWidth; height: implicitHeight; animated: false
                    Block { tone: "teal"; text: "Spacer" ; implicitWidth: 76 } SSpacer {} Block { tone: "teal"; text: "праворуч"; implicitWidth: 90 } }
            }
            Stage {
                tall: 64; least: 200
                SLayout { x: 10; anchors.verticalCenter: parent.verticalCenter; proposedWidth: parent.width - 20; width: implicitWidth; height: implicitHeight; animated: false
                    Block { property int layoutPriority: 1; tone: "indigo"; text: "layoutPriority(1)"; implicitWidth: 190 } Block { property real minimumWidth: 30; tone: "gray"; text: "звичайний пріоритет"; implicitWidth: 240 } Block { property bool flexible: true; property real minimumWidth: 30; tone: "pink"; text: "maxWidth: .infinity"; implicitWidth: 60 } }
            }
        }
    }
    SExample {
        title: ".alignmentGuide(…), alignment: .firstTextBaseline"
        note: "Повзунок зсуває власну лінію вирівнювання середнього блока."
        SLayout {
            alignment: "firstTextBaseline"; spacing: 12
            width: implicitWidth; height: implicitHeight
            SText { text: "Великий"; style: "largeTitle"; emphasized: true } SText { text: "звичайний" } SText { text: "дрібний"; style: "caption"; level: "secondary" }
        }
        Item { width: 20; height: 1 }
        SLayout {
            layout: "vstack"; alignment: "leading"; spacing: 6
            width: implicitWidth; height: implicitHeight
            Block { tone: "mint"; implicitWidth: 120; implicitHeight: 26; text: "leading" }
            Block { tone: "orange"; implicitWidth: 120; implicitHeight: 26; text: "guide"; property var alignmentGuide: d => -guide_.value }
            Block { tone: "mint"; implicitWidth: 120; implicitHeight: 26; text: "leading" }
        }
        SSlider { id: guide_; width: 160; from: 0; to: 90; value: 36 }
    }
    SExample {
        title: "Layout: власний flow layout"
        note: "Натисни мітку, щоб прибрати її. Решта займає місце."
        Column {
            width: parent.width; spacing: 12
            Row { spacing: 8; SButton { text: "Додати"; icon: "add"; intent: "create"; onTriggered: tags.append({ name: ["гори", "море", "кава", "довга назва мітки", "ліс", "джаз"][tags.count % 6] }) } SButton { text: "Перемішати"; icon: "shuffle"; onTriggered: { for (let i = tags.count - 1; i > 0; i--) tags.move(i, Math.floor(Math.random() * (i + 1)), 1); } } }
            Stage {
                tall: Math.max(60, cloud.implicitHeight + 20)
                SLayout {
                    id: cloud
                    x: 10; y: 10; layout: "flow"; alignment: "leading"; proposedWidth: parent.width - 20; width: implicitWidth; height: implicitHeight
                    Repeater { model: ListModel { id: tags; Component.onCompleted: ["Київ", "Львів", "архітектура", "ніч", "вело", "річка Дніпро", "парк", "музей сучасного мистецтва", "їжа"].forEach(n => append({ name: n })) } Tag { required property string name; required property int index; text: name; onPressed: tags.remove(index) } }
                }
            }
        }
    }
    SExample {
        title: "Grid, GridRow, .gridCellColumns, .gridCellAnchor, .gridColumnAlignment"
        Column {
            spacing: 14; width: parent.width
            Flow {
                width: parent.width; spacing: 14
                SPicker { id: gridSide; pickerStyle: "segmented"; options: ["topLeading", "center", "bottomTrailing"]; selection: "center" }
                SToggle { id: wide; text: "gridCellColumns(2)"; toggleStyle: "checkbox"; isOn: true }
                SToggle { id: extra; text: "Ще рядок"; toggleStyle: "checkbox" }
            }
            SGrid {
                alignment: gridSide.selection; width: implicitWidth; height: implicitHeight
                SGridRow { Block { tone: "red"; text: "A" } Block { tone: "orange"; text: "B"; implicitWidth: 110; implicitHeight: 70 } Block { tone: "yellow"; text: "C"; implicitHeight: 30 } }
                SGridRow { Block { tone: "green"; text: wide.isOn ? "дві колонки" : "D"; property int gridCellColumns: wide.isOn ? 2 : 1; property bool flexible: wide.isOn } Block { tone: "teal"; text: "E"; implicitWidth: 90 } }
                Rectangle { implicitHeight: 1; color: Theme.separator }
                SGridRow { visible: extra.isOn; Block { tone: "blue"; text: "F" } Block { tone: "indigo"; text: "G" } Block { tone: "purple"; text: "H" } }
                SGridRow { Block { tone: "pink"; text: "I"; implicitWidth: 40; implicitHeight: 60 } Block { tone: "brown"; text: "anchor"; implicitHeight: 26; property var gridCellAnchor: ({ x: 1, y: 0 }) } Block { tone: "gray"; text: "J" } }
            }
        }
    }
    SExample {
        title: "Grid як форма: підписи по правому краю"
        SGrid {
            verticalSpacing: 10; horizontalSpacing: 10; width: implicitWidth; height: implicitHeight; proposedWidth: Math.min(440, page.width - 120)
            SGridRow { SText { text: "Назва:"; property string gridColumnAlignment: "trailing" } STextField { implicitWidth: 180; property bool flexible: true; text: "Проєкт"; property string gridColumnAlignment: "leading" } }
            SGridRow { SText { text: "Колір акценту:" } SPicker { options: ["Синій", "Рожевий"]; selection: "Синій" } }
            SGridRow { Item { implicitWidth: 1; implicitHeight: 1; property string gridCellUnsizedAxes: "horizontal" } SToggle { text: "Показувати на панелі"; toggleStyle: "checkbox"; isOn: true } }
        }
    }
    SExample {
        title: "LazyVGrid(columns: [GridItem(.adaptive(minimum:))])"
        note: "Кількість колонок залежить від ширини. Клітинки створюються лише поруч із видимим."
        Column {
            width: parent.width; spacing: 12
            Row { spacing: 12; SText { text: "minimum: " + Math.round(least.value); anchors.verticalCenter: parent.verticalCenter; width: 100 } SSlider { id: least; width: 180; from: 40; to: 160; value: 72 } }
            Stage {
                id: gridStage
                tall: 230; least: 120
                SScrollView {
                    id: gridScroll
                    anchors.fill: parent; anchors.margins: 8
                    SLazyVGrid {
                        id: lazy
                        width: parent.width; scroll: gridScroll; cellLength: 60; model: 400
                        columns: [{ adaptive: least.value }]
                        delegate: Rectangle { property int index; radius: Theme.radius.control; color: Theme.mix(Theme.indigo, Theme.teal, (index % 20) / 20); SText { anchors.centerIn: parent; text: parent.index + 1; color: Theme.onColor(parent.color) } }
                    }
                }
            }
        }
        result: `Колонок: ${lazy.perLine}, створено клітинок: ${lazy.lastMade - lazy.firstMade + 1} з 400`
    }
    SExample {
        title: "LazyHGrid(rows: [.fixed(40), .flexible()])"
        SScrollView {
            id: rowsScroll
            width: parent.width; height: 160; axes: "horizontal"
            SLazyVGrid { horizontal: true; height: parent.height; scroll: rowsScroll; model: 120; cellLength: 84; columns: [{ fixed: 40 }, { flexible: 40 }]
                delegate: Rectangle { property int index; radius: Theme.radius.control; color: Theme.system(index % 2 ? "orange" : "pink"); SText { anchors.centerIn: parent; text: parent.index + 1; color: Theme.onColor(parent.color) } } }
        }
    }
    SExample {
        title: "ViewThatFits(in: .horizontal)"
        note: "Береться перший варіант, який уміщується."
        Stage {
            tall: 60; least: 70; share: 0.6
            SViewThatFits {
                anchors { left: parent.left; right: parent.right; margins: 10; verticalCenter: parent.verticalCenter }
                height: implicitHeight
                Row { spacing: 10; SButton { text: "Завантажити все"; icon: "download"; buttonStyle: "borderedProminent" } SText { text: "24 файли, 1,2 ГБ, лишилося 3 хвилини"; anchors.verticalCenter: parent.verticalCenter } }
                Row { spacing: 10; SButton { text: "Завантажити"; icon: "download"; buttonStyle: "borderedProminent" } SText { text: "24 файли"; anchors.verticalCenter: parent.verticalCenter } }
                SButton { icon: "download"; label: "Завантажити"; buttonStyle: "borderedProminent" }
            }
        }
    }
    SExample {
        title: "HSplitView, VSplitView"
        note: "Тягни межі; крайні панелі згортаються, якщо тягнути далі або натиснути двічі. Tab і стрілки, ⇧ більший крок, ↩ згортає."
        Rectangle {
            width: parent.width; height: 300; radius: Theme.radius.control; color: Theme.contentBg; border.width: 1; border.color: Theme.separator
            SSplitView {
                anchors.fill: parent; anchors.margins: 1
                component Area: Item { property string text; property string about; anchors.fill: parent; Column { anchors.centerIn: parent; width: parent.width - 12; SText { text: parent.parent.text; emphasized: true; width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight } SText { text: parent.parent.about; style: "caption"; level: "secondary"; width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight } } }
                SSplitPane { title: "Навігатор"; minimum: 90; ideal: 140; maximum: 240; collapsible: true; Area { text: "Навігатор"; about: "90…240, згортається" } }
                SSplitPane { minimum: 120; layoutPriority: 1
                    SSplitView {
                        anchors.fill: parent; vertical: true
                        SSplitPane { minimum: 60; layoutPriority: 1; Area { text: "Редактор"; about: "забирає зміну розміру" } }
                        SSplitPane { title: "Консоль"; minimum: 50; ideal: 90; collapsible: true; Area { text: "Консоль"; about: "від 50, згортається" } }
                    } }
                SSplitPane { title: "Деталі"; minimum: 80; ideal: 120; collapsible: true; Area { text: "Деталі"; about: "від 80" } }
            }
        }
    }
    SExample {
        title: "ZStack(alignment:), .overlay(alignment:), .background(…)"
        SPicker { id: corner; pickerStyle: "menu"; options: ["topLeading", "top", "topTrailing", "leading", "center", "trailing", "bottomLeading", "bottom", "bottomTrailing"]; selection: "bottomTrailing" }
        SLayout {
            layout: "zstack"; alignment: corner.selection; width: implicitWidth; height: implicitHeight
            Block { tone: "indigo"; implicitWidth: 200; implicitHeight: 130 } Block { tone: "teal"; implicitWidth: 120; implicitHeight: 80 } Block { tone: "yellow"; implicitWidth: 54; implicitHeight: 34; text: "z 3" }
        }
        Rectangle { // background and overlay do not change the size of the view
            width: avatar.width + 24; height: avatar.height + 24; radius: Theme.radius.card; color: Theme.fill
            SIcon { id: avatar; anchors.centerIn: parent; name: "account_circle"; size: 96; filled: true; color: Theme.gray }
            Rectangle { anchors { right: avatar.right; bottom: avatar.bottom; margins: 6 } width: 24; height: 24; radius: 12; color: Theme.green; border.width: 3; border.color: Theme.groupedBg }
        }
    }
    SExample {
        title: ".safeAreaInset(edge:), .safeAreaBar, .ignoresSafeArea"
        SPicker { id: edge; pickerStyle: "segmented"; options: ["top", "bottom", "leading", "trailing"]; selection: "bottom" }
        SToggle { id: under; text: "ignoresSafeArea"; toggleStyle: "checkbox" }
        SToggle { id: barShown; text: "Панель"; toggleStyle: "checkbox"; isOn: true }
        SSafeAreaInset {
            width: parent.width; height: 180
            edge: edge.selection; ignoresSafeArea: under.isOn; shown: barShown.isOn
            bar: Rectangle { implicitWidth: 74; implicitHeight: 46; color: Qt.alpha(Theme.accent, 0.8); SIcon { anchors.centerIn: parent; name: "play_arrow"; filled: true; size: 24; color: Theme.accentInk } }
            Rectangle { anchors.fill: parent; gradient: Gradient { GradientStop { position: 0; color: Theme.purple } GradientStop { position: 1; color: Theme.orange } } SText { anchors.centerIn: parent; text: "Вміст"; style: "title"; emphasized: true; color: Theme.knob } }
        }
    }
    SExample {
        title: ".aspectRatio(_:contentMode:)"
        SPicker { id: mode; pickerStyle: "segmented"; options: ["fit", "fill"]; selection: "fit" }
        SPicker { id: proportion; pickerStyle: "segmented"; options: [{ text: "16:9", tag: 16 / 9 }, { text: "1:1", tag: 1 }, { text: "3:4", tag: 3 / 4 }]; selection: 16 / 9 }
        Item { width: parent.width; height: 1 }
        Repeater {
            model: [[190, 150], [120, 150], [260, 90]]
            Rectangle { required property var modelData; width: modelData[0]; height: modelData[1]; color: Theme.fill
                SAspectRatio { anchors.fill: parent; ratio: proportion.selection; contentMode: mode.selection
                    Rectangle { anchors.fill: parent; radius: 10; gradient: Gradient { GradientStop { position: 0; color: Theme.cyan } GradientStop { position: 1; color: Theme.blue } } SIcon { anchors.centerIn: parent; name: "landscape"; filled: true; size: 36; color: Theme.knob } } } }
        }
    }
    SExample {
        title: ".containerRelativeFrame(.horizontal, count:span:spacing:)"
        Column {
            width: parent.width; spacing: 10
            Row { spacing: 12; SStepper { value: 3; from: 1; to: 6; text: "count"; onValueChanged: strip.parts = value } SToggle { id: two; text: "span 2"; toggleStyle: "checkbox" } }
            SScrollView {
                id: strip
                property int parts: 3
                width: parent.width; height: 90; axes: "horizontal"; scrollTargetBehavior: "viewAligned"; scrollTargetLayout: cards
                Row { id: cards; height: parent.height; spacing: 10
                    Repeater { model: 10; SContainerFrame { required property int index; container: strip; count: strip.parts; span: two.isOn && index === 0 ? Math.min(2, strip.parts) : 1; spacing: 10; Rectangle { anchors.fill: parent; radius: Theme.radius.card; color: Theme.system(["red", "orange", "yellow", "green", "teal"][parent.index % 5]) } } } }
            }
        }
    }
    SExample {
        title: "ConcentricRectangle, .containerShape(…)"
        note: "Тягни плашку: кут, що ближчий до краю контейнера, заокруглюється так, щоб центри дуг збігалися."
        Rectangle {
            id: shell
            width: Math.min(parent.width, 380); height: 220
            radius: outer.value
            color: Theme.fill; border.width: 1; border.color: Theme.controlBorder
            SConcentric {
                id: inner
                container: shell; minimum: 6
                x: 14; y: 14; width: 170; height: 100
                color: Theme.accent
                SText { anchors.centerIn: parent; text: Math.round(inner.topLeftRadius) + " / " + Math.round(inner.bottomRightRadius); color: Theme.accentInk; emphasized: true }
                DragHandler { xAxis { minimum: 0; maximum: shell.width - inner.width } yAxis { minimum: 0; maximum: shell.height - inner.height } }
            }
        }
        Column { spacing: 8; SText { text: "Радіус контейнера: " + Math.round(outer.value) } SSlider { id: outer; width: 180; from: 0; to: 80; value: 44 } }
    }
    SExample {
        title: ".padding, .offset, .position, .fixedSize"
        note: "padding змінює розмір, offset зсуває лише картинку: контур показує місце, яке лишилося за нею."
        Column { spacing: 8; SText { text: "padding " + Math.round(pad.value) } SSlider { id: pad; width: 160; from: 0; to: 30; value: 12 } SText { text: "offset x " + Math.round(off.value) } SSlider { id: off; width: 160; from: -30; to: 60; value: 24 } }
        Rectangle { width: padded.implicitWidth + pad.value * 2; height: padded.implicitHeight + pad.value * 2; color: Qt.alpha(Theme.accent, 0.25); radius: 6; Block { id: padded; x: pad.value; y: pad.value; text: "padding"; implicitWidth: 80 } }
        Item { width: 150; height: 60
            Rectangle { width: 80; height: 44; color: "transparent"; radius: Theme.radius.control; border.width: 1; border.color: Theme.label3 }
            Block { text: "offset"; tone: "orange"; implicitWidth: 80; transform: Translate { x: off.value } } }
        Rectangle { width: 120; height: 60; color: Theme.fill; radius: 6; clip: true; SText { x: 8; width: 60; anchors.verticalCenter: parent.verticalCenter; text: "без fixedSize текст обрізається"; elide: Text.ElideRight } }
        Rectangle { width: 60; height: 60; color: Theme.fill; radius: 6; SText { x: 8; anchors.verticalCenter: parent.verticalCenter; text: "fixedSize не зважає на рамку" } }
    }
}
