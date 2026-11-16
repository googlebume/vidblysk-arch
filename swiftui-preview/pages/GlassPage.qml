import QtQuick
import QtQuick.Effects
import "../kit"

SPage {
    id: page
    title: "Скло й матеріали"
    lead: "Тягни й прокручуй картинку під склом, перетягуй самі шматки скла, натискай їх."
    property int taps: 0

    /** A photo-like landscape. Wider than its window: drag it or scroll it */
    component Scene: Item {
        id: scene
        property alias picture: view // The backdrop for glass
        property int hour: 0 // 0: sunset, 1: day, 2: night
        property real start: 0.3
        property real down: 0.3 // How low in the picture, 0.5: the lights of the village
        readonly property var sky: [["#3a2c6e", "#d6567a", "#ffb36b"], ["#2f7fd8", "#8fc8f5", "#eaf6ff"], ["#060b26", "#1c2a63", "#4c5fa8"]][hour]
        readonly property var land: [["#7a3f6b", "#4b2a55", "#24183a"], ["#6fa876", "#3f7d55", "#1f5138"], ["#24356e", "#172350", "#0b1230"]][hour]
        width: parent?.width ?? 0
        height: 260
        Rectangle {
            id: view
            anchors.fill: parent
            radius: Theme.radius.card
            color: "transparent"
            clip: true
            layer.enabled: true // Round corners
            layer.effect: MultiEffect { maskEnabled: true; maskSource: rounded; maskThresholdMin: 0.5; maskSpreadAtMin: 1; autoPaddingEnabled: false }
            Flickable {
                id: flick
                anchors.fill: parent
                contentWidth: width * 1.8; contentHeight: height * 1.5
                contentX: width * scene.start; contentY: height * scene.down
                activeFocusOnTab: true
                Keys.onLeftPressed: flick(900, 0)
                Keys.onRightPressed: flick(-900, 0)
                Keys.onUpPressed: flick(0, 900)
                Keys.onDownPressed: flick(0, -900)
                Accessible.role: Accessible.Graphic
                Accessible.name: "Краєвид, його можна тягнути"
                Rectangle {
                    id: ground
                    width: flick.contentWidth; height: flick.contentHeight
                    gradient: Gradient { GradientStop { position: 0; color: scene.sky[0] } GradientStop { position: 0.42; color: scene.sky[1] } GradientStop { position: 0.68; color: scene.sky[2] } }
                    Rectangle { x: parent.width * 0.52; y: parent.height * 0.22; width: 90; height: 90; radius: 45; color: scene.hour === 2 ? "#e8ecff" : "#fff3cf" }
                    Repeater { // Clouds or stars
                        model: 26
                        Rectangle { required property int index; readonly property real r: Math.abs(Math.sin(index * 12.9898) * 43758.5453) % 1; readonly property real q: Math.abs(Math.sin(index * 78.233) * 12543.123) % 1
                            x: r * ground.width; y: q * ground.height * 0.45; width: scene.hour === 2 ? 3 : 40 + q * 130; height: scene.hour === 2 ? 3 : 5 + r * 9; radius: height / 2; color: "#ffffff"; opacity: scene.hour === 2 ? 0.4 + r * 0.6 : 0.14 + r * 0.3 }
                    }
                    Repeater { // Three ranges of hills
                        model: 3
                        Canvas {
                            id: hill
                            required property int index
                            readonly property color ink: scene.land[index]
                            y: ground.height * (0.44 + index * 0.14); width: ground.width; height: ground.height - y
                            onInkChanged: requestPaint()
                            onPaint: {
                                const c = getContext("2d"); c.reset(); c.fillStyle = ink; c.beginPath(); c.moveTo(0, height);
                                for (let x = 0; x <= width; x += 8) c.lineTo(x, 46 + Math.sin(x / (90 - index * 14) + index * 2) * (26 - index * 6) + Math.sin(x / 37 + index) * 9);
                                c.lineTo(width, height); c.fill();
                            }
                        }
                    }
                    Repeater { // Windows of a village, small bright details show how the glass bends
                        model: 34
                        Rectangle { required property int index; x: 30 + index * (ground.width - 60) / 34 + (index % 3) * 6; y: ground.height * 0.8 + (index % 4) * 11; width: 12; height: 9; radius: 1.5; color: ["#ffe08a", "#ff9f5a", "#ffffff"][index % 3] }
                    }
                }
            }
        }
        Rectangle { id: rounded; anchors.fill: parent; radius: Theme.radius.card; visible: false; layer.enabled: true }
        default property alias over: layer.data
        Item { id: layer; anchors.fill: parent }
    }
    component Word: SText { anchors.centerIn: parent; emphasized: true }

    SExample {
        title: "GlassEffectContainer(spacing:)"
        note: "Перетягуй, кидай об край, зводь і розводь. Краплі зливаються ближче за spacing, розтягуються від швидкості, шийка тоншає й рветься, кінці відскакують."
        padding2: 0
        Scene {
            id: s3
            start: 0.45; down: 0.42; height: 400
            SGlassContainer {
                id: drops
                objectName: "drops"
                anchors.fill: parent; anchors.margins: 18; backdrop: s3.picture; spacing: 24
                component Drop: SGlassShape { draggable: true; interactive: true }
                Drop { x: 50; y: 90; width: 132; height: 132; label: "Крапля 1"; SIcon { anchors.centerIn: parent; name: "water_drop"; size: 48; filled: true } }
                Drop { x: 198; y: 116; width: 92; height: 92; label: "Крапля 2"; SIcon { anchors.centerIn: parent; name: "sunny"; size: 34; filled: true } }
                Drop { x: 304; y: 130; width: 190; height: 66; label: "Крапля 3"; SText { anchors.centerIn: parent; text: "Тягни мене"; style: "title3"; emphasized: true } }
                Drop { readonly property bool wide: s3.width > 720; x: wide ? 540 : 250; y: wide ? 60 : 254; width: wide ? 130 : 108; height: width; radius: 34; glassTint: Theme.purple; label: "Крапля 4"; SText { anchors.centerIn: parent; text: ".tint"; style: "title3"; emphasized: true; color: Theme.increaseContrast ? Theme.onColor(Theme.purple) : "#ffffff" } }
                Drop { x: 430; y: 246; width: 64; height: 64; label: "Крапля 5"; SIcon { anchors.centerIn: parent; name: "favorite"; size: 26; filled: true } }
                Drop { x: 516; y: 256; width: 44; height: 44; label: "Крапля 6"; SIcon { anchors.centerIn: parent; name: "star"; size: 20; filled: true } }
            }
        }
        Item {
            width: parent.width; height: 48
            Row {
                x: 18; anchors.verticalCenter: parent.verticalCenter; spacing: 10
                SText { text: "spacing"; anchors.verticalCenter: parent.verticalCenter }
                Repeater { model: [0, 12, 24, 48]; SButton { required property int modelData; text: String(modelData); toggled: drops.spacing === modelData; onTriggered: drops.spacing = modelData } }
            }
        }
    }
    SExample {
        title: ".buttonStyle(.glass), .glassProminent"
        note: "Натисни й потягни, не відпускаючи. Сусідні кнопки стають одним тілом, шийка між ними ламає ту саму картинку."
        padding2: 0
        Scene {
            id: s0
            hour: 2; start: 0.2; down: 0.5; height: 170
            Row {
                anchors.centerIn: parent; spacing: 8
                Repeater {
                    model: [["Назад", "chevron_left", "glass"], ["", "favorite", "glass"], ["Зберегти", "", "glassProminent"], ["", "ios_share", "glass"], ["Далі", "", "glass"]]
                    SButton { required property var modelData; text: modelData[0]; icon: modelData[1]; label: modelData[0] || modelData[1]; buttonStyle: modelData[2]; borderShape: modelData[0] ? "capsule" : "circle"; controlSize: "extraLarge"; backdrop: s0.picture; onTriggered: page.taps++ }
                }
            }
        }
    }
    SExample {
        title: ".glassEffect(.regular / .clear / .identity, in: shape)"
        note: "regular розмиває й лишає текст читабельним, clear майже прозоре й пасує лише над яскравим зображенням, identity не малює нічого. Колір означає головну дію."
        padding2: 0
        Scene {
            id: s1
            down: 0.46
            Flow {
                anchors.centerIn: parent; width: Math.min(parent.width - 40, 640); spacing: 16
                Repeater {
                    model: [["regular", "transparent"], ["clear", "transparent"], ["identity", "transparent"], ["tint(.blue)", Theme.blue], ["tint(.orange)", Theme.orange], ["clear.tint(.pink)", Theme.pink]]
                    Item {
                        id: one
                        required property var modelData
                        width: 200; height: 64
                        SGlass { anchors.fill: parent; backdrop: s1.picture; radius: 32; tint: one.modelData[1]; variant: one.modelData[0].split(".")[0].replace(/\(.*/, "").replace("tint", "regular") }
                        Word { text: "." + one.modelData[0]; color: one.modelData[1] !== "transparent" ? Theme.onColor(one.modelData[1]) : one.modelData[0] === "regular" || (one.modelData[0] === "clear" && (Theme.reduceTransparency || Theme.increaseContrast)) ? Theme.label : "#ffffff" }
                    }
                }
            }
        }
    }
    SExample {
        title: ".glassEffect(.regular.interactive())"
        note: "Під вказівником скло роздувається й світиться з місця натиску. Працюють Пробіл і Return."
        padding2: 0
        Scene {
            hour: 1; height: 190; down: 0.5
            id: s2
            SGlassContainer {
                anchors.fill: parent; backdrop: s2.picture; spacing: 12
                Row {
                    anchors.centerIn: parent; spacing: 24
                    SGlassShape { width: 150; height: 52; interactive: true; label: "Капсула"; onClicked: page.taps++; Word { text: "Капсула" } }
                    SGlassShape { width: 64; height: 64; interactive: true; label: "Коло"; onClicked: page.taps++; SIcon { anchors.centerIn: parent; name: "favorite"; size: 26; filled: true } }
                    SGlassShape { width: 130; height: 64; radius: 16; interactive: true; glassTint: Theme.accent; label: "Прямокутник"; onClicked: page.taps++; Word { text: "rect(16)"; color: Theme.accentInk } }
                    SGlassShape { width: 110; height: 52; interactive: true; enabled: false; label: "Недоступна"; Word { text: "disabled" } }
                }
            }
        }
        result: `Натискань: ${page.taps}`
    }
    SExample {
        title: ".glassEffectID(_:in:), .glassEffectTransition(.matchedGeometry)"
        note: "Одна кнопка перетікає в ряд і назад. Натисни знову на півдорозі."
        padding2: 0
        Scene {
            id: s4
            hour: 2; height: 190
            SGlassContainer {
                id: morph
                objectName: "morph"
                property bool open: false
                anchors.fill: parent; backdrop: s4.picture; spacing: 12
                Row {
                    anchors.centerIn: parent; spacing: 14
                    Repeater {
                        model: [["edit", "Олівець"], ["ink_highlighter", "Маркер"], ["ink_eraser", "Гумка"]]
                        SGlassShape { required property var modelData; width: 56; height: 56; shown: morph.open; morphsFrom: source; interactive: true; label: modelData[1]; onClicked: page.taps++; SIcon { anchors.centerIn: parent; name: parent.parent.modelData[0]; size: 24 } }
                    }
                    SGlassShape {
                        id: source
                        width: 56; height: 56; interactive: true; glassTint: morph.open ? "transparent" : Theme.accent
                        label: morph.open ? "Згорнути" : "Розгорнути"
                        onClicked: morph.open = !morph.open
                        SIcon { anchors.centerIn: parent; name: "add"; size: 28; color: morph.open ? Theme.label : Theme.accentInk; rotation: morph.open ? 45 : 0; Behavior on rotation { SSpring { response: 0.4; dampingFraction: 0.7 } } }
                    }
                }
            }
        }
    }
    SExample {
        title: ".glassEffectUnion(id:namespace:), .materialize, .identity"
        note: "Кнопки з одним id мають спільне скло. Поруч два інші переходи: materialize росте з нічого, identity з’являється одразу."
        padding2: 0
        Scene {
            id: s5
            hour: 1; height: 190; start: 0.1
            SGlassContainer {
                id: unions
                property bool both: true
                anchors.fill: parent; backdrop: s5.picture; spacing: 16
                Row {
                    anchors.centerIn: parent; spacing: 28
                    Row {
                        Repeater { model: ["sunny", "rainy", "ac_unit"]; SGlassShape { required property string modelData; width: 54; height: 54; unionID: "weather"; interactive: true; label: modelData; onClicked: page.taps++; SIcon { anchors.centerIn: parent; name: parent.parent.modelData; size: 24 } } }
                    }
                    SGlassShape { width: Math.max(120, 94 * Theme.textScale); height: 54; shown: unions.both; Word { text: "materialize" } }
                    SGlassShape { width: 100; height: 54; shown: unions.both; transition: "identity"; Word { text: "identity" } }
                }
            }
            SButton { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 14 } text: unions.both ? "Сховати" : "Показати"; buttonStyle: "glass"; backdrop: s5.picture; onTriggered: unions.both = !unions.both }
        }
    }
    SExample {
        title: ".background(.ultraThinMaterial … .ultraThickMaterial, .bar)"
        note: "Матеріали для шару вмісту: лише розмиття, без заломлення й світла по краю. Написи на них беруть колір з тла (vibrancy), чотири рівні."
        padding2: 0
        Scene {
            id: s6
            height: 330
            Grid {
                anchors.centerIn: parent; columns: s6.width > 760 ? 3 : 2; spacing: 14
                Repeater {
                    model: ["ultraThin", "thin", "regular", "thick", "ultraThick", "bar"]
                    Item {
                        id: plate
                        required property string modelData
                        width: Math.min(220, (s6.width - 60) / parent.columns); height: s6.width > 760 ? 136 : 98
                        SMaterial { id: material; anchors.fill: parent; material: plate.modelData; backdrop: s6.picture }
                        Column {
                            x: 14; y: 10; spacing: s6.width > 760 ? 5 : 1
                            Repeater {
                                model: ["primary", "secondary", "tertiary", "quaternary"]
                                SGlassVibrancy { required property string modelData; required property int index; surface: material; level: modelData; SText { text: parent.parent.index === 0 ? "." + plate.modelData : "." + parent.parent.modelData; style: parent.parent.index === 0 ? "title3" : "body"; emphasized: true } }
                            }
                        }
                    }
                }
            }
        }
    }
    SExample {
        title: ".scrollEdgeEffectStyle(.soft / .hard, for: .top)"
        note: "Прокрути список: під скляною панеллю він розмивається, щоб кнопки лишалися чіткими."
        Repeater {
            model: ["soft", "hard"]
            Item {
                id: edge
                required property string modelData
                width: Math.min(420, (parent.width - 14) / 2); height: 230
                Item {
                    id: scrolled
                    anchors.fill: parent; clip: true
                    Rectangle { anchors.fill: parent; color: Theme.contentBg }
                    ListView {
                        id: rows
                        anchors.fill: parent; topMargin: 52
                        Component.onCompleted: contentY = 30
                        model: 30
                        delegate: Item { required property int index; width: rows.width; height: 34
                            Rectangle { x: 12; anchors.verticalCenter: parent.verticalCenter; width: 22; height: 22; radius: 6; color: Theme.system(["red", "orange", "green", "blue", "purple"][parent.index % 5]) }
                            SText { x: 44; anchors.verticalCenter: parent.verticalCenter; text: "Рядок " + (parent.index + 1) } }
                    }
                }
                SScrollEdge { width: parent.width; height: 50; source: scrolled; style: edge.modelData; amount: Math.max(0, Math.min(1, (rows.contentY + 52) / 20)) }
                SButton { x: 10; y: 9; icon: "chevron_left"; label: "Назад"; buttonStyle: "glass"; borderShape: "circle"; controlSize: "large"; backdrop: scrolled }
                SText { anchors.horizontalCenter: parent.horizontalCenter; y: 17; text: "." + edge.modelData; style: "headline" }
                Rectangle { anchors.fill: parent; color: "transparent"; border.width: 1; border.color: Theme.separator }
            }
        }
    }
    SExample {
        title: ".backgroundExtensionEffect()"
        note: "Краї картинки віддзеркалені й розмиті під бічною панеллю: зміст не ховається, а тло продовжується."
        padding2: 0
        Item {
            id: stage
            width: parent.width; height: 240
            property bool extended: true
            Item {
                id: behind
                anchors.fill: parent; clip: true
                Rectangle { anchors.fill: parent; color: Theme.windowBg }
                SGlassExtension { anchors.fill: parent; picture: hero; visible: stage.extended }
                Scene { id: hero; x: 190; width: stage.width - 190; height: 200; hour: 1 }
            }
            SGlass { x: 10; y: 10; width: 170; height: parent.height - 20; radius: 16; backdrop: behind }
            Column {
                x: 24; y: 26; spacing: 12
                Repeater { model: [["photo_library", "Бібліотека"], ["favorite", "Улюблені"], ["map", "Місця"]]; Row { required property var modelData; spacing: 8; SIcon { name: parent.modelData[0]; size: 18; color: Theme.accent } SText { text: parent.modelData[1] } } }
            }
            SButton { anchors { right: parent.right; bottom: parent.bottom; margins: 12 } text: "Ефект"; toggled: stage.extended; onTriggered: stage.extended = !stage.extended }
        }
    }
    SExample {
        title: "Тіні"
        note: "Чим вище поверхня, тим більша й м’якша тінь."
        Repeater {
            model: [["Картка", "card"], ["Меню", "menu"], ["Аркуш", "sheet"]]
            SState { id: sh; required property var modelData; required property int index; caption: modelData[0]
                Item { width: 180; height: 110
                    SShadow { x: 24; y: 14; width: 130; height: 72; visible: sh.index > 0; radius: surface.radius; blur: [0, 28, 44][sh.index]; offset.y: [0, 8, 14][sh.index]; color: Theme.shadow }
                    Rectangle { id: surface; x: 24; y: 14; width: 130; height: 72; radius: [Theme.radius.card, Theme.radius.popup, Theme.radius.sheet][sh.index]; color: Theme.raisedBg; border.width: 1; border.color: Theme.separator } } }
        }
    }
    SExample {
        title: "accessibilityReduceTransparency, colorSchemeContrast"
        note: "Обидва параметри роблять скло й матеріали суцільними по всій галереї, контраст додає ще й межу. Менше руху прибирає заломлення."
        SToggle { text: "Менше прозорості"; toggleStyle: "switch"; isOn: Theme.reduceTransparency; onToggled: value => { Theme.reduceTransparency = value; isOn = Qt.binding(() => Theme.reduceTransparency); } }
        SToggle { text: "Більше контрасту"; toggleStyle: "switch"; isOn: Theme.increaseContrast; onToggled: value => { Theme.increaseContrast = value; isOn = Qt.binding(() => Theme.increaseContrast); } }
    }
}
