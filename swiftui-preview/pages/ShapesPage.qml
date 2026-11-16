import QtQuick
import "../kit"
import "../kit/SShapeMath.js" as M

SPage {
    id: page
    title: "Фігури й малювання"
    lead: "Shape, градієнти, ефекти, шейдери, Canvas і зображення. Повзунки й крапки живі."

    component Dial: Column {
        id: dial
        property string name
        property alias from: slider.from
        property alias to: slider.to
        property alias step: slider.step
        property alias value: slider.value
        property int digits: 0
        spacing: 2
        SText { text: `${dial.name}: ${slider.value.toFixed(dial.digits).replace(".", ",")}`; style: "caption"; level: "secondary" }
        SSlider { id: slider; width: 180; label: dial.name; showsTicks: false; onEdited: v => value = v }
    }
    component Choice: SPicker { pickerStyle: Theme.textScale > 1.3 ? "menu" : "segmented"; labelsHidden: true; onPicked: tag => selection = tag }
    component Photo: SImage { width: 150; height: 100; source: "../assets/landscape.png"; contentMode: "fill" }
    // Seen on the screen: motion stops when its example is scrolled away
    function onScreen(item: Item): bool { contentY; const y = item.mapToItem(page.contentItem, 0, 0).y; return y < contentY + height && y + item.height > contentY; }

    SExample {
        title: "Rectangle, RoundedRectangle, Capsule, Circle, Ellipse, UnevenRoundedRectangle"
        SState { caption: "Rectangle"; SRectangle { width: 96; height: 64 } }
        SState { caption: ".circular"; SRoundedRectangle { width: 96; height: 64; cornerRadius: 20; cornerStyle: "circular" } }
        SState { caption: ".continuous"; SRoundedRectangle { width: 96; height: 64; cornerRadius: 20 } }
        SState { caption: "Uneven"; SUnevenRoundedRectangle { width: 96; height: 64; topLeadingRadius: 28; bottomTrailingRadius: 28; topTrailingRadius: 6; bottomLeadingRadius: 6 } }
        SState { caption: "Capsule"; SCapsule { width: 96; height: 64 } }
        SState { caption: "Circle"; SCircle { width: 64; height: 64 } }
        SState { caption: "Ellipse"; SEllipse { width: 96; height: 64 } }
    }
    SExample {
        title: "RoundedCornerStyle: circular і continuous один на одному"
        note: "Лівий верхній кут зблизька. Червона лінія: коло. Синя: сквіркл, він починає гнутися раніше і без стрибка кривини."
        Dial { id: corner; name: "cornerRadius"; from: 20; to: 150; value: 150 }
        Item {
            width: 260; height: 220; clip: true
            SRoundedRectangle { x: 4; y: 4; width: 700; height: 700; cornerRadius: corner.value; fill: Theme.fill2; strokeWidth: 2; strokeColor: Theme.accent }
            SRoundedRectangle { x: 4; y: 4; width: 700; height: 700; cornerRadius: corner.value; cornerStyle: "circular"; strokeWidth: 1.5; strokeColor: Theme.red }
        }
    }
    SExample {
        title: "ContainerRelativeShape, ConcentricRectangle, .containerShape"
        note: "Кут внутрішньої фігури сам рахується від кута контейнера і відступу."
        Dial { id: gap; name: "Відступ"; from: 0; to: 40; value: 12 }
        SRoundedRectangle {
            width: 220; height: 120; cornerRadius: 40; level: "quaternary"
            SContainerRelativeShape { anchors.fill: parent; anchors.margins: gap.value; fill: Theme.accent }
        }
    }
    SExample {
        title: "Path"
        note: "move, addLine, addQuadCurve, addCurve, addArc, addArc(tangent), addRoundedRect, addEllipse, closeSubpath. Клацни по фігурі: Path.contains знає справжній край."
        SState { caption: "addLine, close"; SPath { width: 90; height: 90; draw: (p, w, h) => p.move(w / 2, 4).addLine(w - 4, h - 6).addLine(4, h - 6).closeSubpath() } }
        SState { caption: "addQuadCurve"; SPath { width: 90; height: 90; strokeWidth: 4; lineCap: "round"; draw: (p, w, h) => p.move(6, h - 10).addQuadCurve(w - 6, h - 10, w / 2, -h * 0.6) } }
        SState { caption: "addCurve"; SPath { id: heart; width: 90; height: 90; fill: heartTap.on ? Theme.pink : Theme.red; draw: (p, w, h) => p.move(w / 2, h * 0.92).addCurve(w * 0.02, h * 0.34, w * 0.3, h * 0.75, w * 0.02, h * 0.58).addCurve(w / 2, h * 0.26, w * 0.02, h * 0.02, w * 0.42, h * 0.02).addCurve(w * 0.98, h * 0.34, w * 0.58, h * 0.02, w * 0.98, h * 0.02).addCurve(w / 2, h * 0.92, w * 0.98, h * 0.58, w * 0.7, h * 0.75).closeSubpath()
            scale: heartTap.pressed ? 0.94 : 1; Behavior on scale { SSpring { epsilon: 0.001; dampingFraction: 0.6 } }
            TapHandler { id: heartTap; property bool on: false; onTapped: on = !on } } }
        SState { caption: "addArc"; SPath { width: 90; height: 90; fill: Theme.orange; draw: (p, w, h) => p.move(w / 2, h / 2).addArc(w / 2, h / 2, w / 2 - 4, 35, 325, false).closeSubpath() } }
        SState { caption: "addArc(tangent…)"; SPath { width: 90; height: 90; strokeWidth: 4; draw: (p, w, h) => p.move(6, 8).addArcTangent(w - 8, 8, w - 8, h - 6, 34).addLine(w - 8, h - 6) } }
        SState { caption: "FillStyle(eoFill:)"; SPath { width: 90; height: 90; eoFill: true; fill: Theme.indigo; draw: (p, w, h) => p.addRoundedRect(4, 4, w - 8, h - 8, 22).addEllipse(22, 22, w - 44, h - 44) } }
    }
    SExample {
        title: "StrokeStyle, .stroke, .strokeBorder, .inset(by:)"
        Dial { id: lineW; name: "lineWidth"; from: 1; to: 20; value: 10 }
        Dial { id: dashLen; name: "dash"; from: 0; to: 30; value: 16 }
        Choice { id: caps; options: ["butt", "round", "square"]; selection: "round" }
        Choice { id: joins; options: ["miter", "round", "bevel"]; selection: "miter" }
        SToggle { id: march; text: "dashPhase рухається"; toggleStyle: "switch" }
        SPath {
            id: zigzag
            width: 300; height: 90; strokeWidth: lineW.value; lineCap: caps.selection; lineJoin: joins.selection
            dash: dashLen.value > 1 ? [dashLen.value, dashLen.value * 1.4] : []
            draw: (p, w, h) => p.move(20, h - 20).addLine(w * 0.3, 20).addLine(w * 0.55, h - 20).addLine(w * 0.8, 20).addLine(w - 20, h - 20)
            FrameAnimation { running: march.isOn && !Theme.reduceMotion && page.visible && page.onScreen(zigzag); onTriggered: zigzag.dashPhase = (zigzag.dashPhase - frameTime * 40 / Theme.slow) % (dashLen.value * 2.4 || 1) }
        }
        SState { caption: ".stroke: по обидва боки"; Item { width: 96; height: 70; SRoundedRectangle { anchors.fill: parent; strokeWidth: lineW.value; strokeColor: Theme.accent } Rectangle { anchors.fill: parent; color: "transparent"; border.width: 1; border.color: Theme.label3 } } }
        SState { caption: ".strokeBorder: усередині"; Item { width: 96; height: 70; SRoundedRectangle { anchors.fill: parent; strokeWidth: lineW.value; strokeBorder: true } Rectangle { anchors.fill: parent; color: "transparent"; border.width: 1; border.color: Theme.label3 } } }
        SState { caption: ".inset(by: 14)"; Item { width: 96; height: 70; SRoundedRectangle { anchors.fill: parent; inset: 14 } Rectangle { anchors.fill: parent; color: "transparent"; border.width: 1; border.color: Theme.label3 } } }
    }
    SExample {
        id: trimDemo
        title: ".trim(from:to:)"
        note: "Кнопка малює лінію пружиною. Натисни посеред руху: вона поверне."
        property bool drawn: true
        property real amount: drawn ? 1 : 0
        Behavior on amount { SSpring { response: 0.9; epsilon: 0.001 } }
        Dial { id: trimFrom; name: "from"; from: 0; to: 1; value: 0; digits: 2 }
        Dial { id: trimTo; name: "to"; from: 0; to: 1; value: 0.7; digits: 2 }
        SCircle { width: 90; height: 90; strokeWidth: 10; strokeBorder: true; lineCap: "round"; pathRotation: -90; trimFrom: trimFrom.value; trimTo: trimTo.value; SCircle { anchors.fill: parent; strokeWidth: 10; strokeBorder: true; level: "quaternary"; z: -1 } }
        SPath { width: 90; height: 90; strokeWidth: 9; lineCap: "round"; lineJoin: "round"; strokeColor: Theme.green; trimTo: trimDemo.amount; draw: (p, w, h) => p.move(14, h * 0.55).addLine(w * 0.4, h * 0.8).addLine(w - 12, h * 0.22) }
        SButton { text: trimDemo.drawn ? "Стерти" : "Намалювати"; onTriggered: trimDemo.drawn = !trimDemo.drawn }
    }
    SExample {
        title: ".union, .intersection, .subtracting, .symmetricDifference, .lineIntersection, .lineSubtraction"
        note: "Рахується справжній контур, тому його можна обвести. Рухай коло повзунком."
        Dial { id: shift; name: "Зсув кола"; from: 0; to: 60; value: 34 }
        Repeater {
            model: ["union", "intersection", "subtracting", "symmetricDifference", "lineIntersection", "lineSubtraction"]
            SState {
                id: opState
                required property string modelData
                readonly property bool line: modelData.startsWith("line")
                caption: "." + modelData
                Item {
                    width: 130; height: 84
                    SRoundedRectangle { id: opA; visible: false; x: 4; y: 8; width: 68; height: 68; cornerRadius: 18 }
                    SCircle { id: opB; visible: false; x: 4 + shift.value; y: 16; width: 60; height: 60 }
                    SShapeOperation { anchors.fill: parent; a: opA; b: opB; operation: opState.modelData; eoFill: true; fill: opState.line ? "transparent" : Qt.alpha(Theme.accent, 0.35); strokeWidth: opState.line ? 4 : 2; strokeColor: Theme.accent; lineJoin: "round" }
                }
            }
        }
    }
    SExample {
        id: morphDemo
        title: "Перетворення фігур, animatableData"
        property int kind: 0
        readonly property var kinds: [["Коло", (w, h) => M.ellipse(w, h)], ["Зірка", (w, h) => M.star(w, h, 5, 0.45)], ["Сквіркл", (w, h) => M.roundedRect(w, h, [34, 34, 34, 34], true)], ["Шестикутник", (w, h) => M.star(w, h, 3, 1)]]
        function go(i: int): void { if (i === kind) return; const now = M.between(morph.matched, morph.progress); morph.from = () => now; morph.to = kinds[i][1]; kind = i; morph.run = 0; morph.run = 1; }
        SShapeMorph {
            id: morph
            property real run: 1
            width: 120; height: 120; fill: Theme.purple
            from: morphDemo.kinds[0][1]; to: morphDemo.kinds[0][1]
            progress: run
            Behavior on run { id: runIt; enabled: morph.run === 0; SSpring { response: 0.6; dampingFraction: 0.65; epsilon: 0.001 } }
        }
        Choice { options: morphDemo.kinds.map((k, i) => ({ text: k[0], tag: i })); selection: morphDemo.kind; onPicked: tag => morphDemo.go(tag) }
    }
    SExample {
        title: ".scale, .rotation, .offset, .transform"
        note: "Змінюється фігура, а не місце, яке вона займає."
        Dial { id: turn; name: "rotation"; from: -180; to: 180; value: 25 }
        Repeater {
            model: [["ScaledShape", { pathScale: 0.6 }], ["RotatedShape", { r: true }], ["OffsetShape", { pathOffset: Qt.point(14, 10) }], ["TransformedShape", { pathTransform: [1, 0, -0.4, 1, 16, 0] }]]
            SState { id: moved; required property var modelData; caption: modelData[0]
                Item { width: 116; height: 80
                    Rectangle { anchors.fill: moving; color: "transparent"; border.width: 1; border.color: Theme.separator }
                    SRoundedRectangle { id: moving; anchors.centerIn: parent; width: 72; height: 46; cornerRadius: 12; level: "secondary"; pathScale: moved.modelData[1].pathScale ?? 1; pathRotation: moved.modelData[1].r ? turn.value : 0; pathOffset: moved.modelData[1].pathOffset ?? Qt.point(0, 0); pathTransform: moved.modelData[1].pathTransform ?? null } } }
        }
    }
    SExample {
        title: "LinearGradient, RadialGradient, EllipticalGradient, AngularGradient, .conicGradient"
        SState { caption: "linear"; SRoundedRectangle { width: 120; height: 80; gradient: SShapeGradient { startPoint: Qt.point(0, 0); endPoint: Qt.point(1, 1); stops: [Theme.indigo, Theme.pink, Theme.orange] } } }
        SState { caption: "stops: різкий край"; SRoundedRectangle { width: 120; height: 80; gradient: SShapeGradient { startPoint: Qt.point(0, 0.5); endPoint: Qt.point(1, 0.5); stops: [[0, Theme.blue], [0.5, Theme.blue], [0.5, Theme.yellow], [1, Theme.yellow]] } } }
        SState { caption: "radial"; SRoundedRectangle { width: 120; height: 80; gradient: SShapeGradient { type: "radial"; startRadius: 6; endRadius: 60; stops: [Theme.yellow, Theme.red] } } }
        SState { caption: "elliptical"; SRoundedRectangle { width: 120; height: 80; gradient: SShapeGradient { type: "elliptical"; endRadius: 0.5; stops: [Theme.mint, Theme.blue] } } }
        SState { caption: "angular 0–360°"; SCircle { width: 80; height: 80; gradient: SShapeGradient { type: "angular"; stops: [Theme.red, Theme.yellow, Theme.green, Theme.blue, Theme.purple, Theme.red] } } }
        SState { caption: "angular 0–180°"; SCircle { width: 80; height: 80; gradient: SShapeGradient { type: "angular"; endAngle: 180; stops: [Theme.teal, Theme.indigo] } } }
        SState { caption: "лінія з градієнтом"; SCircle { width: 80; height: 80; strokeWidth: 12; strokeBorder: true; strokeGradient: SShapeGradient { type: "angular"; stops: [Theme.pink, Theme.orange, Theme.pink] } } }
    }
    SExample {
        id: meshDemo
        title: "MeshGradient"
        note: "Потягни за будь-яку крапку. Кнопка пускає сітку плавати."
        property var pts: Array.from({ length: 9 }, (_, i) => Qt.point(i % 3 / 2, Math.floor(i / 3) / 2))
        readonly property var start: Array.from({ length: 9 }, (_, i) => Qt.point(i % 3 / 2, Math.floor(i / 3) / 2))
        function put(i: int, x: real, y: real): void { const p = pts.slice(); p[i] = Qt.point(Math.max(0, Math.min(1, x)), Math.max(0, Math.min(1, y))); pts = p; }
        SMeshGradient {
            id: mesh
            width: Math.min(420, parent.width); height: 230; radius: Theme.radius.card
            colors: [Theme.indigo, Theme.purple, Theme.pink, Theme.blue, Theme.mint, Theme.orange, Theme.teal, Theme.green, Theme.yellow]
            points: meshDemo.pts; smoothsColors: meshSmooth.isOn
            Repeater {
                model: 9
                Rectangle {
                    id: knot
                    required property int index
                    readonly property point p: meshDemo.pts[index]
                    visible: !floating.isOn
                    x: p.x * mesh.width - width / 2; y: p.y * mesh.height - height / 2; width: 16; height: 16; radius: 8
                    color: grab.pressed ? Theme.accent : Theme.knob; border.width: 2; border.color: Theme.shadow
                    scale: grab.pressed ? 1.25 : 1; Behavior on scale { SSpring { response: 0.25; epsilon: 0.001 } }
                    MouseArea { id: grab; anchors.fill: parent; anchors.margins: -6; preventStealing: true; cursorShape: Qt.OpenHandCursor
                        property point hold
                        onPressed: e => { const q = mapToItem(mesh, e.x, e.y); hold = Qt.point(q.x - knot.p.x * mesh.width, q.y - knot.p.y * mesh.height); }
                        onPositionChanged: e => { const q = mapToItem(mesh, e.x, e.y); meshDemo.put(knot.index, (q.x - hold.x) / mesh.width, (q.y - hold.y) / mesh.height); } }
                }
            }
            FrameAnimation {
                property real t: 0
                running: floating.isOn && !Theme.reduceMotion && page.visible && page.onScreen(mesh)
                onTriggered: { t += frameTime / Theme.slow; const p = meshDemo.start.slice(), w = (i, k) => Math.sin(t * (0.7 + i * 0.13) + i * k) * 0.13;
                    p[1] = Qt.point(0.5 + w(1, 2), 0); p[3] = Qt.point(0, 0.5 + w(3, 1)); p[4] = Qt.point(0.5 + w(4, 2) * 1.6, 0.5 + w(5, 3) * 1.6); p[5] = Qt.point(1, 0.5 + w(6, 2)); p[7] = Qt.point(0.5 + w(7, 1), 1); meshDemo.pts = p; }
            }
        }
        Column {
            spacing: 12
            SToggle { id: meshSmooth; text: "smoothsColors"; isOn: true; toggleStyle: "switch" }
            SToggle { id: floating; text: "Плаває"; toggleStyle: "switch" }
            SButton { text: "Скинути"; onTriggered: meshDemo.pts = meshDemo.start }
        }
    }
    SExample {
        title: "HierarchicalShapeStyle, ImagePaint, ShadowStyle"
        Repeater { model: ["primary", "secondary", "tertiary", "quaternary", "quinary"]; SState { id: lev; required property string modelData; caption: "." + modelData; SRoundedRectangle { width: 64; height: 64; cornerRadius: 16; level: lev.modelData } } }
        SState { caption: "ImagePaint"; SCircle { width: 64; height: 64; image: Image { source: "../assets/tile.png"; visible: false; mipmap: true } imageScale: 0.6 } }
        SState { caption: ".shadow(.drop)"; Item { width: 84; height: 72; SRoundedRectangle { width: 64; height: 64; x: 8; cornerRadius: 16; fill: Theme.raisedBg; shadowRadius: dropR.value; shadowOffset: Qt.point(0, 4) } } }
        SState { caption: ".shadow(.inner)"; SRoundedRectangle { width: 64; height: 64; cornerRadius: 16; fill: Theme.fill; innerShadowRadius: dropR.value; innerShadowOffset: Qt.point(0, 3); innerShadowColor: Qt.rgba(0, 0, 0, 0.8) } }
        Dial { id: dropR; name: "radius"; from: 0; to: 16; value: 8 }
    }
    SExample {
        id: fx
        title: ".blur, .brightness, .contrast, .saturation, .hueRotation, .grayscale, .colorInvert, .colorMultiply"
        SVisualEffect {
            width: 270; height: 180
            blur: fxBlur.value; brightness: fxBright.value; contrast: fxContrast.value; saturation: fxSat.value; hueRotation: fxHue.value; grayscale: fxGray.value; invert: fxInvert.isOn ? 1 : 0
            multiply: fxMul.isOn ? Theme.orange : "white"; luminanceToAlpha: fxAlpha.isOn
            Photo { anchors.fill: parent; label: "Захід сонця в горах" }
        }
        Grid {
            columns: 2; spacing: 10; columnSpacing: 18
            Dial { id: fxBlur; name: "blur"; from: 0; to: 20 }
            Dial { id: fxBright; name: "brightness"; from: -0.6; to: 0.6; value: 0; digits: 2 }
            Dial { id: fxContrast; name: "contrast"; from: 0; to: 2; value: 1; digits: 2 }
            Dial { id: fxSat; name: "saturation"; from: 0; to: 3; value: 1; digits: 2 }
            Dial { id: fxHue; name: "hueRotation"; from: 0; to: 360 }
            Dial { id: fxGray; name: "grayscale"; from: 0; to: 1; digits: 2 }
            SToggle { id: fxInvert; text: "colorInvert"; toggleStyle: "checkbox" }
            SToggle { id: fxMul; text: "colorMultiply(.orange)"; toggleStyle: "checkbox" }
            SToggle { id: fxAlpha; text: "luminanceToAlpha"; toggleStyle: "checkbox" }
            SButton { text: "Скинути"; controlSize: "small"; onTriggered: { fxBlur.value = 0; fxBright.value = 0; fxContrast.value = 1; fxSat.value = 1; fxHue.value = 0; fxGray.value = 0; fxInvert.isOn = false; fxMul.isOn = false; fxAlpha.isOn = false; } }
        }
    }
    SExample {
        title: ".blendMode"
        Repeater {
            model: ["normal", "multiply", "screen", "overlay", "darken", "lighten", "colorDodge", "colorBurn", "softLight", "hardLight", "difference", "exclusion", "hue", "saturation", "color", "luminosity", "sourceAtop", "destinationOver", "destinationOut", "plusDarker", "plusLighter"]
            SState {
                id: mix
                required property string modelData
                caption: "." + modelData
                Item {
                    width: 104; height: 70
                    Item { id: low; anchors.fill: parent; Photo { x: 0; y: 8; width: 80; height: 54 } }
                    Item { id: high; anchors.fill: parent; SCircle { x: 44; y: 5; width: 60; height: 60; gradient: SShapeGradient { stops: [Theme.orange, Theme.pink] } } }
                    SBlendMode { anchors.fill: parent; below: low; above: high; mode: mix.modelData }
                }
            }
        }
    }
    SExample {
        title: ".mask, .clipShape, .clipped, .compositingGroup"
        SState { caption: ".clipShape(Circle())"; SMask { width: 90; height: 90; mask: Component { SCircle { fill: "white" } } Photo { anchors.fill: parent } } }
        SState { caption: ".mask { Text }"; SMask { width: 180; height: 90; mask: Component { SText { text: "ГОРИ"; font.pixelSize: 62; weight: 900; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter } } Photo { anchors.fill: parent } } }
        SState { caption: ".mask { LinearGradient }"; SMask { width: 135; height: 90; mask: Component { SRectangle { gradient: SShapeGradient { stops: ["white", "transparent"] } } } Photo { anchors.fill: parent } } }
        SState { caption: "без групи, 50 %"; Item { width: 96; height: 90; Repeater { model: 2; SCircle { required property int index; x: index * 32; y: 12; width: 64; height: 64; opacity: 0.5; fill: index ? Theme.pink : Theme.blue } } } }
        SState { caption: ".compositingGroup"; Item { width: 96; height: 90; opacity: 0.5; layer.enabled: true; Repeater { model: 2; SCircle { required property int index; x: index * 32; y: 12; width: 64; height: 64; fill: index ? Theme.pink : Theme.blue } } } }
    }
    SExample {
        title: ".rotation3DEffect, .projectionEffect"
        Item {
            width: 230; height: 190
            Rectangle {
                id: card
                anchors.centerIn: parent; width: 170; height: 110; radius: Theme.radius.card
                layer.enabled: true; layer.smooth: true; layer.textureSize: Qt.size(width * 2, height * 2)
                gradient: Gradient { GradientStop { position: 0; color: Theme.indigo } GradientStop { position: 1; color: Theme.purple } }
                SText { x: 14; y: 12; text: "Картка"; style: "headline"; color: Theme.knob }
                SIcon { anchors { right: parent.right; bottom: parent.bottom; margins: 12 } name: "contactless"; size: 28; color: Theme.knob }
                transform: SRotation3DEffect { target: card; angle: spin.value; perspective: depth.value; axis: ({ x: Qt.vector3d(1, 0, 0), y: Qt.vector3d(0, 1, 0), z: Qt.vector3d(0, 0, 1) })[axisPick.selection] ?? Qt.vector3d(1, 1, 0); anchor: edge3.isOn ? Qt.point(0, 0.5) : Qt.point(0.5, 0.5) }
            }
        }
        Column {
            spacing: 10
            Dial { id: spin; name: "angle"; from: -180; to: 180; value: 40 }
            Dial { id: depth; name: "perspective"; from: 0; to: 2; value: 1; digits: 1 }
            Choice { id: axisPick; options: ["x", "y", "z", "xy"]; selection: "y" }
            SToggle { id: edge3; text: "anchor: .leading"; toggleStyle: "checkbox" }
        }
        SState { caption: "projectionEffect"; Item { width: 150; height: 120
            Photo { id: skewed; x: 10; y: 10; width: 120; height: 80; transform: SRotation3DEffect { target: skewed; projection: [1, 0.25, 0, 0, 1, 0, 0, 0.004, 1] } } } }
    }
    SExample {
        id: shaderDemo
        title: ".colorEffect, .distortionEffect, .layerEffect"
        note: "Води вказівником по малюнку: ripple і loupe беруть точку з нього."
        Choice { id: shaderPick; options: [{ text: "stripes" }, { text: "wave" }, { text: "ripple" }, { text: "pixellate" }, { text: "channels" }, { text: "loupe" }]; selection: "ripple" }
        Dial { id: shaderAmount; name: "amount"; from: 0; to: 1; value: 0.6; digits: 2 }
        SToggle { id: shaderRun; text: "Час іде"; toggleStyle: "switch" }
        SLayerEffect {
            id: water
            width: Math.min(420, parent.width); height: 220
            effect: shaderPick.selection; amount: shaderAmount.value; time: 0.35
            Photo { anchors.fill: parent }
            HoverHandler { id: over; onPointChanged: if (hovered) water.point = point.position }
            FrameAnimation { running: shaderRun.isOn && !Theme.reduceMotion && page.visible && page.onScreen(water); onTriggered: water.time += frameTime / Theme.slow }
        }
    }
    SExample {
        id: canvasDemo
        title: "Canvas, GraphicsContext, TimelineView(.animation)"
        note: "Кадри йдуть, лише поки приклад видно на екрані. Прокрути далі: лічильник стане."
        SToggle { id: canvasRun; text: "Анімація"; toggleStyle: "switch" }
        STimelineView {
            id: line
            width: parent.width; height: 170
            schedule: "animation"
            paused: !canvasRun.isOn || Theme.reduceMotion || !page.onScreen(line)
            SCanvas {
                id: canvas
                anchors.fill: parent
                label: "Хвилі з кіл"
                date: line.date
                renderer: (context, size, date) => {
                    const t = date.getTime() / 1000 % 1000 / Theme.slow, colors = [Theme.blue, Theme.purple, Theme.pink];
                    context.stroke(context.path(p => p.move(0, size.height / 2).addLine(size.width, size.height / 2)), Theme.separator, 1, [4, 4]);
                    context.layer(c => { c.blendMode = Theme.dark ? "plusLighter" : "multiply"; c.opacity = 0.75;
                        colors.forEach((color, k) => { for (let i = 0; i < 26; i++) { const x = (i + 0.5) / 26 * size.width, y = size.height / 2 + Math.sin(i * 0.38 + t * (1.2 + k * 0.4) + k * 2) * size.height * 0.3; c.fill(c.path(p => p.addEllipse(x - 9, y - 9, 18, 18)), color); } }); });
                    context.draw("Canvas", size.width / 2, 14);
                }
            }
        }
        result: `Кадрів: ${canvas.frames}`
    }
    SExample {
        title: "Image: .resizable, .scaledToFit, .scaledToFill, .interpolation, capInsets"
        component Frame: Rectangle { width: 120; height: 90; color: Theme.fill2; clip: true }
        SState { caption: "scaledToFit"; Frame { SImage { anchors.fill: parent; source: "../assets/landscape.png"; contentMode: "fit"; label: "Гори" } } }
        SState { caption: "scaledToFill"; Frame { SImage { anchors.fill: parent; source: "../assets/landscape.png"; contentMode: "fill" } } }
        SState { caption: "resizable()"; Frame { SImage { anchors.fill: parent; source: "../assets/landscape.png"; contentMode: "stretch" } } }
        SState { caption: "без resizable"; Frame { SImage { anchors.fill: parent; source: "../assets/landscape.png"; contentMode: "none" } } }
        SState { caption: "resizingMode: .tile"; Frame { SImage { anchors.fill: parent; source: "../assets/tile.png"; resizingMode: "tile" } } }
        SState { caption: "capInsets"; Frame { SImage { anchors.fill: parent; anchors.margins: 8; source: "../assets/cap.png"; capInsets: [18, 18, 18, 18] } } }
        SState { caption: "interpolation(.none)"; Frame { SImage { anchors.fill: parent; source: "../assets/pixels.png"; interpolation: "none" } } }
        SState { caption: "interpolation(.high)"; Frame { SImage { anchors.fill: parent; source: "../assets/pixels.png"; interpolation: "high" } } }
        SState { caption: ".template"; Frame { SImage { anchors.fill: parent; source: "../assets/pixels.png"; interpolation: "none"; renderingMode: "template" } } }
        SState { caption: "orientation: .right"; Frame { SImage { anchors.fill: parent; source: "../assets/landscape.png"; orientation: "right" } } }
        SState { caption: "orientation: .downMirrored"; Frame { SImage { anchors.fill: parent; source: "../assets/landscape.png"; orientation: "downMirrored" } } }
    }
    SExample {
        title: ".symbolVariant, .symbolRenderingMode, .imageScale, variableValue"
        Repeater { model: [[], ["fill"], ["slash"], ["circle"], ["circle", "fill"], ["square"], ["square", "fill"], ["circle", "fill", "slash"]]; SState { id: vari; required property var modelData; caption: modelData.length ? "." + Array.from(modelData).join(".") : ".none"; SImageSymbol { name: "notifications"; variants: Array.from(vari.modelData); size: 28; styles: [Theme.label] } } }
        Repeater { model: ["monochrome", "hierarchical", "palette", "multicolor"]; SState { id: rend; required property string modelData; caption: "." + modelData; Row { spacing: 6; Repeater { model: ["favorite", "sunny", "cloud"]; SImageSymbol { required property string modelData; name: modelData; size: 28; variants: rend.modelData === "multicolor" ? [] : ["circle", "fill"]; renderingMode: rend.modelData; styles: [rend.modelData === "palette" ? Theme.knob : Theme.accent, Theme.pink] } } } } }
        Repeater { model: ["small", "medium", "large"]; SState { id: scl; required property string modelData; caption: "." + modelData; SImageSymbol { name: "photo_camera"; imageScale: scl.modelData; size: 24; styles: [Theme.label] } } }
        SState { caption: "variableValue"; SImageSymbol { name: "volume_up"; size: 34; variableValue: volume.value; label: "Гучність" } }
        Dial { id: volume; name: "value"; from: 0; to: 1; value: 0.6; digits: 2 }
    }
    SExample {
        id: asyncDemo
        title: "AsyncImage, AsyncImagePhase"
        note: "«Повторити» проходить усі фази: очікування, потім картинка проявляється."
        SState { caption: ".empty"; SAsyncImage { waiting: true; url: "../assets/landscape.png"; label: "Очікує" } }
        SState { caption: ".success"; SAsyncImage { url: "../assets/landscape.png"; label: "Гори" } }
        SState { caption: ".failure"; SAsyncImage { id: broken; url: "../assets/landscape.png"; failed: true; label: "Гори"; onRetried: { waiting = true; arrive.restart(); } } }
        SButton { text: "Знову зламати"; enabled: broken.phase === "success"; onTriggered: broken.failed = true }
        Timer { id: arrive; interval: 900; onTriggered: broken.waiting = false }
        result: `Спроб: ${broken.attempts}`
    }
}
