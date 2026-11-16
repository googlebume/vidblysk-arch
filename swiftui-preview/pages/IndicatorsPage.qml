import QtQuick
import "../kit"

SPage {
    id: page
    title: "ProgressView, Gauge"
    lead: "Показують, скільки зроблено і де значення в межах діапазону. Рухай слайдер: усі залежні індикатори йдуть за ним."
    readonly property var sizes: ["mini", "small", "regular", "large", "extraLarge"]
    property real level: 0.62

    SExample {
        title: "Рідке скло: design: \"glass\""
        note: "Кожне зростання посилає краплю, яка вливається в заповнення. На 100 % по ньому пробігає відблиск."
        Row {
            spacing: 10
            SButton { text: demo.running ? "Пауза" : "Запустити"; icon: demo.running ? "pause" : "play_arrow"; buttonStyle: "borderedProminent"; onTriggered: { if (!demo.running && demo.part >= 1) demo.part = 0; demo.running = !demo.running; } }
            SButton { text: "+ 15 %"; onTriggered: demo.part = Math.min(1, demo.part + 0.15) }
            SButton { text: "Спочатку"; icon: "replay"; onTriggered: { demo.running = false; demo.part = 0; } }
            SText { text: Math.round(demo.part * 100) + " %"; font.features: ({ tnum: 1 }); level: "secondary"; anchors.verticalCenter: parent.verticalCenter }
        }
        Timer {
            id: demo
            property real part: 0.35
            interval: 1100 * Theme.slow
            repeat: true
            triggeredOnStart: true
            onTriggered: { part = Math.min(1, part + 0.13); if (part >= 1) running = false; }
        }
        SLiquidTrackScene {
            id: scene
            width: parent.width
            Flow {
                width: parent.width
                spacing: 28
                Column {
                    width: Math.min(520, parent.width)
                    spacing: 20
                    SProgressView { width: parent.width; label: "Копіювання"; value: demo.part; design: "glass"; backdrop: scene.picture; controlSize: "extraLarge"; tint: Theme.blue }
                    SProgressView { width: parent.width; label: "Тривалість невідома"; design: "glass"; backdrop: scene.picture; controlSize: "large"; tint: Theme.teal; phase: demo.running ? "running" : "stalled"; message: "Чекаю на запуск" }
                    SGauge { width: parent.width; label: "Пам'ять"; value: demo.part; colors: [Theme.green, Theme.yellow, Theme.red]; design: "glass"; backdrop: scene.picture; controlSize: "large" }
                    SLevelIndicator { width: parent.width; label: "Рівень"; value: Math.round(demo.part * 10); warningValue: 7; criticalValue: 9; design: "glass"; backdrop: scene.picture; controlSize: "extraLarge" }
                    SLevelIndicator { width: parent.width; label: "Рівень за діапазонами"; value: Math.round(demo.part * 10); warningValue: 6; criticalValue: 9; tiered: true; design: "glass"; backdrop: scene.picture; controlSize: "large" }
                }
                Row {
                    spacing: 26
                    SProgressView { progressViewStyle: "circular"; value: demo.part; design: "glass"; backdrop: scene.picture; controlSize: "extraLarge"; tint: Theme.blue; anchors.verticalCenter: parent.verticalCenter }
                    SProgressView { progressViewStyle: "circular"; phase: demo.running ? "running" : "stalled"; design: "glass"; backdrop: scene.picture; controlSize: "extraLarge"; tint: Theme.pink; anchors.verticalCenter: parent.verticalCenter }
                    SGauge { gaugeStyle: "accessoryCircularCapacity"; value: demo.part; currentValueLabel: Math.round(demo.part * 100); colors: [Theme.green, Theme.yellow, Theme.red]; design: "glass"; backdrop: scene.picture; controlSize: "extraLarge"; anchors.verticalCenter: parent.verticalCenter }
                }
            }
        }
    }
    SExample {
        title: "Спільне значення"
        SSlider { text: "Значення"; value: page.level; width: 420; minimumLabel: "0"; maximumLabel: "100"; onEdited: v => page.level = v }
        SText { text: Math.round(page.level * 100) + " %"; font.features: ({ tnum: 1 }); level: "secondary"; height: 26 * Math.max(1, Theme.textScale); verticalAlignment: Text.AlignVCenter }
    }
    SExample {
        title: "ProgressView(value:total:).progressViewStyle(.linear)"
        SProgressView { label: "Копіювання фото"; value: page.level * 248; total: 248; currentValueLabel: `${Math.round(page.level * 248)} з 248` }
        SProgressView { label: "Тривалість невідома"; currentValueLabel: "Шукаю пристрої" }
        SProgressView { label: ".tint(.purple)"; value: page.level; tint: Theme.purple; currentValueLabel: Math.round(page.level * 100) + " %" }
        SProgressView { label: "Лише початок"; value: 0; currentValueLabel: "0 %" }
    }
    SExample {
        title: "Призупинено, помилка, готово"
        note: "phase і message: що сталося і що з цим робити. Висота в усіх однакова."
        SProgressView { label: "Завантаження"; value: 0.4; phase: "stalled"; message: "Немає мережі, чекаю" }
        SProgressView { label: "Завантаження"; value: 0.7; phase: "failed"; message: "Диск повний" }
        SProgressView { label: "Завантаження"; value: 0.9; phase: "finished"; message: "Готово" }
        SProgressView { width: Math.max(90, implicitWidth); progressViewStyle: "circular"; value: 0.7; phase: "failed"; message: "Помилка" }
        SProgressView { width: Math.max(90, implicitWidth); progressViewStyle: "circular"; value: 1; phase: "finished"; message: "Готово" }
    }
    SExample {
        title: "ProgressView().progressViewStyle(.circular)"
        Repeater { model: page.sizes; SState { id: c1; required property string modelData; caption: "." + modelData; Row { spacing: 10; SProgressView { progressViewStyle: "circular"; controlSize: c1.modelData } SProgressView { progressViewStyle: "circular"; value: page.level; controlSize: c1.modelData } } } }
        SProgressView { progressViewStyle: "circular"; label: "Експорт"; value: page.level; currentValueLabel: Math.round(page.level * 100) + " %"; width: 90 }
    }
    SExample {
        id: timed
        title: "ProgressView(timerInterval:countsDown:)"
        property var span: [new Date(), new Date(Date.now() + 42000)]
        SProgressView { label: "Залишилося"; interval: timed.span }
        SProgressView { label: "Минуло"; interval: timed.span; countsDown: false }
        SProgressView { progressViewStyle: "circular"; interval: timed.span; width: 60 }
        SButton { text: "Почати знову"; icon: "replay"; onTriggered: timed.span = [new Date(), new Date(Date.now() + 42000)] }
    }
    SExample {
        title: ".controlSize(…) для смуги"
        Repeater { model: page.sizes; SProgressView { required property string modelData; label: "." + modelData; width: 150; value: page.level; controlSize: modelData } }
    }

    SExample {
        title: "Gauge(…).gaugeStyle(.linearCapacity)"
        SGauge { label: "Пам'ять"; value: page.level; currentValueLabel: `${(page.level * 32).toFixed(1)} ГБ`; minimumValueLabel: "0"; maximumValueLabel: "32" }
        SGauge { label: ".tint(Gradient(…))"; value: page.level; colors: [Theme.green, Theme.yellow, Theme.red]; currentValueLabel: Math.round(page.level * 100) + " %" }
        Repeater { model: page.sizes; SGauge { required property string modelData; label: "." + modelData; width: 140; value: page.level; controlSize: modelData } }
    }
    SExample {
        title: ".accessoryLinear, .accessoryLinearCapacity"
        SState { caption: ".accessoryLinear"; SGauge { gaugeStyle: "accessoryLinear"; label: "Температура"; value: page.level; minimumValueLabel: "−5°"; maximumValueLabel: "28°"; colors: [Theme.blue, Theme.green, Theme.yellow, Theme.orange] } }
        SState { caption: "один колір"; SGauge { gaugeStyle: "accessoryLinear"; value: page.level; tint: Theme.teal } }
        SState { caption: ".accessoryLinearCapacity"; SGauge { gaugeStyle: "accessoryLinearCapacity"; label: "Батарея"; value: page.level; tint: Theme.green; minimumValueLabel: "0"; maximumValueLabel: "100" } }
    }
    SExample {
        title: ".accessoryCircular, .accessoryCircularCapacity"
        SState { caption: "межі"; SGauge { gaugeStyle: "accessoryCircular"; label: "Температура"; value: page.level; currentValueLabel: Math.round(-5 + page.level * 33) + "°"; minimumValueLabel: "−5"; maximumValueLabel: "28"; colors: [Theme.blue, Theme.green, Theme.yellow, Theme.orange] } }
        SState { caption: "підпис"; SGauge { gaugeStyle: "accessoryCircular"; label: "AQI"; value: page.level; currentValueLabel: Math.round(page.level * 200); colors: [Theme.green, Theme.yellow, Theme.red, Theme.purple] } }
        SState { caption: "символ"; SGauge { gaugeStyle: "accessoryCircular"; label: "Вологість"; icon: "water_drop"; value: page.level; currentValueLabel: Math.round(page.level * 100); tint: Theme.cyan } }
        SState { caption: "стрілка"; SGauge { gaugeStyle: "accessoryCircular"; label: "Тиск"; needle: true; value: page.level; tint: Theme.gray } }
        SState { caption: "Capacity"; SGauge { gaugeStyle: "accessoryCircularCapacity"; label: "Диск"; value: page.level; currentValueLabel: Math.round(page.level * 100) + "%"; tint: Theme.mint } }
        SState { caption: "Capacity, градієнт"; SGauge { gaugeStyle: "accessoryCircularCapacity"; label: "Мета"; value: page.level; currentValueLabel: Math.round(page.level * 10); colors: [Theme.pink, Theme.orange] } }
        SState { caption: "Capacity, open"; SGauge { gaugeStyle: "accessoryCircularCapacity"; open: true; label: "Мета"; icon: "bolt"; value: page.level; currentValueLabel: Math.round(page.level * 100); tint: Theme.orange } }
        Repeater { model: page.sizes; SState { id: g1; required property string modelData; caption: "." + modelData; SGauge { gaugeStyle: "accessoryCircularCapacity"; label: g1.caption; value: page.level; controlSize: g1.modelData } } }
    }
    SExample {
        title: "Gauge(…).gaugeStyle(.circular)"
        note: "Велика шкала в дусі watchOS, з крапкою або стрілкою."
        SGauge { gaugeStyle: "circular"; label: "км/год"; needle: true; value: page.level * 220; to: 220; currentValueLabel: Math.round(page.level * 220); minimumValueLabel: "0"; maximumValueLabel: "220"; colors: [Theme.green, Theme.yellow, Theme.red] }
        SGauge { gaugeStyle: "circular"; label: "вологість"; value: page.level; currentValueLabel: Math.round(page.level * 100) + "%"; tint: Theme.cyan }
        SGauge { gaugeStyle: "circular"; controlSize: "small"; label: "мала"; needle: true; value: page.level }
    }
    SExample {
        id: rated
        title: "NSLevelIndicator: .rating"
        note: "Клік, перетягування, стрілки, цифри. Клік по останній вибраній зірці забирає її."
        property int stars: 3
        result: `Оцінка: ${stars} з 5`
        SState { caption: "можна змінити"; SRatingIndicator { value: 3; onEdited: v => rated.stars = v } }
        SState { caption: "порожня"; SRatingIndicator { value: 0 } }
        SState { caption: "лише показ"; SRatingIndicator { value: 4; editable: false } }
        SState { caption: "свій символ"; SRatingIndicator { value: 2; symbol: "favorite"; tint: Theme.pink } }
        SState { caption: ".disabled(true)"; SRatingIndicator { value: 3; enabled: false } }
        Repeater { model: page.sizes; SState { id: r1; required property string modelData; caption: "." + modelData; SRatingIndicator { value: 2; maximum: 3; controlSize: r1.modelData } } }
    }
    SExample {
        title: "NSLevelIndicator: .discreteCapacity, .continuousCapacity, .relevancy"
        SState { caption: "дискретний"; SLevelIndicator { label: "Рівень"; value: page.level * 10 } }
        SState { caption: "попередження з 6, критично з 8"; SLevelIndicator { label: "Навантаження"; value: page.level * 10; warningValue: 6; criticalValue: 8 } }
        SState { caption: "tiered"; SLevelIndicator { label: "Гучність"; value: page.level * 10; warningValue: 6; criticalValue: 9; tiered: true } }
        SState { caption: "малі значення погані"; SLevelIndicator { label: "Заряд"; value: page.level * 10; warningValue: 4; criticalValue: 2 } }
        SState { caption: "неперервний"; SLevelIndicator { label: "Місце"; levelStyle: "continuousCapacity"; value: page.level * 10; warningValue: 6; criticalValue: 8 } }
        SState { caption: "відповідність"; SLevelIndicator { label: "Відповідність"; levelStyle: "relevancy"; value: page.level * 10 } }
        Repeater { model: page.sizes; SState { id: l1; required property string modelData; caption: "." + modelData; SLevelIndicator { width: 110; label: l1.caption; to: 5; value: page.level * 5; controlSize: l1.modelData } } }
    }
    SExample {
        title: "Кільця активності"
        note: "Вигляд, а не дані: HealthKit є лише в Apple. Понад 100 % показано як повне кільце."
        SActivityRings { rings: [{ value: page.level, color: Theme.pink, label: "Рух" }, { value: page.level * 1.3, color: Theme.green, label: "Вправи" }, { value: page.level * 0.7, color: Theme.cyan, label: "Стояння" }] }
        SActivityRings { implicitWidth: 60; implicitHeight: 60; rings: [{ value: page.level, color: Theme.pink, label: "Рух" }, { value: 0.5, color: Theme.green, label: "Вправи" }] }
    }
}
