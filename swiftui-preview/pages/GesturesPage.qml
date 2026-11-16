import QtQuick
import "../kit"
import "../kit/SAnimMath.js" as Anim

SPage {
    id: page
    title: "Жести, drag and drop"
    lead: "Усе йде за вказівником точно, тримає точку, за яку взяли, і летить далі зі швидкістю відпускання. Для миші: Ctrl і колесо замість щипка, Shift і колесо замість повороту двома пальцями."

    function n(v: real): string { return Math.round(v).toString().replace("-", "−"); }
    function pair(p: point): string { return `${n(p.x)}; ${n(p.y)}`; }

    component Stage: Rectangle { radius: Theme.radius.control; color: Theme.fill2; clip: true }
    component Readout: Row {
        property string name
        property string value
        spacing: 8
        SText { text: parent.name; style: "callout"; level: "secondary"; width: 150 * Math.max(1, Theme.textScale) }
        SText { text: parent.value; style: "callout"; font.features: ({ tnum: 1 }) }
    }

    // ------------------------------------------------------------------------------------------------ Jelly
    SExample {
        id: jelly
        title: "SJelly: картка з желе"
        note: "Візьми картку за край і тягни або кинь. Точка під вказівником іде точно за ним, решта відстає й гойдається. Клік по порожньому місцю штовхає обидві."
        Stage {
            id: jellyStage
            width: parent.width; height: 340
            TapHandler { onTapped: { jellyBig.poke(1400, -500); jellyBack.poke(-900, 900); } }
            SJelly {
                id: jellyBig
                x: 40; y: 60; width: 230; height: 150; draggable: true
                Rectangle { anchors.fill: parent; radius: 22; color: Theme.purple
                    SIcon { x: 18; y: 18; name: "credit_card"; filled: true; size: 34; color: "white" }
                    SText { x: 18; y: 96; text: "Тягни й кидай"; style: "title2"; color: "white" } }
            }
            SJelly {
                id: jellyBack
                x: parent.width - width - 40; y: 150; width: 150; height: 150; draggable: true; returns: true
                Rectangle { anchors.fill: parent; radius: 32; color: Theme.teal
                    SText { anchors.centerIn: parent; text: "Повертаюся"; style: "headline"; color: "white" } }
            }
        }
        SButton { text: "Штовхнути"; icon: "vibration"; onTriggered: { jellyBig.poke(1400, -500); jellyBack.poke(-900, 900); } }
    }

    // ------------------------------------------------------------------------------------------------ Elastic group
    SExample {
        title: "SElasticGroup: сусіди тягнуться слідом"
        note: "Потягни одну кулю: сусіди йдуть за нею, дальші слабше й пізніше. Панель під ними видовжується разом із кулею, тож та ніколи не виходить за її край."
        Stage {
            width: parent.width; height: 200
            SHull { id: rubberBed; anchors.centerIn: parent; width: rubberBalls.width + 16; height: 80; radius: 40; color: Theme.fill }
            SElasticGroup {
                id: rubberBalls
                x: rubberBed.x + 8; y: rubberBed.y + 8; width: ballRow.width; height: 64
                hull: rubberBed
                Row {
                    id: ballRow
                    spacing: 8
                    Repeater {
                        model: [["home", Theme.blue], ["search", Theme.green], ["favorite", Theme.pink], ["photo_camera", Theme.orange], ["settings", Theme.gray]]
                        SElastic { required property var modelData; gap: 8; Rectangle { width: 64; height: 64; radius: 32; color: modelData[1]; SIcon { anchors.centerIn: parent; name: modelData[0]; filled: true; size: 30; color: "white" } } }
                    }
                }
            }
        }
    }

    // ------------------------------------------------------------------------------------------------ Drag and drop
    SExample {
        id: dnd
        title: ".draggable(_:), .dropDestination(for:), .springLoadingBehavior, .dragPreviewsFormation"
        note: "Клікни кілька карток, щоб вибрати, і тягни разом. Потримай над текою: вона блимне й відкриється. «Лише одна» бере одну, «Замкнено» не бере нічого, і картка летить назад. Escape скасовує, Ctrl копіює."
        property var items: ({ left: ["Договір", "Рахунок", "План", "Звіт"], right: ["Фото"], folder: [], one: [] })
        property var chosen: []
        property bool folderOpen: false
        property string formation: "stack"
        property string said: "Нічого не перенесено"
        property var before: null
        readonly property var icons: ({ "Договір": "description", "Рахунок": "receipt_long", "План": "map", "Звіт": "bar_chart", "Фото": "image" })
        function carry(names: var, to: string, copies: bool): void {
            before = items;
            const next = {};
            for (const key in items) next[key] = items[key].filter(n => copies || names.indexOf(n) < 0 || key === to);
            next[to] = next[to].concat(names.filter(n => next[to].indexOf(n) < 0));
            items = next;
            chosen = copies ? [] : names; // What has moved stays selected
            said = `${copies ? "Скопійовано" : "Перенесено"}: ${names.join(", ")}`;
        }
        component Box: SDropDestination {
            id: box
            property string key
            property string caption
            property int tileCount: tilesOf.count
            width: Math.max(190, (dnd.width - 36 - 28) / 3); height: 210
            radius: Theme.radius.card
            onDropped: (s, at) => dnd.carry(s.items, key, s.operation === "copy")
            Rectangle { anchors.fill: parent; radius: Theme.radius.card; color: Theme.fill2; border.width: 1; border.color: Theme.separator }
            SText { x: 12; y: 9; text: box.caption; style: "callout"; level: "secondary" }
            SText { anchors.centerIn: parent; visible: box.tileCount === 0; text: "Порожньо"; level: "tertiary" }
            SSpringFlow { id: tilesOf; x: 10; y: 34 * Math.max(1, Theme.textScale * 0.9); width: parent.width - 20; model: dnd.items[box.key]; delegate: Component { Card {} } }
        }
        component Card: SDraggable {
            id: cardItem
            readonly property string word: modelData ?? "" // From SSpringFlow
            readonly property bool on: dnd.chosen.indexOf(word) >= 0
            width: cardRow.implicitWidth + 20; height: cardRow.implicitHeight + 14
            items: [word]
            formation: dnd.formation
            companions: on ? everyCard().filter(c => c.on && c !== cardItem) : []
            function everyCard(): var {
                dnd.chosen; dnd.items;
                const all = [], walk = i => { for (const c of i.children) { if (c.isCard) all.push(c); else walk(c); } };
                walk(boxes);
                return all;
            }
            readonly property bool isCard: true
            onDragBegan: if (!on) dnd.chosen = [word]
            onDragEnded: op => { if (op === "cancel") dnd.said = "Скасовано, картка повернулася"; }
            activeFocusOnTab: true
            Accessible.role: Accessible.ListItem
            Accessible.name: word
            Accessible.selected: on
            function flip(): void { dnd.chosen = on ? dnd.chosen.filter(n => n !== word) : dnd.chosen.concat([word]); }
            Keys.onSpacePressed: flip()
            Rectangle { anchors.fill: parent; radius: Theme.radius.control; color: cardItem.on ? Theme.selection : Theme.raisedBg; border.width: 1; border.color: cardItem.on ? "transparent" : Theme.controlBorder
                SFocusRing { shown: cardItem.activeFocus } }
            Row { id: cardRow; anchors.centerIn: parent; spacing: 6
                SIcon { name: dnd.icons[cardItem.word] ?? ""; size: 17; color: cardItem.on ? Theme.selectionInk : Theme.accent }
                SText { text: cardItem.word; color: cardItem.on ? Theme.selectionInk : Theme.label } }
            STapGesture { onTapped: cardItem.flip() }
        }
        Flow {
            id: boxes
            width: parent.width; spacing: 14
            Box { key: "left"; caption: "Документи" }
            Box { key: "right"; caption: "Архів" }
            SDropDestination { // A folder that opens under a held card
                id: folder
                width: Math.max(190, (dnd.width - 36 - 28) / 3); height: dnd.folderOpen ? 210 : 98
                Behavior on height { SSpring { response: 0.35 } }
                radius: Theme.radius.card
                springLoading: !dnd.folderOpen
                onSpringLoaded: dnd.folderOpen = true
                onDropped: s => dnd.carry(s.items, "folder", s.operation === "copy")
                clip: true
                Rectangle { anchors.fill: parent; radius: Theme.radius.card; color: Theme.fill2; border.width: 1; border.color: Theme.separator }
                SControl { width: parent.width; height: 96; label: "Тека"; onClicked: dnd.folderOpen = !dnd.folderOpen
                    SIcon { x: 14; y: 14; name: dnd.folderOpen ? "folder_open" : "folder"; filled: true; size: 44; color: Theme.blue }
                    SText { x: 70; y: 20; text: "Тека"; style: "headline" }
                    SText { x: 70; y: 42; width: parent.width - 78; wrapMode: Text.WordWrap; text: `Усередині: ${dnd.items.folder.length}`; level: "secondary" }
                    SFocusRing { shown: parent.focusVisible; gap: -4; targetRadius: Theme.radius.card } }
                SSpringFlow { visible: dnd.folderOpen; x: 10; y: 96; width: parent.width - 20; model: dnd.items.folder; delegate: Component { Card {} } }
            }
            SDropDestination {
                id: onlyOne
                width: Math.max(190, (dnd.width - 36 - 28) / 3); height: 98
                radius: Theme.radius.card
                onEntered: s => s.acceptedCount = 1 // The badge shows how many will be taken
                propose: s => "copy"
                onDropped: s => { dnd.carry(s.items.slice(0, 1), "one", true); }
                Rectangle { anchors.fill: parent; radius: Theme.radius.card; color: Theme.fill2; border.width: 1; border.color: Theme.separator }
                SText { x: 14; y: 14; text: "Лише одна"; style: "headline" }
                SText { x: 14; y: 38; width: parent.width - 28; wrapMode: Text.WordWrap; level: "secondary"; text: dnd.items.one.length ? dnd.items.one.join(", ") : "Копіює першу, значок зменшується" }
            }
            SDropDestination {
                id: locked
                width: Math.max(190, (dnd.width - 36 - 28) / 3); height: 98
                validate: s => false
                Rectangle { anchors.fill: parent; radius: Theme.radius.card; color: Theme.fill2; border.width: locked.isRefused ? 2 : 1; border.color: locked.isRefused ? Theme.destructive : Theme.separator }
                SIcon { x: 14; y: 14; name: "lock"; size: 24; color: Theme.label2 }
                SText { x: 46; y: 16; text: "Замкнено"; style: "headline" }
                SText { x: 14; y: 46; width: parent.width - 28; text: locked.isRefused ? "Сюди не можна" : "Не приймає"; level: "secondary" }
            }
        }
        Flow {
            width: parent.width; spacing: 8
            Repeater { model: ["default", "stack", "pile", "list"]; SButton { required property string modelData; text: "." + modelData; toggled: dnd.formation === modelData; onTriggered: dnd.formation = modelData } }
            SButton { text: "Вибрані в архів"; icon: "archive"; intent: "change"; enabled: dnd.chosen.length > 0; onTriggered: dnd.carry(dnd.chosen, "right", false) }
            SButton { text: "Скасувати дію"; icon: "undo"; intent: ""; enabled: dnd.before !== null; onTriggered: { dnd.items = dnd.before; dnd.before = null; dnd.said = "Повернуто, як було"; } }
        }
        result: dnd.said
    }

    // ------------------------------------------------------------------------------------------------ Tap
    SExample {
        id: taps
        title: "TapGesture(count:), SpatialTapGesture, .onTapGesture(count:coordinateSpace:)"
        note: "Ліворуч одинарний клік спрацьовує одразу. Праворуч чекає, чи не буде другого: так робить .exclusively(before:), і цю затримку видно."
        property int one: 0
        property int pics: 0
        property int two: 0
        property string where: "ще не натискали"
        component Pad: Stage {
            id: pad
            property string caption
            property alias ring: ring
            width: Math.max(220, (parent.width - 14) / 2 > 300 ? (parent.width - 14) / 2 : parent.width); height: 130
            function ripple(at: point, strong: bool): void { ring.x = at.x - 30; ring.y = at.y - 30; ring.border.color = strong ? Theme.orange : Theme.accent; pulse.set(0); pulse.target = 1; }
            SAnimatedValue { id: pulse; target: 1; animation: Anim.easeOut(0.5) }
            Rectangle { id: ring; width: 60; height: 60; radius: 30; color: "transparent"; border.width: 3; opacity: pulse.running ? 1 - pulse.value : 0; scale: Theme.reduceMotion ? 1 : 0.2 + pulse.value }
            SText { anchors.centerIn: parent; width: parent.width - 20; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; text: pad.caption; level: "secondary" }
        }
        Pad {
            id: padOne
            caption: `count: 1, разів: ${taps.one}`
            STapGesture { onTapped: at => { taps.one++; taps.where = `клік у точці ${page.pair(at)}`; padOne.ripple(at, false); } }
        }
        Pad {
            id: padTwo
            caption: `одинарних: ${taps.pics}, подвійних: ${taps.two}`
            STapGesture { id: twice; count: 2; onTapped: at => { taps.two++; taps.where = `подвійний клік у точці ${page.pair(at)}`; padTwo.ripple(at, true); } }
            STapGesture { id: single; onTapped: at => { taps.pics++; taps.where = `одинарний клік у точці ${page.pair(at)}, після паузи`; padTwo.ripple(at, false); } }
            SGestureComposition { mode: "exclusive"; first: twice; second: single }
        }
        result: taps.where
    }

    // ------------------------------------------------------------------------------------------------ Long press
    SExample {
        id: hold
        title: "LongPressGesture(minimumDuration:maximumDistance:), .onLongPressGesture"
        note: "Кільце росте, доки тримаєш. Відпусти раніше або відведи вказівник далі ніж на 10 px, і воно скасується."
        property string state2: "натисни й тримай"
        property bool unlocked: false
        Stage {
            width: 220; height: 130
            Rectangle {
                id: lock
                anchors.centerIn: parent; width: 76; height: 76; radius: 38
                color: hold.unlocked ? Theme.green : press.pressing ? Theme.fillPressed : Theme.fill
                Behavior on color { SFade {} }
                scale: press.pressing && !Theme.reduceMotion ? 0.94 : 1
                Behavior on scale { SSpring { response: 0.25; epsilon: 0.001 } }
                SSymbolEffect { anchors.centerIn: parent; name: hold.unlocked ? "lock_open" : "lock"; size: 32; color: hold.unlocked ? Theme.onColor(Theme.green) : Theme.label }
                SProgressRing2 { anchors.fill: parent; anchors.margins: -6; progress: press.progress; shown: press.pressing }
                SLongPressGesture {
                    id: press
                    minimumDuration: 0.8
                    onHeld: { hold.unlocked = !hold.unlocked; hold.state2 = "спрацювало"; }
                    onBegan: hold.state2 = "тримай…"
                    onCancelled: hold.state2 = "скасовано"
                }
            }
        }
        Column { spacing: 6; topPadding: 20
            Readout { name: "pressing"; value: press.pressing ? "так" : "ні" }
            Readout { name: "progress"; value: Math.round(press.progress * 100) + " %" }
            Item { width: 1; height: 4 }
            SButton { text: hold.unlocked ? "Замкнути" : "Відімкнути"; onTriggered: { hold.unlocked = !hold.unlocked; hold.state2 = "кнопкою, без утримання"; } } }
        result: hold.state2
    }
    component SProgressRing2: Canvas {
        property real progress: 0
        property bool shown: false
        opacity: shown ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.duration(160) } }
        onProgressChanged: requestPaint()
        onPaint: { const c = getContext("2d"); c.reset(); c.lineWidth = 4; c.lineCap = "round"; c.strokeStyle = Theme.accent; c.beginPath(); c.arc(width / 2, height / 2, width / 2 - 2, -Math.PI / 2, -Math.PI / 2 + progress * 2 * Math.PI); c.stroke(); }
    }

    // ------------------------------------------------------------------------------------------------ Drag
    SExample {
        id: drags
        title: "DragGesture: translation, velocity, predictedEndTranslation, predictedEndLocation"
        note: "Кинь кулю. Кільце показує, де вона спиниться: проєкція зі швидкості й тертя 0,998, як у прокрутки. Край м'який, спіймати можна на льоту."
        property point lastVelocity
        property point lastPrediction
        readonly property bool wide: width > 700
        Stage {
            id: field
            width: drags.wide ? parent.width - 300 : parent.width; height: 240
            readonly property real d: 52
            onWidthChanged: if (width > d * 2 && !ballX.running && ballX.value > width - d) ballX.jump(width - d)
            SGestureInertia { id: ballX; low: 0; high: field.width - field.d; reach: field.width; value: 40 }
            SGestureInertia { id: ballY; low: 0; high: field.height - field.d; reach: field.height; value: 90 }
            Rectangle { // The predicted end
                x: Anim.clamp(ball.startX + throwing.predictedEndTranslation.x, 0, ballX.high); y: Anim.clamp(ball.startY + throwing.predictedEndTranslation.y, 0, ballY.high)
                width: field.d; height: field.d; radius: field.d / 2; color: "transparent"; border.width: 2; border.color: Theme.accent
                opacity: throwing.active ? 0.6 : 0
                Behavior on opacity { NumberAnimation { duration: Theme.duration(160) } }
            }
            Rectangle {
                id: ball
                property real startX
                property real startY
                x: ballX.value; y: ballY.value; width: field.d; height: field.d; radius: field.d / 2
                color: Theme.accent
                scale: throwing.touching && !Theme.reduceMotion ? 1.08 : 1
                Behavior on scale { SSpring { response: 0.25; dampingFraction: 0.7; epsilon: 0.001 } }
                SIcon { anchors.centerIn: parent; name: "drag_pan"; size: 24; color: Theme.accentInk }
                SDragGesture {
                    id: throwing
                    minimumDistance: 1
                    cursorShape: touching ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                    onBegan: { ballX.stop(); ballY.stop(); ball.startX = ballX.value; ball.startY = ballY.value; }
                    onChanged: { ballX.track(ball.startX + translation.x); ballY.track(ball.startY + translation.y); }
                    onEnded: { drags.lastVelocity = velocity; drags.lastPrediction = predictedEndTranslation; ballX.throwAt(velocity.x); ballY.throwAt(velocity.y); }
                    onLifted: { for (const b of [ballX, ballY]) if (!b.running && (b.value < 0 || b.value > b.high)) b.throwAt(0); } // Caught past the edge and let go
                }
            }
        }
        Column {
            spacing: 5
            Readout { name: "startLocation"; value: page.pair(throwing.startLocation) }
            Readout { name: "translation"; value: page.pair(throwing.translation) }
            Readout { name: "velocity, px/с"; value: page.pair(throwing.active ? throwing.velocity : drags.lastVelocity) }
            Readout { name: "predictedEnd"; value: page.pair(throwing.active ? throwing.predictedEndTranslation : drags.lastPrediction) }
            Readout { name: "isActive"; value: throwing.active ? "так" : "ні" }
            Item { width: 1; height: 6 }
            SButton { text: "На початок"; icon: "undo"; intent: ""; onTriggered: { ballX.back.jump(ballX.value); ballY.back.jump(ballY.value); ballX.stop(); ballY.stop(); ballX.back.target = 40; ballY.back.target = 90; } }
        }
    }

    // ------------------------------------------------------------------------------------------------ Corners
    SExample {
        id: pip
        title: "Проєкція на кути: картинка в картинці"
        note: "Легкий кидок надсилає вікно в той кут, куди воно летіло, а не в найближчий. Кут змінюють і стрілки."
        Stage {
            id: screen
            width: parent.width; height: 270
            readonly property real gap: 12
            readonly property var corners: [[gap, gap], [width - 150 - gap, gap], [gap, height - 92 - gap], [width - 150 - gap, height - 92 - gap]]
            property int corner: 3
            property int aimed: tossing.active ? Anim.nearest(corners, video.startX + tossing.predictedEndTranslation.x, video.startY + tossing.predictedEndTranslation.y) : -1
            function goTo(i: int, vx: real, vy: real, damping: real): void { corner = i; vx_.dampingFraction = damping; vy_.dampingFraction = damping; vx_.animateTo(corners[i][0], vx); vy_.animateTo(corners[i][1], vy); }
            onCornersChanged: if (width > 340 && !tossing.touching) { vx_.jump(corners[corner][0]); vy_.jump(corners[corner][1]); }
            Repeater { model: 4; Rectangle { required property int index; x: screen.corners[index][0]; y: screen.corners[index][1]; width: 150; height: 92; radius: 12; color: "transparent"; border.width: 2; border.color: Theme.accent; opacity: screen.aimed === index ? 0.7 : 0.12; Behavior on opacity { NumberAnimation { duration: Theme.duration(120) } } } }
            SSpringValue { id: vx_; response: 0.4 }
            SSpringValue { id: vy_; response: 0.4 }
            Rectangle {
                id: video
                property real startX
                property real startY
                x: vx_.value; y: vy_.value; width: 150; height: 92; radius: 12
                gradient: Gradient { GradientStop { position: 0; color: Theme.indigo } GradientStop { position: 1; color: Theme.purple } }
                activeFocusOnTab: true
                Accessible.role: Accessible.Pane
                Accessible.name: "Картинка в картинці"
                Keys.onPressed: event => {
                    const c = screen.corner, to = ({ [Qt.Key_Left]: c & 2, [Qt.Key_Right]: c | 1, [Qt.Key_Up]: c & 1, [Qt.Key_Down]: c | 2 })[event.key];
                    if (to === undefined) return;
                    event.accepted = true;
                    screen.goTo(to, NaN, NaN, 1);
                }
                SFocusRing { shown: video.activeFocus && !tossing.touching }
                SIcon { anchors.centerIn: parent; name: "videocam"; size: 32; filled: true; color: Theme.onColor(Theme.indigo) }
                SDragGesture {
                    id: tossing
                    minimumDistance: 1
                    onBegan: { vx_.hold(); vy_.hold(); video.startX = vx_.value; video.startY = vy_.value; }
                    onChanged: { vx_.track(Anim.rubberClamp(video.startX + translation.x, 0, screen.width - 150, screen.width)); vy_.track(Anim.rubberClamp(video.startY + translation.y, 0, screen.height - 92, screen.height)); }
                    onEnded: screen.goTo(Anim.nearest(screen.corners, video.startX + predictedEndTranslation.x, video.startY + predictedEndTranslation.y), velocity.x, velocity.y, 0.8)
                    onLifted: if (vx_.target !== screen.corners[screen.corner][0] || vy_.target !== screen.corners[screen.corner][1]) screen.goTo(screen.corner, NaN, NaN, 1)
                }
            }
        }
    }

    // ------------------------------------------------------------------------------------------------ GestureState, rubber band
    SExample {
        id: states
        title: "@GestureState, .updating(_:body:), гумовий край"
        note: "Значення живе, доки жест триває, і саме повертається до початкового. Що далі за край, то сильніший опір."
        Stage {
            width: 300; height: 150
            SGestureState { id: pullX; gesture: pull; updating: Anim.rubberBand(pull.translation.x, 160); resetVelocity: pull.velocity.x * 0.3 }
            SGestureState { id: pullY; gesture: pull; updating: Anim.rubberBand(pull.translation.y, 110); resetVelocity: pull.velocity.y * 0.3 }
            Rectangle {
                x: 105 + pullX.value; y: 40 + pullY.value; width: 90; height: 70; radius: 14; color: Theme.teal
                SIcon { anchors.centerIn: parent; name: "open_with"; size: 28; color: Theme.onColor(Theme.teal) }
                SDragGesture { id: pull; minimumDistance: 1 }
            }
        }
        Column { spacing: 5; topPadding: 30
            Readout { name: "палець"; value: page.pair(pull.translation) }
            Readout { name: "зсув картки"; value: `${page.n(pullX.value)}; ${page.n(pullY.value)}` } }
    }

    // ------------------------------------------------------------------------------------------------ Magnify and rotate
    SExample {
        id: pinch
        title: "MagnifyGesture, RotateGesture, .simultaneously(with:)"
        note: "Щипок і поворот на тачпаді чи екрані. На миші: Ctrl і колесо збільшує біля вказівника, Shift і колесо повертає. Поворот сам стає рівно біля кожних 90°. Подвійний клік скидає."
        property real scale0: 1
        property real angle0: 0
        Stage {
            id: board
            width: Math.min(parent.width, 460); height: 260
            SSpringValue { id: zoomed; target: 1; response: 0.35; epsilon: 0.0005 }
            SSpringValue { id: turned; response: 0.35; epsilon: 0.02 }
            SSpringValue { id: panX; response: 0.35 }
            SSpringValue { id: panY; response: 0.35 }
            function reset(): void { zoomed.target = 1; turned.target = Math.round(turned.value / 360) * 360; panX.target = 0; panY.target = 0; }
            Rectangle {
                id: photo
                width: 170; height: 120; radius: 12
                x: (board.width - width) / 2 + panX.value; y: (board.height - height) / 2 + panY.value
                scale: zoomed.value; rotation: turned.value
                gradient: Gradient { GradientStop { position: 0; color: Theme.orange } GradientStop { position: 1; color: Theme.pink } }
                SIcon { anchors.centerIn: parent; name: "landscape"; size: 64; filled: true; color: Theme.onColor(Theme.pink) }
            }
            SMagnifyGesture {
                id: magnify
                property point pan0
                property point focus0
                onStarted: { pinch.scale0 = zoomed.value; pan0 = Qt.point(panX.value, panY.value); focus0 = Qt.point((startAnchor.x - 0.5) * board.width, (startAnchor.y - 0.5) * board.height); }
                onChanged: {
                    const s = Anim.rubberClamp(pinch.scale0 * magnification, 0.5, 4, 1), k = s / pinch.scale0;
                    zoomed.track(s);
                    panX.track(focus0.x + (pan0.x - focus0.x) * k); // What is under the fingers stays under them
                    panY.track(focus0.y + (pan0.y - focus0.y) * k);
                }
                onEnded: { zoomed.animateTo(Anim.clamp(zoomed.value, 0.5, 4), Anim.clamp(velocity * pinch.scale0, -4, 4)); if (zoomed.target <= 1) { panX.target = 0; panY.target = 0; } }
            }
            SRotateGesture {
                id: rotate
                onStarted: pinch.angle0 = turned.value
                onChanged: turned.track(pinch.angle0 + angle)
                onEnded: { const near = Math.round(turned.value / 90) * 90; turned.animateTo(Math.abs(turned.value - near) < 12 ? near : turned.value, 0); }
            }
            STapGesture { count: 2; onTapped: board.reset() }
        }
        Column {
            spacing: 6
            Readout { name: "magnification"; value: magnify.magnification.toFixed(2).replace(".", ",") + (magnify.active ? "" : " (спокій)") }
            Readout { name: "масштаб"; value: Math.round(zoomed.value * 100) + " %" }
            Readout { name: "rotation"; value: page.n(rotate.angle) + "°" }
            Readout { name: "кут"; value: page.n(turned.value) + "°" }
            Item { width: 1; height: 4 }
            Row { spacing: 6 // The same without a gesture
                SButton { icon: "zoom_out"; label: "Зменшити"; onTriggered: zoomed.target = Math.max(0.5, zoomed.target / 1.25) }
                SButton { icon: "zoom_in"; label: "Збільшити"; onTriggered: zoomed.target = Math.min(4, zoomed.target * 1.25) }
                SButton { icon: "rotate_left"; label: "Повернути ліворуч"; onTriggered: turned.target = Math.round(turned.target / 90) * 90 - 90 }
                SButton { icon: "rotate_right"; label: "Повернути праворуч"; onTriggered: turned.target = Math.round(turned.target / 90) * 90 + 90 }
                SButton { text: "Скинути"; onTriggered: board.reset() } }
        }
    }

    // ------------------------------------------------------------------------------------------------ Composition
    SExample {
        id: mixes
        title: ".simultaneousGesture, .sequenced(before:), .exclusively(before:), .highPriorityGesture"
        note: "Синя картка всередині сірої. Дивись під плитками, хто отримав жест."
        component Mix: Column {
            id: mix
            property string caption
            property string hint
            property string log: "—"
            default property alias gestures: inner.data
            property alias outer: outer
            property alias inner: inner
            width: 206; spacing: 6
            Stage { id: outer; width: 206; height: 120
                Rectangle { id: inner; width: 96; height: 60; x: 55; y: 30; radius: 12; color: Theme.accent
                    SText { anchors.centerIn: parent; width: parent.width - 8; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; text: mix.hint; style: "caption"; color: Theme.accentInk } } }
            SText { text: mix.caption; style: "caption"; level: "secondary"; width: parent.width; wrapMode: Text.Wrap }
            SText { text: mix.log; style: "callout"; color: Theme.accent; width: parent.width; wrapMode: Text.WordWrap }
        }
        Mix {
            id: normal
            caption: ".gesture: дитина має перевагу"; hint: "клікни"
            STapGesture { id: a1; onTapped: normal.log = "синя" }
            STapGesture { id: a2; parent: normal.outer; onTapped: normal.log = "сіра" }
            SGestureComposition { mode: "child"; first: a1; second: a2 }
        }
        Mix {
            id: high
            caption: ".highPriorityGesture у батька"; hint: "клікни"
            STapGesture { id: b1; onTapped: high.log = "синя" }
            STapGesture { id: b2; parent: high.outer; onTapped: high.log = "сіра, хоча клік по синій" }
            SGestureComposition { mode: "highPriority"; first: b1; second: b2 }
        }
        Mix {
            id: both
            property int count: 0
            caption: ".simultaneousGesture"; hint: "клікни"
            STapGesture { onTapped: { both.count = 1; both.log = "синя"; } }
            STapGesture { parent: both.outer; onTapped: Qt.callLater(() => { both.log = both.count ? "синя і сіра разом" : "сіра"; both.count = 0; }) }
        }
        Mix {
            id: seq
            caption: "LongPress.sequenced(before: Drag)"; hint: "тримай, тоді тягни"
            Binding { target: seq.inner; property: "x"; value: 55 + seqX.value }
            Binding { target: seq.inner; property: "y"; value: 30 + seqY.value }
            Binding { target: seq.inner; property: "scale"; value: seqLift.value }
            SSpringValue { id: seqLift; target: seqHold.active && !Theme.reduceMotion ? 1.12 : 1; response: 0.3; dampingFraction: 0.6; epsilon: 0.001 }
            SSpringValue { id: seqX; response: 0.4; dampingFraction: 0.8 }
            SSpringValue { id: seqY; response: 0.4; dampingFraction: 0.8 }
            SLongPressGesture { id: seqHold; onHeld: seq.log = "тримає: тепер тягни"; onCancelled: seq.log = "рано: спочатку тримай" }
            SDragGesture { id: seqDrag; minimumDistance: 1
                onChanged: { seqX.track(translation.x); seqY.track(translation.y); seq.log = `тягнеться: ${page.pair(translation)}`; }
                onEnded: { seqX.animateTo(0, velocity.x); seqY.animateTo(0, velocity.y); seq.log = "відпущено"; } }
            SGestureComposition { mode: "sequenced"; first: seqHold; second: seqDrag }
        }
        Mix {
            id: excl
            caption: "LongPress.exclusively(before: Tap)"; hint: "клік або тримай"
            SLongPressGesture { id: exHold; onHeld: excl.log = "утримання, клік відпав" }
            STapGesture { id: exTap; onTapped: excl.log = "клік, утримання відпало" }
            SGestureComposition { mode: "exclusive"; first: exHold; second: exTap }
        }
    }

    // ------------------------------------------------------------------------------------------------ Reorder
    SExample {
        id: reorder
        title: ".reorderable(), .reorderContainer"
        note: "Сусіди розступаються, центр картки вирішує, де вона стане. Клавіатура: стрілки вибирають, Alt і стрілки пересувають, Escape під час перетягування повертає."
        property string said: "Порядок не змінено"
        SReorderContainer {
            id: songs
            width: Math.min(300, parent.width)
            itemHeight: Math.round(36 * Math.max(1, Theme.textScale * 0.9))
            model: ["Понеділок", "Вівторок", "Середа", "Четвер", "П'ятниця"]
            onMoved: (from, to) => reorder.said = `${from + 1} → ${to + 1}: ${values.join(", ")}`
            delegate: Rectangle {
                radius: Theme.radius.control
                color: lifted ? Theme.raisedBg : hovered ? Theme.fill : Theme.fill2
                SText { x: 12; anchors.verticalCenter: parent.verticalCenter; text: modelData }
                SIcon { anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } name: "drag_handle"; size: 18; color: Theme.label3 }
            }
        }
        SReorderContainer {
            id: apps
            columns: 4; itemWidth: 68; itemHeight: 68; spacing: 10; radius: 16
            model: [["mail", "blue"], ["calendar_month", "red"], ["music_note", "pink"], ["photo_camera", "gray"], ["map", "green"], ["note", "orange"], ["call", "teal"], ["settings", "indigo"]].map(a => ({ title: a[0], icon: a[0], tint: a[1] }))
            onMoved: (from, to) => reorder.said = `Сітка: ${from + 1} → ${to + 1}`
            delegate: Rectangle { radius: 16; color: Theme.system(modelData.tint); SIcon { anchors.centerIn: parent; name: modelData.icon; size: 32; filled: true; color: Theme.onColor(parent.color) } }
        }
        result: reorder.said
    }

    // ------------------------------------------------------------------------------------------------ Outside
    SExample {
        id: outside
        title: ".onDrop(of:delegate:), DropDelegate, DropInfo, .draggable для інших програм"
        note: "Ліворуч текст і посилання: їх можна тягнути й в інші програми. У поле праворуч кинь їх або файли з файлового менеджера. Журнал показує виклики DropDelegate."
        property var log: []
        function add(line: string): void { log = [line].concat(log).slice(0, 6); }
        property var got: []
        Column {
            spacing: 10
            SDraggable {
                external: true; text: "Перетягнутий рядок тексту"
                width: bit.implicitWidth + 28; height: bit.implicitHeight + 20
                Rectangle { anchors.fill: parent; radius: Theme.radius.control; color: Theme.raisedBg; border.width: 1; border.color: Theme.controlBorder }
                SText { id: bit; anchors.centerIn: parent; text: "„Перетягнутий рядок тексту“" }
            }
            SDraggable {
                external: true; url: "https://developer.apple.com/design/"
                width: linkRow.implicitWidth + 28; height: linkRow.implicitHeight + 20
                Rectangle { anchors.fill: parent; radius: Theme.radius.control; color: Theme.raisedBg; border.width: 1; border.color: Theme.controlBorder }
                Row { id: linkRow; anchors.centerIn: parent; spacing: 6; SIcon { name: "link"; size: 17; color: Theme.link } SText { text: "developer.apple.com"; color: Theme.link } }
            }
        }
        SDropDestination {
            id: hole
            width: Math.max(230, Math.min(300, outside.width - 300)); height: 150
            radius: Theme.radius.card
            types: ["file", "url", "text"]
            onEntered: s => outside.add(`dropEntered: ${s.type}, ${s.items.length}`)
            onUpdated: (s, at) => { const line = `dropUpdated: ${page.pair(at)}`; if (outside.log[0]?.startsWith("dropUpdated")) outside.log = [line].concat(outside.log.slice(1)); else outside.add(line); }
            onExited: outside.add("dropExited")
            onDropped: s => { outside.add(`performDrop: ${s.type}`); outside.got = s.items.map(i => s.type === "file" ? decodeURIComponent(i.split("/").pop()) : i); }
            Rectangle { anchors.fill: parent; radius: Theme.radius.card; color: Theme.fill2; border.width: 1; border.color: Theme.separator }
            Column {
                anchors.centerIn: parent; width: parent.width - 24; spacing: 6
                SSymbolEffect { anchors.horizontalCenter: parent.horizontalCenter; name: "download"; size: 32; effect: "scale"; isActive: hole.isTargeted; color: Theme.accent }
                SText { width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; maximumLineCount: 4; elide: Text.ElideRight; text: outside.got.length ? outside.got.join("\n") : "Кинь сюди файли, текст або посилання"; level: outside.got.length ? "primary" : "secondary" }
            }
        }
        Column { width: 220; spacing: 3
            SText { text: "DropDelegate"; style: "headline" }
            SText { visible: outside.log.length === 0; text: "викликів ще не було"; style: "callout"; level: "tertiary" }
            Repeater { model: outside.log; SText { required property string modelData; text: modelData; style: "callout"; level: "secondary"; width: 220; elide: Text.ElideRight } } }
    }

    // ------------------------------------------------------------------------------------------------ Haptics
    SExample {
        title: ".sensoryFeedback, .defaultHapticFeedback"
        note: "У звичайного комп'ютера немає вібрації: Taptic Engine є лише в трекпадах Apple й телефонах. Тому відгук тут видимий: блимання теки, клацання в кут, притягання до 90°."
        SIcon { name: "vibration"; size: 26; color: Theme.label3 }
        SText { text: "Лише на пристроях Apple"; level: "secondary"; height: 26; verticalAlignment: Text.AlignVCenter }
    }
}
