import QtQuick
import "../kit"
import "../kit/SAnimMath.js" as Anim
import "../kit/SAnimTransitions.js" as T

SPage {
    id: page
    title: "Анімації"
    lead: "Усе можна перервати: натисни кнопку ще раз посеред руху, і він піде далі з тією самою швидкістю. «Повільно» вгорі сповільнює, «Менше руху» замінює рух коротким згасанням."

    // Endless motion only where it can be seen
    function sees(item: Item): bool { return item.y + item.height + 24 > contentY && item.y < contentY + height; }

    component Knob: SAnimSlider { width: 170 * Math.max(1, Theme.textScale * 0.85) }
    component Ball: Rectangle { width: 22; height: 22; radius: 11; color: Theme.accent }

    // ------------------------------------------------------------------------------------------------ Rubber
    component Scene: Rectangle { width: parent?.width ?? 600; radius: Theme.radius.control; color: Theme.fill2; clip: true }

    SExample {
        id: rubber
        title: "SElastic: гума, magnetic"
        note: "Тягни фігури в будь-який бік: вони видовжуються за вказівником, площа не змінюється, а після відпускання вони хитаються. Праворуч досить піднести вказівник ближче."
        Scene {
            id: rubberScene
            readonly property bool wide: width > 640
            height: wide ? 270 : 440
            Row {
                x: rubberScene.wide ? (parent.width / 2 - width) / 2 : (parent.width - width) / 2; y: rubberScene.wide ? (parent.height - height) / 2 : 55
                spacing: 22
                SElastic { id: square; within: rubberScene; radius: 26; Rectangle { width: 110; height: 110; radius: 26; color: Theme.orange; SIcon { anchors.centerIn: parent; name: "touch_app"; size: 48; color: "white" } } }
                SElastic { id: circle; within: rubberScene; softness: 1.5; dampingFraction: 0.22; Rectangle { width: 110; height: 110; radius: 55; color: Theme.pink; SIcon { anchors.centerIn: parent; name: "favorite"; filled: true; size: 48; color: "white" } } }
            }
            Row {
                x: rubberScene.wide ? parent.width / 2 + (parent.width / 2 - width) / 2 : (parent.width - width) / 2; y: rubberScene.wide ? (parent.height - height) / 2 : 285
                spacing: 34
                Repeater {
                    model: [["mail", Theme.blue], ["calendar_month", Theme.red], ["map", Theme.green]]
                    SElastic { required property var modelData; magnetic: true; within: rubberScene; radius: 20; Rectangle { width: 76; height: 76; radius: 20; color: modelData[1]; SIcon { anchors.centerIn: parent; name: modelData[0]; filled: true; size: 36; color: "white" } } }
                }
            }
        }
        SButton { text: "Штовхнути"; icon: "vibration"; onTriggered: { square.nudge(900, 0); circle.nudge(0, -900); } }
    }

    // ------------------------------------------------------------------------------------------------ Genie
    SExample {
        id: genie
        title: "SGenie: вікно в плитку Dock"
        note: "Натисни жовту кнопку вікна або плитку. Натисни ще раз посеред руху: вікно повернеться з того самого місця."
        property string said: "Вікно відкрите"
        Scene {
            id: genieDesk
            height: 400
            Rectangle {
                id: deskWindow
                x: 24; y: 22; width: Math.min(420, parent.width * 0.62); height: 230; radius: 14
                color: Theme.raisedBg; border.width: 1; border.color: Theme.separator
                Row { x: 14; y: 13; spacing: 8
                    Rectangle { width: 13; height: 13; radius: 7; color: Theme.red }
                    SControl { width: 13; height: 13; label: "Згорнути"; onClicked: genieItem.minimized = true
                        Rectangle { anchors.fill: parent; radius: 7; color: Theme.yellow; SFocusRing { shown: parent.parent.focusVisible } } }
                    Rectangle { width: 13; height: 13; radius: 7; color: Theme.green } }
                SText { anchors.horizontalCenter: parent.horizontalCenter; y: 10; text: "Нотатки"; style: "headline" }
                Rectangle { y: 38; width: parent.width; height: 1; color: Theme.separator }
                Column { x: 18; y: 54; width: parent.width - 36; spacing: 12
                    Repeater { model: [0.9, 0.7, 0.82, 0.5]; Rectangle { required property real modelData; width: parent.width * modelData; height: 12; radius: 6; color: Theme.fill } }
                    Row { spacing: 10; Repeater { model: [Theme.teal, Theme.orange, Theme.purple]; Rectangle { required property color modelData; width: 60; height: 44; radius: 9; color: modelData } } } }
            }
            Rectangle {
                id: deskDock
                anchors { bottom: parent.bottom; bottomMargin: 12; horizontalCenter: parent.horizontalCenter }
                width: dockRow.width + 20; height: 68; radius: 20; color: Theme.fill
                Row { id: dockRow; x: 10; y: 10; spacing: 10
                    Repeater {
                        id: deskTiles
                        model: [["folder", Theme.blue, "Файли"], ["mail", Theme.teal, "Пошта"], ["edit_note", Theme.yellow, "Нотатки"]]
                        SControl {
                            id: deskTile
                            required property var modelData
                            required property int index
                            width: 48; height: 48; label: modelData[2]; plate: tileFace
                            onClicked: if (index === 2) genieItem.minimized = !genieItem.minimized; else tileBump.settle()
                            Rectangle { id: tileFace; anchors.fill: parent; radius: 12; color: deskTile.modelData[1]; SIcon { anchors.centerIn: parent; name: deskTile.modelData[0]; filled: true; size: 28; color: "white" } SFocusRing { shown: deskTile.focusVisible } }
                            SShake { id: tileBump; target: deskTile }
                            Connections { target: genieItem; enabled: deskTile.index === 2; function onLanded() { tileBump.settle(); } }
                        }
                    }
                }
            }
            SGenie { id: genieItem; anchors.fill: parent; window: deskWindow; tile: deskTiles.count > 2 ? deskTiles.itemAt(2) : null
                onLanded: genie.said = "Вікно в плитці"
                onRestored: genie.said = "Вікно відкрите" }
        }
        SButton { text: genieItem.minimized ? "Відкрити" : "Згорнути"; icon: genieItem.minimized ? "open_in_full" : "remove"; buttonStyle: "borderedProminent"; onTriggered: genieItem.minimized = !genieItem.minimized }
        result: said
    }

    // ------------------------------------------------------------------------------------------------ Tilt
    SExample {
        title: "SParallaxTilt: нахил за вказівником"
        note: "Поводь вказівником над карткою: вона нахиляється, світло йде за ним, а шари рухаються з різною швидкістю."
        Scene {
            height: posters.height + 60
            Flow {
                id: posters
                readonly property int fit: Math.min(3, Math.floor((parent.width - 60 + 30) / 220))
                anchors.horizontalCenter: parent.horizontalCenter; y: 30
                width: fit * 220 - 30; spacing: 30
                Repeater {
                    model: [["Космос", "rocket_launch", Theme.indigo, Theme.purple], ["Море", "sailing", Theme.blue, Theme.teal], ["Гори", "landscape", Theme.orange, Theme.pink]]
                    SParallaxTilt {
                        id: poster
                        required property var modelData
                        required property int index
                        visible: index < posters.fit // One whole row at any width
                        width: 190; height: 240; radius: 22
                        Rectangle {
                            anchors.fill: parent; radius: 22; clip: true
                            gradient: Gradient { GradientStop { position: 0; color: poster.modelData[3] } GradientStop { position: 1; color: poster.modelData[2] } }
                            Rectangle { width: 150; height: 150; radius: 75; color: "white"; opacity: 0.14; x: 20 + poster.shiftX(-0.7); y: 26 + poster.shiftY(-0.7) }
                            SIcon { name: poster.modelData[1]; filled: true; size: 96; color: "white"; x: 47 + poster.shiftX(1); y: 53 + poster.shiftY(1) }
                            SText { x: 18 + poster.shiftX(0.5); y: 194 + poster.shiftY(0.5); text: poster.modelData[0]; style: "title2"; color: "white" }
                        }
                    }
                }
            }
        }
    }

    // ------------------------------------------------------------------------------------------------ Curves
    SExample {
        id: race
        title: "Animation: linear, easeIn, easeOut, easeInOut, timingCurve, spring, smooth, snappy, bouncy, interactiveSpring, interpolatingSpring"
        note: "Вибери доріжку: її графік праворуч. Синє: справжнє значення, сіре: як ішло б зі спокою. Натисни «Пуск» двічі поспіль: пружини зберігають швидкість, а криві накладаються одна на одну."
        property real duration: 0.8
        property real bounce: 0.3
        property real delay: 0
        property real speed: 1
        property int repeats: 0 // 0 once, 1 three times, 2 forever
        property bool autoreverses: true
        property int chosen: 8
        property bool far: false
        property real time: 0
        property real now: 0
        property real span: 1.2
        property var live: []
        property var ideal: []
        property bool looping: false
        readonly property var kinds: [
            ["linear", d => Anim.linear(d)], ["easeIn", d => Anim.easeIn(d)], ["easeOut", d => Anim.easeOut(d)], ["easeInOut", d => Anim.easeInOut(d)],
            ["timingCurve", d => Anim.timingCurve(0.8, -0.3, 0.2, 1.3, d)], ["spring", (d, b) => Anim.spring(d, b)], ["smooth", d => Anim.smooth(d)],
            ["snappy", d => Anim.snappy(d)], ["bouncy", d => Anim.bouncy(d)], ["interactiveSpring", () => Anim.interactiveSpring()],
            ["interpolatingSpring", (d, b) => { const w = 2 * Math.PI / d; return Anim.interpolatingSpring(w * w, 2 * Anim.dampingFor(b) * w); }]
        ]
        function make(i: int, plain: bool): var {
            let a = kinds[i][1](duration, bounce);
            if (delay > 0) a = a.delay(delay);
            if (speed !== 1) a = a.speed(speed);
            return plain || repeats === 0 ? a : repeats === 1 ? a.repeatCount(3, autoreverses) : a.repeatForever(autoreverses);
        }
        function draw(): void { // The curve from rest
            const a = make(chosen, false), lane = lanes.itemAt(chosen), from = lane?.motion.value ?? 0, to = far ? 1 : 0, start = time;
            const points = [];
            span = Math.max(0.6, start + Math.min(4, a.total * 1.1));
            for (let t = 0; start + t <= span; t += span / 160) points.push([start + t, from + (to - from) * a.at(t)]);
            ideal = points;
        }
        function run(stop: bool): void {
            if (!lanes.itemAt(chosen).motion.running) { time = 0; live = []; }
            far = !far;
            draw();
            for (let i = 0; i < lanes.count; i++) { const m = lanes.itemAt(i).motion; m.animation = make(i, stop); m.target = far ? 1 : 0; }
            looping = !stop && repeats === 2;
        }
        function choose(mode: int): void { if (looping) run(true); repeats = mode; tune(); }
        Connections { target: page; function onContentYChanged() { if (race.looping && !page.sees(race)) race.run(true); } }
        Component.onCompleted: preview()
        function preview(): void { time = 0; live = []; far = true; draw(); far = false; }
        function tune(): void { if (!lanes.itemAt(chosen)?.motion.running) preview(); }
        onChosenChanged: { live = []; if (lanes.itemAt(chosen)?.motion.running) { time = 0; ideal = []; } else preview(); }
        FrameAnimation {
            running: lanes.count > 0 && (lanes.itemAt(race.chosen)?.motion.running ?? false) && page.sees(race)
            onTriggered: {
                race.time += frameTime / Theme.slow;
                if (race.time > race.span) { if (race.repeats === 2) { race.time = 0; race.live = []; race.ideal = []; } else return; }
                race.now = lanes.itemAt(race.chosen).motion.value;
                race.live = race.live.concat([[race.time, race.now]]);
            }
        }
        Column {
            id: laneColumn
            readonly property bool wide: race.width > 760
            width: wide ? (parent.width - 14) * 0.5 : parent.width
            Repeater {
                id: lanes
                model: race.kinds
                SControl {
                    id: lane
                    required property var modelData
                    required property int index
                    readonly property bool on: race.chosen === index
                    property alias motion: motion
                    width: parent.width; height: Math.max(26, name.implicitHeight + 8)
                    label: modelData[0]; role: Accessible.RadioButton
                    Accessible.checked: on
                    onClicked: race.chosen = index
                    Keys.onUpPressed: if (index > 0) { race.chosen = index - 1; lanes.itemAt(index - 1).forceActiveFocus(Qt.TabFocusReason); }
                    Keys.onDownPressed: if (index < lanes.count - 1) { race.chosen = index + 1; lanes.itemAt(index + 1).forceActiveFocus(Qt.TabFocusReason); }
                    SAnimatedValue { id: motion }
                    Rectangle { anchors.fill: parent; radius: Theme.radius.small; color: lane.on ? Qt.alpha(Theme.accent, 0.16) : lane.down ? Theme.fillPressed : lane.hovered ? Theme.fill2 : "transparent"; SFocusRing { shown: lane.focusVisible; gap: -2 } }
                    SText { id: name; x: 8; width: Math.min(150 * Theme.textScale, lane.width * 0.45); anchors.verticalCenter: parent.verticalCenter; text: "." + lane.modelData[0]; style: "callout"; elide: Text.ElideRight; level: lane.on ? "primary" : "secondary" }
                    Item {
                        id: road
                        anchors { left: name.right; right: parent.right; leftMargin: 14; rightMargin: 26; verticalCenter: parent.verticalCenter }
                        height: 14
                        Rectangle { y: 6; width: parent.width; height: 2; radius: 1; color: Theme.track }
                        Rectangle { x: motion.value * (road.width - width); width: 14; height: 14; radius: 7; color: lane.on ? Theme.accent : Theme.gray }
                    }
                }
            }
        }
        Column {
            width: laneColumn.wide ? parent.width - laneColumn.width - 14 : parent.width
            SAnimGraph {
                width: parent.width; height: laneColumn.wide ? Math.max(230, laneColumn.height) : 220
                span: race.span; low: -0.35; high: 1.35
                lines: [{ points: race.ideal, color: Theme.gray, name: "зі спокою", thin: true }, { points: race.live, color: Theme.accent, name: "." + race.kinds[race.chosen][0] + " насправді" }]
                cursor: race.live.length ? race.time : -1
                cursorValue: race.now
            }
        }
        Flow {
            width: parent.width; spacing: 18
            Knob { label: "duration, response"; value: race.duration; from: 0.15; to: 2; unit: " с"; onEdited: v => { race.duration = v; race.tune(); } }
            Knob { label: "bounce (.spring)"; value: race.bounce; from: -0.6; to: 0.9; onEdited: v => { race.bounce = v; race.tune(); } }
            Knob { label: ".delay"; value: race.delay; from: 0; to: 1; unit: " с"; onEdited: v => { race.delay = v; race.tune(); } }
            Knob { label: ".speed"; value: race.speed; from: 0.25; to: 3; unit: "×"; onEdited: v => { race.speed = v; race.tune(); } }
        }
        Flow {
            width: parent.width; spacing: 8
            SButton { text: race.looping ? "Зупинити" : "Пуск"; icon: race.looping ? "stop" : "play_arrow"; buttonStyle: "borderedProminent"; onTriggered: race.run(race.looping) }
            SButton { text: "один раз"; toggled: race.repeats === 0; onTriggered: race.choose(0) }
            SButton { text: ".repeatCount(3)"; toggled: race.repeats === 1; onTriggered: race.choose(1) }
            SButton { text: ".repeatForever()"; toggled: race.repeats === 2; onTriggered: race.choose(2) }
            SButton { text: "autoreverses"; icon: "swap_horiz"; toggled: race.autoreverses; enabled: race.repeats > 0; onTriggered: { race.autoreverses = !race.autoreverses; race.tune(); } }
        }
    }

    // ------------------------------------------------------------------------------------------------ The exact spring
    SExample {
        id: exact
        title: "Spring: SSpringValue і SSpring"
        note: "SSpringValue рахує формулу пружини, SSpring іде кроками Qt по 16 мс. SSpring трохи випереджає криву, але вилітає за ціль так само. Натискай доріжку в різних місцях."
        property real response: 0.5
        property real bounce: 0.3
        readonly property real damping: Anim.dampingFor(bounce)
        readonly property var compared: { // The same steps as in QQuickSpringAnimation
            const w = 2 * Math.PI / Math.max(0.1, response), z = Math.min(1, damping), fade = Math.exp(-z * w * 0.016), c = 1 - fade * fade, k2 = (1 + fade * fade - 2 * fade * Math.cos(w * 0.016 * Math.sqrt(1 - z * z))) / 0.016, real = [], steps = [];
            let x = 0, v = 0, worst = 0, when = 0, top = 0, trueTop = 0;
            for (let t = 0; t <= 1.2; t += 0.008) { const y = 1 + Anim.springStep(-1, 0, t, response, damping)[0]; real.push([t, y]); trueTop = Math.max(trueTop, y); }
            for (let k = 0; k <= 75; k++) {
                const t = k * 0.016, e = x - 1 - Anim.springStep(-1, 0, t, response, damping)[0];
                steps.push([t, x]);
                top = Math.max(top, x);
                if (Math.abs(e) > Math.abs(worst)) { worst = e; when = t; }
                v += k2 * (1 - x) - c * v; // As in SSpring.qml
                x += v * 0.016;
            }
            return { real: real, steps: steps, worst: worst, when: when, top: Math.max(0, top - 1), trueTop: Math.max(0, trueTop - 1) };
        }
        SAnimGraph {
            width: parent.width; height: 210
            span: 1.2; low: -0.1; high: 1.4
            lines: [{ points: exact.compared.real, color: Theme.accent, name: "точна крива, SSpringValue" }, { points: exact.compared.steps, color: Theme.orange, name: "SSpring" }]
        }
        Item {
            id: exactRoad
            width: parent.width; height: 64
            property real goal: 40
            Rectangle { anchors.fill: parent; radius: Theme.radius.control; color: Theme.fill2 }
            SSpringValue { id: trueX; target: exactRoad.goal; response: exact.response; bounce: exact.bounce }
            Ball { x: trueX.value - 11; y: 8 }
            Ball { x: exactRoad.goal - 11; y: 34; color: Theme.orange; Behavior on x { SSpring { response: exact.response; dampingFraction: exact.damping } } }
            STapGesture { onTapped: at => exactRoad.goal = Anim.clamp(at.x, 14, exactRoad.width - 14) }
        }
        Knob { label: "response"; value: exact.response; from: 0.1; to: 1; unit: " с"; onEdited: v => exact.response = v }
        Knob { label: "bounce"; value: exact.bounce; from: -0.5; to: 0.8; onEdited: v => exact.bounce = v }
        SButton { text: "Туди й назад"; icon: "swap_horiz"; onTriggered: exactRoad.goal = exactRoad.goal > exactRoad.width / 2 ? 40 : exactRoad.width - 40 }
        result: `Найбільша різниця: ${(exact.compared.worst * 100).toFixed(1).replace(".", ",").replace("-", "−")} % шляху на ${Math.round(exact.compared.when * 1000)} мс. Виліт за ціль: SSpring ${(exact.compared.top * 100).toFixed(1).replace(".", ",")} %, справжній ${(exact.compared.trueTop * 100).toFixed(1).replace(".", ",")} %.`
    }

    // ------------------------------------------------------------------------------------------------ withAnimation
    SExample {
        id: with_
        title: "withAnimation(_:completionCriteria:_:completion:), withTransaction, .transaction"
        note: "Одна зміна стану рухає все, що від нього залежить. Завершення настає, коли рух сприймається як закінчений, або коли пружина справді стала."
        property bool on: false
        property int finished: 0
        property string state2: "ще не запускали"
        function go(criteria: string): void {
            state2 = "рухається…";
            Anim.withAnimation(Anim.bouncy(0.6), () => on = !on, () => { finished++; state2 = `завершено (${criteria}), разів: ${finished}`; }, criteria);
        }
        Item {
            width: parent.width; height: 84
            SAnimatedValue { id: wx; target: with_.on ? 1 : 0 }
            SAnimatedValue { id: wr; target: with_.on ? 180 : 0 }
            SAnimatedValue { id: ws; target: with_.on ? 64 : 40 }
            Rectangle { x: 10 + wx.value * (parent.width - 84); y: 42 - height / 2; width: ws.value; height: ws.value; radius: 12; rotation: wr.value; color: Theme.mix(Theme.accent, Theme.purple, Anim.clamp(wx.value, 0, 1))
                SIcon { anchors.centerIn: parent; name: "arrow_forward"; size: 22; color: Theme.onColor(parent.color) } }
        }
        SButton { text: "withAnimation(.bouncy)"; buttonStyle: "borderedProminent"; onTriggered: with_.go("logicallyComplete") }
        SButton { text: "criteria: .removed"; onTriggered: with_.go("removed") }
        SButton { text: "без анімації"; onTriggered: { with_.on = !with_.on; with_.state2 = "без анімації: одразу на місці"; } }
        SButton { text: "disablesAnimations"; onTriggered: { Anim.withTransaction({ animation: Anim.bouncy(), disablesAnimations: true }, () => with_.on = !with_.on); with_.state2 = "Transaction вимкнула анімацію"; } }
        result: with_.state2
    }

    // ------------------------------------------------------------------------------------------------ Transitions
    SExample {
        id: transitions
        title: ".transition(…)"
        note: "Натисни плитку або кнопку. Повернута на півдорозі, плитка йде назад тим самим шляхом. asymmetric приходить і йде по-різному."
        property bool all: true
        readonly property var kinds: [
            [".opacity", T.opacity()], [".scale", T.scale()], [".scale(0.5, .topLeading)", T.scale(0.5, [0, 0]).combined(T.opacity())], [".slide", T.slide()],
            [".move(edge: .bottom)", T.move("bottom")], [".push(from: .trailing)", T.push("trailing")], [".offset(x: 40, y: −30)", T.offset(40, -30).combined(T.opacity())],
            [".blurReplace", T.blurReplace()], [".blurReplace(.upUp)", T.blurReplace(true)], [".asymmetric(.scale, .move)", T.asymmetric(T.scale(0.4).combined(T.opacity()), T.move("bottom").combined(T.opacity()))],
            [".move.combined(.opacity)", T.move("top").combined(T.opacity())], ["Transition: своя", T.custom(phase => ({ rotation: phase * 50, scale: 0.4, opacity: 0, x: phase * 40 }))]
        ]
        Repeater {
            id: tiles
            model: transitions.kinds
            SControl {
                id: tile
                required property var modelData
                required property int index
                property bool on: true
                width: 148 * Math.max(1, Theme.textScale * 0.8); height: 112 + tileName.implicitHeight
                label: modelData[0]
                function flip(to: bool): void { Anim.withAnimation(Anim.smooth(0.5), () => on = to); }
                onClicked: flip(!on)
                Rectangle {
                    width: parent.width; height: 104; radius: Theme.radius.control; clip: true
                    color: tile.down ? Theme.fillPressed : tile.hovered ? Theme.fill : Theme.fill2
                    STransition {
                        anchors.centerIn: parent
                        width: 76; height: 60
                        shown: tile.on
                        transition: tile.modelData[1]
                        Rectangle { width: 76; height: 60; radius: 12; color: Theme.system(["blue", "purple", "pink", "orange", "green", "teal"][tile.index % 6])
                            SIcon { anchors.centerIn: parent; name: "image"; size: 26; color: Theme.onColor(parent.color) } }
                    }
                }
                Item { width: parent.width; height: 104; SFocusRing { shown: tile.focusVisible; targetRadius: Theme.radius.control } }
                SText { id: tileName; y: 109; width: parent.width; text: tile.modelData[0]; style: "caption"; level: "secondary"; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight }
            }
        }
        SButton { text: transitions.all ? "Сховати всі" : "Показати всі"; buttonStyle: "borderedProminent"
            onTriggered: { transitions.all = !transitions.all; for (let i = 0; i < tiles.count; i++) tiles.itemAt(i).flip(transitions.all); } }
    }

    // ------------------------------------------------------------------------------------------------ Content transitions
    SExample {
        id: contents
        title: ".contentTransition(.numericText(value:)), .interpolate, .opacity, .symbolEffect(.replace)"
        note: "Крутяться лише цифри, що змінилися: вгору, коли число росте, вниз, коли зменшується."
        property int amount: 1249
        property bool big: false
        property int word: 0
        readonly property var words: ["Завантаження", "Обробка", "Готово"]
        function money(v: int): string { return (v / 100).toFixed(2).replace(".", ","); }
        SState { caption: ".numericText(value:)"; Item { width: 190; height: sum.height; SNumericText { id: sum; text: contents.money(contents.amount); value: contents.amount } } }
        SState { caption: ".interpolate"; Item { width: 190; height: Theme.textSize("largeTitle") * 1.3
            SContentTransition { anchors.verticalCenter: parent.verticalCenter; text: "Вага й розмір"; transition: "interpolate"; fontSize: Theme.textSize(contents.big ? "title" : "body"); fontWeight: contents.big ? 800 : 300; color: contents.big ? Theme.accent : Theme.label } } }
        SState { caption: ".opacity"; Item { width: 150 * Theme.textScale; height: Theme.textSize("largeTitle") * 1.3; SContentTransition { anchors.verticalCenter: parent.verticalCenter; style: "title3"; text: contents.words[contents.word] } } }
        SState { caption: ".symbolEffect(.replace)"; Row { spacing: 12
            SSymbolEffect { name: contents.big ? "pause" : "play_arrow"; filled: true; size: 32 }
            SSymbolEffect { name: contents.big ? "notifications_off" : "notifications"; size: 32; replaceStyle: "upUp" } } }
        Flow {
            width: parent.width; spacing: 8
            SButton { text: "0,01"; icon: "add"; repeats: true; onTriggered: contents.amount++ }
            SButton { text: "0,01"; icon: "remove"; repeats: true; onTriggered: contents.amount = Math.max(0, contents.amount - 1) }
            SButton { text: "Інше число"; icon: "casino"; onTriggered: contents.amount = Math.round(Math.pow(10, 2 + Math.random() * 4)) }
            SButton { text: "Змінити решту"; buttonStyle: "borderedProminent"; onTriggered: { contents.big = !contents.big; contents.word = (contents.word + 1) % 3; } }
        }
    }

    // ------------------------------------------------------------------------------------------------ Matched geometry
    SExample {
        id: matched
        title: ".matchedGeometryEffect(id:in:)"
        note: "Одна підкладка на всі вкладки: вона перелітає до вибраної і бере її розмір."
        property int tab: 0
        Item {
            width: Math.min(parent.width, tabRow.width + 8); height: tabRow.height + 8
            Rectangle { anchors.fill: parent; radius: height / 2; color: Theme.fill }
            SMatchedFrame { source: tabs.count ? tabs.itemAt(matched.tab) : null; Rectangle { anchors.fill: parent; radius: height / 2; color: Theme.accent } }
            Row {
                id: tabRow
                x: 4; y: 4
                Repeater {
                    id: tabs
                    model: ["Усі", "Фотографії", "Відео", "Нещодавно видалені"]
                    SControl {
                        id: tab
                        required property string modelData
                        required property int index
                        width: tabText.implicitWidth + 26; height: tabText.implicitHeight + 12
                        label: modelData; role: Accessible.PageTab
                        onClicked: matched.tab = index
                        SFocusRing { shown: tab.focusVisible; targetRadius: tab.height / 2 }
                        SText { id: tabText; anchors.centerIn: parent; text: tab.modelData; opacity: tab.down ? 0.6 : 1; color: matched.tab === tab.index ? Theme.accentInk : Theme.label; Behavior on color { SFade {} } }
                    }
                }
            }
        }
    }
    SExample {
        id: zoom
        title: ".navigationTransition(.zoom(sourceID:in:)), matchedTransitionSource"
        note: "Картка виростає в сторінку. Схопи її на льоту або потягни відкриту вниз і відпусти: вона піде туди, куди її кинули. Escape теж закриває."
        padding2: 12
        readonly property var cards: [["Карпати", "landscape", "green"], ["Одеса", "sailing", "blue"], ["Львів", "location_city", "orange"]]
        property int chosen: 0
        Item {
            id: stage
            width: parent.width; height: 320
            Keys.onEscapePressed: detail.open = false
            Row {
                anchors.centerIn: parent
                spacing: 14
                Repeater {
                    id: cardList
                    model: zoom.cards
                    SControl {
                        id: card
                        required property var modelData
                        required property int index
                        width: Math.min(170, (stage.width - 40) / 3); height: 130
                        label: modelData[0]
                        opacity: detail.present && zoom.chosen === index && !Theme.reduceMotion ? 0 : 1 // It is the one that flies
                        onClicked: { zoom.chosen = index; detail.source = card; detail.open = true; }
                        scale: down && !Theme.reduceMotion ? 0.97 : 1
                        Behavior on scale { SSpring { response: 0.25; epsilon: 0.001 } }
                        CardFace { anchors.fill: parent; info: card.modelData }
                        SFocusRing { shown: card.focusVisible; targetRadius: Theme.radius.card }
                    }
                }
            }
            SMatchedGeometry {
                id: detail
                anchors.fill: parent
                inset: 6
                onOpenChanged: if (open) stage.forceActiveFocus()
                onClosed: cardList.itemAt(zoom.chosen)?.forceActiveFocus(Qt.MouseFocusReason)
                compact: CardFace { info: zoom.cards[zoom.chosen] }
                detail: Rectangle {
                    color: Theme.raisedBg
                    CardFace { id: cover; width: parent.width; height: parent.height * 0.5; info: zoom.cards[zoom.chosen]; radius: 0 }
                    SText { x: 18; y: cover.height + 14; width: parent.width - 36; text: "Потягни мене вниз"; style: "headline" }
                    SText { x: 18; y: cover.height + 38; width: parent.width - 36; wrapMode: Text.WordWrap; level: "secondary"; text: "Схоплена точка лишається під вказівником, а картка меншає. Легкий рух угору повертає її на місце." }
                    SButton { anchors { right: parent.right; top: parent.top; margins: 12 } icon: "close"; label: "Закрити"; borderShape: "circle"; onTriggered: detail.open = false }
                }
            }
        }
    }
    component CardFace: Rectangle {
        property var info
        radius: Theme.radius.card
        color: Theme.system(info[2])
        clip: true
        SIcon { anchors.centerIn: parent; name: parent.info[1]; size: Math.min(64, parent.height * 0.42); color: Theme.onColor(parent.color); filled: true }
        SText { x: 12; anchors.bottom: parent.bottom; anchors.bottomMargin: 10; text: parent.info[0]; style: "headline"; color: Theme.onColor(parent.color) }
    }

    // ------------------------------------------------------------------------------------------------ Phases
    SExample {
        id: phases
        title: "PhaseAnimator(_:trigger:content:animation:)"
        note: "Ліворуч фази йдуть по колу, доки їх видно. Праворуч натисни: один прохід і назад до першої."
        property int hearts: 0
        SPhaseAnimator { id: loop; phases: ["rest", "up", "turn"]; running: page.sees(phases) && phases.visible; animation: p => p === "up" ? Anim.bouncy(0.6) : Anim.smooth(0.7) }
        SPhaseAnimator { id: once; phases: ["rest", "jump", "land"]; trigger: phases.hearts; animation: p => p === "jump" ? Anim.smooth(0.18) : p === "land" ? Anim.snappy(0.16) : Anim.bouncy(0.4) }
        SState {
            caption: `фаза: ${loop.phase}`
            Item {
                width: 200; height: 110
                SAnimatedValue { id: ly; target: loop.phase === "up" ? -22 : 0 }
                SAnimatedValue { id: lr; target: loop.phase === "turn" ? 90 : 0 }
                SAnimatedValue { id: ls; target: loop.phase === "rest" ? 1 : 1.15 }
                Rectangle { anchors.centerIn: parent; anchors.verticalCenterOffset: ly.value; width: 48; height: 48; radius: 12; rotation: lr.value; scale: ls.value; color: Theme.purple }
            }
        }
        SState {
            caption: `фаза: ${once.phase}, натискань: ${phases.hearts}`
            SControl {
                id: heart
                width: 200; height: 110; label: "Серце"
                onClicked: phases.hearts++
                SAnimatedValue { id: hy; target: once.phase === "jump" ? -26 : 0 }
                SAnimatedValue { id: hs; target: once.phase === "land" ? 0.8 : once.phase === "jump" ? 1.2 : 1 }
                Rectangle { anchors.fill: parent; radius: Theme.radius.control; color: heart.down ? Theme.fillPressed : heart.hovered ? Theme.fill : Theme.fill2; SFocusRing { shown: heart.focusVisible } }
                SIcon { anchors.centerIn: parent; anchors.verticalCenterOffset: hy.value; transform: Scale { origin.x: 24; origin.y: 44; yScale: hs.value; xScale: 2 - hs.value } name: "favorite"; filled: true; size: 48; color: Theme.pink }
            }
        }
    }

    // ------------------------------------------------------------------------------------------------ Keyframes
    SExample {
        id: keys
        title: "KeyframeAnimator, KeyframeTrack: LinearKeyframe, CubicKeyframe, SpringKeyframe, MoveKeyframe"
        note: "Кожна властивість має свою доріжку. Повзунок показує будь-яку мить: KeyframeTimeline.value(time:)."
        property int runs: 0
        property real scrub: -1
        SKeyframeAnimator {
            id: frames
            trigger: keys.runs
            initialValue: ({ y: 0, stretch: 1, angle: 0, shade: 0 })
            tracks: ({
                y: [Anim.linearKeyframe(6, 0.12), Anim.cubicKeyframe(-62, 0.34), Anim.cubicKeyframe(0, 0.3), Anim.springKeyframe(0, 0.5, 0.3, 0.6)],
                stretch: [Anim.cubicKeyframe(0.78, 0.12), Anim.cubicKeyframe(1.18, 0.2), Anim.cubicKeyframe(1, 0.3), Anim.cubicKeyframe(0.86, 0.16), Anim.springKeyframe(1, 0.48, 0.3, 0.5)],
                angle: [Anim.moveKeyframe(0), Anim.linearKeyframe(0, 0.14), Anim.cubicKeyframe(360, 0.6), Anim.moveKeyframe(0)],
                shade: [Anim.linearKeyframe(0, 0.12), Anim.linearKeyframe(1, 0.3), Anim.linearKeyframe(0, 0.4)]
            })
        }
        readonly property var now: scrub >= 0 ? frames.at(scrub) : frames.value
        Item {
            id: hopStage
            width: 200; height: 170
            Rectangle { anchors.fill: parent; radius: Theme.radius.control; color: Theme.fill2 }
            Rectangle { x: 75; y: 142; width: 50; height: 6; radius: 3; color: Theme.shadow; opacity: 0.6; scale: 1 + keys.now.y / 120 }
            Rectangle {
                x: 76; y: 96 + keys.now.y; width: 48; height: 48; radius: 14
                rotation: keys.now.angle
                color: Theme.mix(Theme.orange, Theme.pink, keys.now.shade)
                transform: Scale { origin.x: 24; origin.y: 48; yScale: keys.now.stretch; xScale: 2 - keys.now.stretch }
            }
        }
        SAnimGraph {
            id: trackGraph
            width: Math.max(280, parent.width - hopStage.width - 14 < 280 ? parent.width : parent.width - hopStage.width - 14); height: 170
            span: frames.duration; low: -0.35; high: 1.3
            function track(key: string, scale: real, base: real): var { return Array.from({ length: 121 }, (_, i) => { const t = i / 120 * frames.duration; return [t, (frames.at(Math.min(t, frames.duration - 0.0001))[key] - base) * scale]; }); }
            lines: [{ points: track("y", -1 / 62, 0), color: Theme.accent, name: "висота" }, { points: track("angle", 1 / 360, 0), color: Theme.purple, name: "поворот" },
                { points: track("stretch", 1, 0), color: Theme.orange, name: "розтяг" }]
            cursor: keys.scrub >= 0 ? keys.scrub : frames.running ? frames.time : -1
            cursorValue: keys.now.y / -62
        }
        SButton { text: "Стрибок"; icon: "replay"; buttonStyle: "borderedProminent"; onTriggered: { keys.scrub = -1; keys.runs++; } }
        SButton { text: "repeating"; icon: "repeat"; toggled: frames.repeating; onTriggered: { keys.scrub = -1; frames.repeating = !frames.repeating; } }
        Knob { width: 220; label: "time"; unit: " с"; to: frames.duration; value: Math.max(0, keys.scrub); onEdited: v => keys.scrub = v }
        Connections { target: page; function onContentYChanged() { if (frames.repeating && !page.sees(keys)) frames.repeating = false; } }
    }

    // ------------------------------------------------------------------------------------------------ Symbols
    SExample {
        id: symbols
        title: ".symbolEffect(…)"
        note: "Натисни символ: ефект один раз (value:). «Тримати» вмикає isActive. Символи: Material Symbols, SF Symbols дозволені лише на платформах Apple."
        property bool holding: false
        readonly property var kinds: [
            { e: "bounce", n: "notifications" }, { e: "pulse", n: "mic" }, { e: "variableColor", n: "wifi", l: ["wifi_1_bar", "wifi_2_bar", "wifi"] }, { e: "scale", n: "star" },
            { e: "appear", n: "cloud" }, { e: "disappear", n: "delete" }, { e: "wiggle", n: "alarm" }, { e: "breathe", n: "self_improvement" },
            { e: "rotate", n: "sync" }, { e: "drawOn", n: "check_circle", p: "M12 3 A9 9 0 1 1 11.99 3 M7.5 12.5 L10.8 15.8 L16.5 9" }, { e: "drawOff", n: "gesture", p: "M3 15 C6 5 10 5 9 12 C8 19 13 19 14 12 C15 6 19 8 21 13" }, { e: "replace", n: "lock" }
        ]
        Repeater {
            id: symbolTiles
            model: symbols.kinds
            SControl {
                id: sym
                required property var modelData
                property int hits: 0
                property bool swapped: false
                width: 104; height: 78 + symName.implicitHeight
                label: modelData.e
                onClicked: { if (modelData.e === "replace") swapped = !swapped; else hits++; }
                Rectangle { width: parent.width; height: 72; radius: Theme.radius.control; color: sym.down ? Theme.fillPressed : sym.hovered ? Theme.fill : Theme.fill2; SFocusRing { shown: sym.focusVisible } }
                SSymbolEffect {
                    x: (parent.width - width) / 2; y: (72 - height) / 2
                    name: sym.modelData.e === "replace" && sym.swapped ? "lock_open" : sym.modelData.n
                    effect: sym.modelData.e
                    layers: sym.modelData.l ?? []
                    drawPath: sym.modelData.p ?? ""
                    size: 34; filled: sym.modelData.e === "scale" || sym.modelData.e === "bounce"
                    color: Theme.accent
                    trigger: sym.hits
                    isActive: symbols.holding ? page.sees(symbols) : sym.modelData.e === "appear" || sym.modelData.e === "drawOn"
                }
                SText { id: symName; y: 76; width: parent.width; text: "." + sym.modelData.e; style: "caption"; level: "secondary"; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight }
            }
        }
        Item { width: parent.width; height: 28 * Math.max(1, Theme.textScale)
            Row { spacing: 8
                SButton { text: "Усі разом"; icon: "replay"; buttonStyle: "borderedProminent"; onTriggered: { for (let i = 0; i < symbolTiles.count; i++) symbolTiles.itemAt(i).clicked(); } }
                SButton { text: "Тримати (isActive)"; toggled: symbols.holding; onTriggered: symbols.holding = !symbols.holding } } }
    }

    // ------------------------------------------------------------------------------------------------ TimelineView
    SExample {
        id: timelines
        title: "TimelineView(.periodic), (.animation), (.everyMinute)"
        note: "Стрілка йде раз на секунду, хвиля щокадру, хвилини лише коли змінюється хвилина. Поза екраном усе стоїть."
        property bool paused: false
        SState {
            caption: ".periodic(by: 1)"
            STimelineView {
                id: clockView
                width: 110; height: 110; paused: timelines.paused || !page.sees(timelines)
                Rectangle { width: 110; height: 110; radius: 55; color: Theme.fill2; border.width: 1; border.color: Theme.separator
                    Repeater { model: 12; Rectangle { required property int index; x: 54; y: 6; width: 2; height: index % 3 ? 4 : 8; color: Theme.label3; transform: Rotation { origin.x: 1; origin.y: 49; angle: index * 30 } } }
                    Rectangle { x: 53; y: 29; width: 4; height: 28; radius: 2; color: Theme.label; transform: Rotation { origin.x: 2; origin.y: 26; angle: (clockView.date.getHours() % 12) * 30 + clockView.date.getMinutes() / 2 } }
                    Rectangle { x: 53.5; y: 17; width: 3; height: 40; radius: 2; color: Theme.label; transform: Rotation { origin.x: 1.5; origin.y: 38; angle: clockView.date.getMinutes() * 6 } }
                    Rectangle { x: 54; y: 12; width: 2; height: 52; color: Theme.orange; transform: Rotation { origin.x: 1; origin.y: 43; angle: hand.value } }
                    SSpringValue { id: hand; response: 0.2; dampingFraction: 0.6; target: Math.floor(clockView.date.getTime() / 1000) % 360000 * 6 }
                }
            }
        }
        SState {
            caption: ".animation(minimumInterval:)"
            STimelineView {
                id: waveView
                schedule: "animation"; width: 260; height: 110; paused: timelines.paused || !page.sees(timelines) || Theme.reduceMotion
                Row { spacing: 4; Repeater { model: 33; Item { required property int index; width: 4; height: 110
                    Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 4; radius: 2; color: Theme.accent
                        height: 10 + 70 * Math.pow(Math.sin(index / 33 * Math.PI), 2) * (0.55 + 0.45 * Math.sin((waveView.seconds % 1000) * 4 + index * 0.55)) } } } }
            }
        }
        SState {
            caption: ".everyMinute"
            STimelineView {
                id: minuteView
                schedule: "everyMinute"; width: 130; height: 110; paused: !page.sees(timelines)
                SNumericText { anchors.verticalCenter: parent.verticalCenter; decimalSeparator: ":"; text: Qt.formatTime(minuteView.date, "HH:mm") }
            }
        }
        SButton { text: timelines.paused ? "Продовжити" : "paused"; icon: timelines.paused ? "play_arrow" : "pause"; toggled: timelines.paused; onTriggered: timelines.paused = !timelines.paused }
    }

    // ------------------------------------------------------------------------------------------------ Text
    SExample {
        id: texts
        title: "TextRenderer: ефекти за символами"
        note: "Літери приходять одна за одною. Натисни «Сховати» посеред руху: край повертає назад, а кожна літера зберігає швидкість."
        property bool shown: true
        Repeater {
            id: textRows
            model: [["rise", "Кожна літера піднімається"], ["blur", "З туману в різкість"], ["scale", "Виростає з точки"], ["typewriter", "Друкарська машинка…"], ["wave", "Хвиля пробігає рядком"]]
            SState {
                id: sample
                required property var modelData
                property alias label2: effectText
                width: parent.width
                caption: modelData[0]
                SAnimText { id: effectText; width: sample.width; text: sample.modelData[1]; effect: sample.modelData[0]; shown: texts.shown || effect === "wave"; style: "title" }
            }
        }
        SButton { text: "Повторити"; icon: "replay"; buttonStyle: "borderedProminent"; onTriggered: { texts.shown = true; for (let i = 0; i < textRows.count; i++) textRows.itemAt(i).label2.play(); } }
        SButton { text: texts.shown ? "Сховати" : "Показати"; onTriggered: texts.shown = !texts.shown }
    }
}
