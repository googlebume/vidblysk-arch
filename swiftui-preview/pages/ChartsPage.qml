import QtQuick
import "../kit"

SPage {
    id: page
    title: "Swift Charts"
    lead: "Наведи вказівник, перетягни або зайди клавішею Tab і йди стрілками. Кнопка у кутку діаграми показує ті самі числа таблицею."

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

    readonly property var months: ["Січ", "Лют", "Бер", "Кві", "Тра", "Чер", "Лип", "Сер"]
    readonly property var cities: ["Київ", "Львів", "Одеса"]
    function noise(i: int): real { const v = Math.sin(i * 127.1 + 11.7) * 43758.5453; return v - Math.floor(v); } // The same picture every time
    function half(w: real): real { return w > 620 ? (w - 14) / 2 : w; } // Two in a row while there is room
    property int seed: 0
    readonly property var sales: months.map((m, i) => ({ month: m, sum: Math.round(40 + noise(i + seed * 17) * 160) }))
    readonly property var byCity: [].concat(...months.slice(0, 6).map((m, i) => cities.map((c, k) => ({ month: m, city: c, sum: Math.round(20 + noise(i * 3 + k + 40 + seed * 31) * 70) }))))
    readonly property var days: Array.from({ length: 90 }, (_, i) => ({ day: new Date(2026, 7, 31 + i), price: 100 + i * 0.35 + Math.sin(i / 6) * 9 + noise(i) * 6, steps: Math.round(3000 + noise(i + 300) * 9000) }))
    readonly property var trend: [].concat(...cities.map((c, k) => months.map((m, i) => ({ month: m, city: c, value: Math.round(30 + k * 26 + Math.sin(i * 0.9 + k) * 13 + noise(i + k * 9) * 9) }))))

    SExample {
        title: "BarMark, .annotation, нові дані посеред анімації"
        note: "Натискай «Нові дані» швидко: стовпчики повертають до нової висоти, не втрачаючи швидкості."
        SChart {
            width: parent.width; height: 270
            title: "Продажі за місяць"; subtitle: "Тисяч гривень, 2026 рік"
            xAxis: ({ name: "Місяць" }); yAxis: ({ name: "Продажі" })
            showsTableButton: true
            SBarMark { data: page.sales; x: "month"; y: "sum"; annotation: d => d.sum }
        }
        SButton { text: "Нові дані"; icon: "shuffle"; onTriggered: page.seed++ }
        SButton { text: "Тричі поспіль"; onTriggered: { page.seed++; burst.left = 2; burst.restart(); } }
        Timer { id: burst; property int left: 0; interval: 140; repeat: true; onTriggered: { page.seed++; if (--left <= 0) stop(); } }
    }
    SExample {
        id: stackDemo
        title: "BarMark(…, stacking:), .foregroundStyle(by:), .position(by:)"
        Choice { id: stackKind; options: [{ text: "standard" }, { text: "normalized" }, { text: "grouped" }]; selection: "standard" }
        SToggle { id: noLviv; text: "Без Львова"; toggleStyle: "checkbox" }
        SChart {
            width: parent.width; height: 270
            label: "Продажі за містами"
            showsTableButton: true
            title: "Продажі за містами"
            SBarMark { data: page.byCity.filter(d => !noLviv.isOn || d.city !== "Львів"); x: "month"; y: "sum"; foregroundStyleBy: "city"; stacking: stackKind.selection; annotation: d => d.sum }
        }
    }
    SExample {
        title: "BarMark: горизонтальні, від'ємні значення"
        SChart {
            width: page.half(parent.width); height: 230
            title: "Час у застосунках"; subtitle: "Хвилин за день"
            SBarMark { data: [["Браузер", 142], ["Термінал", 118], ["Редактор", 96], ["Пошта", 41], ["Музика", 22]].map(r => ({ app: r[0], time: r[1] })); x: "time"; y: "app"; annotation: d => d.time }
        }
        SChart {
            width: page.half(parent.width); height: 230
            title: "Зміна до минулого місяця"; subtitle: "Відсотків"
            yAxis: ({ format: v => `${v > 0 ? "+" : ""}${v} %` })
            SBarMark { data: page.months.map((m, i) => ({ m, v: Math.round((page.noise(i + 70) - 0.45) * 40) })); x: "m"; y: "v"; annotation: d => d.v }
        }
    }
    SExample {
        title: "BarMark(x:yStart:yEnd:), BarMark(xStart:xEnd:y:)"
        note: "Проміжки: температура за тиждень і план робіт."
        SChart {
            width: page.half(parent.width); height: 230
            title: "Температура"
            yAxis: ({ format: v => `${v}°` })
            SBarMark { data: [["Пн", 8, 17], ["Вт", 9, 19], ["Ср", 11, 22], ["Чт", 12, 21], ["Пт", 7, 16], ["Сб", 6, 14], ["Нд", 8, 18]].map(r => ({ d: r[0], lo: r[1], hi: r[2] })); x: "d"; yStart: "lo"; yEnd: "hi"; maxWidth: 12; cornerRadius: 6; foregroundStyle: Theme.orange }
        }
        SChart {
            width: page.half(parent.width); height: 230
            title: "План робіт"
            SBarMark {
                data: [["Дизайн", 1, 9, "Готово"], ["Код", 6, 20, "Триває"], ["Перевірка", 16, 24, "Попереду"], ["Випуск", 24, 27, "Попереду"]].map(r => ({ job: r[0], from: new Date(2026, 9, r[1]), to: new Date(2026, 9, r[2]), state: r[3] }))
                xStart: "from"; xEnd: "to"; y: "job"; foregroundStyleBy: "state"; maxWidth: 16
            }
        }
    }
    SExample {
        title: "NumberBins, DateBins"
        Dial { id: bins; name: "Кошиків"; from: 4; to: 30; value: 12; step: 1 }
        SChart {
            id: histogram
            width: parent.width; height: 210
            label: "Розподіл часу відповіді"
            readonly property var times: Array.from({ length: 600 }, (_, i) => 120 + (page.noise(i) + page.noise(i + 1000) + page.noise(i + 2000)) * 90)
            xAxis: ({ title: "Час відповіді, мс" })
            SBarMark { data: histogram.numberBins(histogram.times, bins.value); xStart: "start"; xEnd: "end"; y: "count"; cornerRadius: 2 }
        }
        SChart {
            id: weekly
            width: parent.width; height: 180
            label: "Записів за тиждень"; title: "Записів за тиждень"
            SBarMark { data: weekly.dateBins(Array.from({ length: 240 }, (_, i) => new Date(2026, 8, 1 + Math.floor(Math.pow(page.noise(i), 0.7) * 70), 10)), "week"); x: "start"; y: "count" }
        }
    }
    SExample {
        title: "LineMark, .interpolationMethod, .symbol(by:), .lineStyle(by:)"
        note: "Назви стоять біля кінців ліній, у кожної серії ще й свій знак: колір не єдина ознака."
        SPicker { id: smooth; text: "interpolationMethod"; options: ["linear", "monotone", "catmullRom", "cardinal", "stepStart", "stepCenter", "stepEnd"]; selection: "monotone"; onPicked: tag => selection = tag }
        SToggle { id: marksOn; text: "Знаки"; isOn: true; toggleStyle: "checkbox" }
        SToggle { id: dashOn; text: "Пунктир за серією"; toggleStyle: "checkbox" }
        Dial { id: tension; name: "tension"; from: 0; to: 1; value: 0.4; digits: 1; visible: smooth.selection === "cardinal" }
        SChart {
            width: parent.width; height: 260
            title: "Відвідувачі за містами"
            seriesLabels: true; showsTableButton: true
            SLineMark { data: page.trend; x: "month"; y: "value"; foregroundStyleBy: "city"; interpolationMethod: smooth.selection; tension: tension.value; symbol: marksOn.isOn ? "by" : ""; dashBySeries: dashOn.isOn }
        }
    }
    SExample {
        title: "RuleMark, .chartXSelection(range:), шкала часу"
        note: "Протягни по графіку: побачиш зміну за проміжок. З клавіатури: Shift і стрілки. Клік або Esc знімає."
        SChart {
            id: stock
            width: parent.width; height: 260
            title: "Курс"; subtitle: "Вересень–листопад 2026"
            selectionMode: "range"; showsTableButton: true
            yAxis: ({ domain: [90, 150], values: [90, 110, 130, 150] })
            SAreaMark { data: page.days; x: "day"; yStart: () => 90; yEnd: "price"; gradientFill: true; hidden: false }
            SLineMark { data: page.days; x: "day"; y: "price" }
            SRuleMark { y: 120; annotation: () => "Ціль 120" }
        }
        result: stock.rangeStops.length > 1 ? `Вибрано днів: ${stock.rangeStops.length}` : ""
    }
    SExample {
        title: "AreaMark(…, stacking:)"
        Choice { id: areaKind; options: ["standard", "normalized", "center", "unstacked"]; selection: "standard" }
        SChart {
            width: parent.width; height: 250
            title: "Трафік за містами"; showsTableButton: true
            yAxis: areaKind.selection === "center" ? ({ labels: false }) : ({})
            SAreaMark { data: page.trend; x: "month"; y: "value"; foregroundStyleBy: "city"; stacking: areaKind.selection; interpolationMethod: "monotone"; markOpacity: areaKind.selection === "unstacked" ? 0.35 : 0.9 }
        }
    }
    SExample {
        title: "AreaMark(x:yStart:yEnd:)"
        note: "Смуга від найменшого до найбільшого і середнє лінією."
        SChart {
            id: band
            width: parent.width; height: 220
            label: "Пульс за день"
            readonly property var pulse: Array.from({ length: 24 }, (_, i) => { const m = 62 + Math.sin((i - 6) / 24 * 6.28) * 14 + page.noise(i + 5) * 8; return { t: new Date(2026, 9, 5, i), lo: m - 7 - page.noise(i) * 8, hi: m + 9 + page.noise(i + 50) * 22, mid: m }; })
            yAxis: ({ domain: [40, 120], name: "Пульс", title: "уд/хв" })
            SAreaMark { data: band.pulse; x: "t"; yStart: "lo"; yEnd: "hi"; series: "Межі"; foregroundStyle: Theme.pink; markOpacity: 0.25; interpolationMethod: "monotone" }
            SLineMark { data: band.pulse; x: "t"; y: "mid"; series: "Середнє"; foregroundStyle: Theme.pink; interpolationMethod: "monotone" }
        }
    }
    SExample {
        title: "PointMark, .symbol(by:), .symbolSize(by:)"
        note: "Вибирається найближча точка, влучати не треба. Стрілки йдуть до сусідньої у своєму напрямку."
        SChart {
            width: page.half(parent.width); height: 250
            title: "Зріст і вага"
            xAxis: ({ domain: [150, 200], format: v => `${Math.round(v)} см` }); yAxis: ({ domain: [40, 110], name: "кг" })
            SPointMark { data: Array.from({ length: 60 }, (_, i) => { const k = i % 3, h = 158 + k * 9 + page.noise(i) * 20; return { h: Math.round(h), w: Math.round(h * 0.9 - 88 + page.noise(i + 90) * 22), team: ["Група А", "Група Б", "Група В"][k] }; }); x: "h"; y: "w"; foregroundStyleBy: "team"; symbol: "by" }
        }
        SChart {
            width: page.half(parent.width); height: 250
            title: "Міста"; subtitle: "Площа кола: кількість мешканців"
            xAxis: ({ domain: [0, 100] }); yAxis: ({ domain: [0, 100] })
            SPointMark { data: Array.from({ length: 9 }, (_, i) => ({ a: 12 + page.noise(i + 7) * 76, b: 18 + page.noise(i + 33) * 64, n: 100 + Math.pow(page.noise(i + 61), 3) * 2800 })); x: "a"; y: "b"; symbolSizeBy: "n"; symbolSize: 44; markOpacity: 0.7 }
        }
    }
    SExample {
        title: "RectangleMark, теплова карта"
        SChart {
            width: parent.width; height: 230
            title: "Активність за годинами"; showsTableButton: true
            SRectangleMark {
                data: [].concat(...["Пн", "Вт", "Ср", "Чт", "Пт", "Сб", "Нд"].map((d, k) => Array.from({ length: 12 }, (_, i) => ({ d, h: `${i * 2}:00`, n: Math.round(100 * Math.max(0, Math.sin((i - 3) / 9 * 3.1) * (k > 4 ? 0.4 : 1) * (0.6 + page.noise(i + k * 12) * 0.4))) }))))
                x: "h"; y: "d"; colorValue: "n"; annotation: d => d.n
            }
        }
    }
    SExample {
        title: "SectorMark, .chartAngleSelection"
        note: "Кільце показує вибрану частку всередині. Стрілки йдуть по колу."
        SChart {
            width: page.half(parent.width); height: 250
            title: "Де ми були"
            SSectorMark { data: page.shares; angle: "n"; foregroundStyleBy: "name"; annotation: d => `${d.n} %` }
        }
        SChart {
            id: donut
            width: page.half(parent.width); height: 250
            title: "Пам'ять"; callout: false; showsTableButton: true
            SSectorMark { data: page.shares; angle: "n"; foregroundStyleBy: "name"; innerRadius: 0.62; angularInset: 1.5 }
            plotOverlay: Column {
                anchors.centerIn: parent
                SText { anchors.horizontalCenter: parent.horizontalCenter; text: donut.selectedSeries || "Разом"; style: "callout"; level: "secondary" }
                SText { anchors.horizontalCenter: parent.horizontalCenter; text: donut.selected ? `${donut.selected.rows[0].value} ГБ` : `${page.shares.reduce((t, d) => t + d.n, 0)} ГБ`; style: "title"; emphasized: true }
            }
        }
        SButton { text: "Нові дані"; icon: "shuffle"; onTriggered: page.sharesSeed++ }
    }
    property int sharesSeed: 0
    readonly property var shares: { // Whole percents, 100 in total
        const raw = ["Фото", "Застосунки", "Документи", "Система"].map((name, i) => ({ name, n: Math.round(10 + noise(i + 3 + sharesSeed * 7) * 22) })), rest = 100 - raw.reduce((t, d) => t + d.n, 0);
        return raw.concat([{ name: "Вільно", n: rest }]);
    }
    SExample {
        title: "LinePlot, AreaPlot: функції"
        Dial { id: freq; name: "Частота"; from: 0.5; to: 5; value: 1.5; digits: 1 }
        Dial { id: damp; name: "Згасання"; from: 0; to: 1; value: 0.25; digits: 2 }
        SChart {
            width: parent.width; height: 220
            label: "Згасальне коливання"
            xAxis: ({ domain: [0, 10] }); yAxis: ({ domain: [-1, 1], values: [-1, -0.5, 0, 0.5, 1] })
            SAreaPlot { series: "Огинальна"; plotted: x => [-Math.exp(-damp.value * x), Math.exp(-damp.value * x)]; markOpacity: 0.16; foregroundStyle: Theme.gray }
            SLinePlot { series: "Сигнал"; plotted: x => Math.exp(-damp.value * x) * Math.sin(freq.value * x * 2); samples: 240 }
        }
    }
    SExample {
        title: "PointPlot: 4000 точок одним малюнком"
        SChart {
            width: parent.width; height: 230
            label: "Хмара з 4000 точок"
            xAxis: ({ domain: [-4, 4] }); yAxis: ({ domain: [-4, 4], values: [-4, -2, 0, 2, 4] })
            SPointMark { data: Array.from({ length: 4000 }, (_, i) => { const r = Math.sqrt(-2 * Math.log(page.noise(i + 1) + 1e-6)), a = page.noise(i + 5000) * 6.283; return { a: r * Math.cos(a), b: r * Math.sin(a) * 0.6 + r * Math.cos(a) * 0.4 }; }); x: "a"; y: "b"; vectorized: true; symbolSize: 3; markOpacity: 0.55 }
        }
    }
    SExample {
        title: ".chartYScale(type:), .chartXAxis { AxisMarks }"
        Choice { id: scaleKind; options: [{ text: "linear" }, { text: "log" }, { text: "squareRoot" }, { text: "symmetricLog" }]; selection: "log" }
        SToggle { id: reversedOn; text: "Навпаки"; toggleStyle: "checkbox" }
        SToggle { id: leadingOn; text: "Вісь зліва"; toggleStyle: "checkbox" }
        SToggle { id: ownMarks; text: "Свої позначки"; toggleStyle: "checkbox" }
        SChart {
            width: parent.width; height: 230
            label: "Зростання аудиторії"; title: "Аудиторія"
            xAxis: ({ values: ownMarks.isOn ? [2010, 2015, 2020, 2025] : undefined, format: v => `${v}`, name: "Рік", grid: false })
            yAxis: ({ type: scaleKind.selection, reversed: reversedOn.isOn, position: leadingOn.isOn ? "leading" : "trailing", values: ownMarks.isOn ? [10, 1000, 100000] : undefined })
            SLineMark { data: Array.from({ length: 16 }, (_, i) => ({ x: 2010 + i, y: Math.round(12 * Math.pow(1.95, i)) })); x: "x"; y: "y"; symbol: "circle" }
        }
        SState {
            caption: "chartXAxis(.hidden), chartYAxis(.hidden)"
            SChart {
                width: 200; height: 56
                label: "Малий графік"; selectionMode: "none"
                xAxis: ({ hidden: true }); yAxis: ({ hidden: true })
                SLineMark { data: page.days.slice(0, 40); x: "day"; y: "price"; foregroundStyle: Theme.green }
            }
        }
    }
    SExample {
        title: ".chartScrollableAxes(.horizontal), .chartXVisibleDomain, .valueAligned"
        note: "Тягни або крути коліщатко з Shift. Зупиняється на початку тижня."
        SChart {
            id: scrolling
            width: parent.width; height: 240
            title: "Кроки"
            visibleDomain: 21 * 86400e3; scrollSnap: 7 * 86400e3
            SBarMark { data: page.days; x: "day"; y: "steps" }
        }
        SButton { text: "На початок"; onTriggered: scrolling.scrollTo(page.days[0].day) }
        SButton { text: "До жовтня"; onTriggered: scrolling.scrollTo(new Date(2026, 9, 5)) }
        result: scrolling.scrollPosition ? `chartScrollPosition: ${scrolling.formatDate(new Date(scrolling.scrollPosition + 43200e3), "full")}` : ""
    }
    SExample {
        title: ".chartOverlay, ChartProxy"
        note: "Свій елемент стоїть за координатами з positionForX і positionForY."
        SChart {
            id: proxy
            width: parent.width; height: 210
            label: "Подія на графіку"
            SLineMark { data: page.sales; x: "month"; y: "sum"; interpolationMethod: "monotone" }
            plotOverlay: Rectangle {
                readonly property var best: page.sales.reduce((a, b) => b.sum > a.sum ? b : a)
                readonly property point at: { proxy.model; proxy.contentW; return proxy.model ? Qt.point(proxy.positionForX(best.month), proxy.positionForY(best.sum)) : Qt.point(0, 0); }
                x: Math.max(0, Math.min(proxy.plotFrame.width - width, at.x - width / 2)); y: Math.max(0, at.y + 12)
                width: tag.width + 16; height: tag.height + 8; radius: height / 2; color: Theme.accent
                Behavior on x { SSpring {} }
                Behavior on y { SSpring {} }
                SText { id: tag; anchors.centerIn: parent; text: "Рекорд"; style: "caption"; emphasized: true; color: Theme.accentInk }
            }
        }
    }
    SExample {
        id: states
        title: "Стани"
        property var few: page.sales.slice(0, 4)
        SState { caption: "порожньо"; SChart { width: 220; height: 160; emptyNote: "Додай перший запис"; SBarMark { data: []; x: "month"; y: "sum" } } }
        SState { caption: "перше завантаження"; SChart { width: 220; height: 160; loading: true; SBarMark { data: []; x: "month"; y: "sum" } } }
        SState { caption: "оновлення: старі дані лишаються"; SChart { width: 220; height: 160; label: "Оновлення"; loading: true; SBarMark { data: states.few; x: "month"; y: "sum" } } }
        SState { caption: ".disabled(true)"; SChart { width: 220; height: 160; label: "Недоступна"; enabled: false; SBarMark { data: states.few; x: "month"; y: "sum" } } }
        SState { caption: "одне значення"; SChart { width: 220; height: 160; label: "Одне значення"; SLineMark { data: [{ x: 1, y: 5 }]; x: "x"; y: "y"; symbol: "circle" } } }
        SState { caption: "пропуски в даних"; SChart { width: 220; height: 160; label: "Пропуски"; SLineMark { data: [3, 5, 4, null, null, 6, 7, 5].map((y, x) => ({ x, y })); x: "x"; y: "y"; symbol: "circle" } } }
    }
    SExample {
        title: "Таблиця замість діаграми"
        SChart {
            width: parent.width; height: 210
            title: "Продажі за містами"; isTable: true; showsTableButton: true
            xAxis: ({ name: "Місяць" })
            SBarMark { data: page.byCity; x: "month"; y: "sum"; foregroundStyleBy: "city" }
        }
    }
    SExample {
        title: "Chart3D, SurfacePlot"
        SText { width: parent.width; wrapMode: Text.WordWrap; level: "secondary"; text: "Не перенесено: у системі немає Qt Quick 3D, а без нього вийшла б лише подібність." }
    }
}
