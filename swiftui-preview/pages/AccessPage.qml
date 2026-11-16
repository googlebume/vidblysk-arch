import QtQuick
import QtQuick.Window
import "../kit"

SPage {
    id: page
    title: "Фокус і доступність"
    lead: "Пройди сторінку клавішею Tab. Перемикачі контрасту, руху й розміру тексту вгорі діють на все."
    readonly property Item focused: Window.activeFocusItem
    readonly property string focusedName: focused ? (focused.label || focused.Accessible.name || "без назви") : "нічого"
    property bool ownOrder: false
    property string pressed: "нічого"
    property bool noColor: true
    property string said: ""
    property string shortcut: ""
    property real typeScale: 1
    property bool rtl: true
    function say(text: string, urgent: bool): void {
        said = (urgent ? "Одразу: " : "Після поточної фрази: ") + text;
        page.Accessible.announce(text, urgent ? Accessible.Assertive : Accessible.Polite);
    }
    Accessible.role: Accessible.Pane
    Accessible.name: title

    SExample {
        title: "Порядок фокусу: Tab, KeyNavigation"
        note: "Типово фокус іде за читанням. Власний порядок веде 1 → 3 → 2 → 4."
        result: `Зараз у фокусі: ${page.focusedName}`
        SButton { text: "Власний порядок"; toggled: page.ownOrder; onTriggered: page.ownOrder = !page.ownOrder }
        SButton { id: one; text: "1"; label: "Перша"; KeyNavigation.tab: page.ownOrder ? three : two }
        SButton { id: two; text: "2"; label: "Друга"; KeyNavigation.tab: page.ownOrder ? four : three; KeyNavigation.backtab: page.ownOrder ? three : one }
        SButton { id: three; text: "3"; label: "Третя"; KeyNavigation.tab: page.ownOrder ? two : four; KeyNavigation.backtab: page.ownOrder ? one : two }
        SButton { id: four; text: "4"; label: "Четверта"; KeyNavigation.backtab: page.ownOrder ? two : three }
    }
    SExample {
        id: form
        title: "@FocusState, .focused(_:equals:), .onSubmit"
        note: "Return переходить до наступного поля. «Увійти» ставить фокус у перше порожнє."
        readonly property var fields: [login, mail, city]
        function next(from: int): void { from < 2 ? fields[from + 1].input.forceActiveFocus(Qt.TabFocusReason) : submit(); }
        function submit(): void {
            const empty = fields.find(f => f.text.trim() === "");
            for (const f of fields) f.invalid = f.text.trim() === "";
            if (empty) { empty.input.forceActiveFocus(Qt.TabFocusReason); result = `Заповни поле «${empty.label}»`; page.say(result, true); }
            else { page.focused.focus = false; result = "Готово, фокус знято"; }
        }
        SAccessField { id: login; label: "Ім'я"; placeholder: label; onSubmitted: form.next(0); onEdited: invalid = false }
        SAccessField { id: mail; label: "Пошта"; placeholder: label; onSubmitted: form.next(1); onEdited: invalid = false }
        SAccessField { id: city; label: "Місто"; placeholder: label; onSubmitted: form.next(2); onEdited: invalid = false }
        SButton { text: "Увійти"; buttonStyle: "borderedProminent"; onTriggered: form.submit() }
        SButton { text: "focused = .mail"; onTriggered: mail.input.forceActiveFocus(Qt.TabFocusReason) }
    }
    SExample {
        title: ".focusSection(), .prefersDefaultFocus(in:), resetFocus"
        note: "Tab переходить між групами, стрілки ходять усередині. Перший захід потрапляє на «Типова», далі фокус пам'ятає місце."
        Repeater {
            model: 2
            Rectangle {
                id: panel
                required property int index
                property alias section: section
                width: section.width + 24; height: section.height + 24
                radius: Theme.radius.card
                color: section.activeFocus ? Qt.alpha(Theme.accent, 0.12) : Theme.fill2
                border { width: 1; color: section.activeFocus ? Theme.accent : Theme.separator }
                SAccessFocusSection {
                    id: section
                    x: 12; y: 12
                    defaultItem: preferred
                    Accessible.name: "Група " + (panel.index + 1)
                    Grid {
                        columns: 2; spacing: 8
                        SButton { text: "Верх" }
                        SButton { text: "Праворуч" }
                        SButton { text: "Низ" }
                        SButton { id: preferred; text: "Типова" }
                    }
                }
            }
        }
        SButton { text: "resetFocus(in:)"; onTriggered: parent.children[0].section.resetFocus() }
    }
    SExample {
        title: ".focusable(), .focusEffectDisabled()"
        note: "Своя поверхня стає зупинкою для Tab. Кільце повторює її форму, або його замінює власний ефект."
        Repeater {
            model: [["Кільце за формою", 12, true], ["Кругла", 48, true], ["Власний ефект", 12, false], [".focusable(false)", 12, false]]
            SControl {
                id: card
                required property var modelData
                required property int index
                width: index === 1 ? 96 : cardText.implicitWidth + 36; height: 96
                focusable: index !== 3
                label: modelData[0]
                scale: index === 2 && focusVisible && !Theme.reduceMotion ? 1.06 : 1
                Behavior on scale { SSpring { response: 0.3; dampingFraction: 0.6; epsilon: 0.001 } }
                Rectangle {
                    anchors.fill: parent; radius: card.modelData[1]
                    color: card.down ? Theme.fillPressed : card.index === 2 && card.focusVisible ? Theme.accent : card.hovered ? Theme.fillHover : Theme.fill
                    Behavior on color { enabled: !card.down; SFade {} }
                    SFocusRing { shown: card.focusVisible && card.modelData[2] }
                }
                SText { id: cardText; anchors.centerIn: parent; text: card.modelData[0]; color: card.index === 2 && card.focusVisible && !card.down ? Theme.accentInk : Theme.label }
            }
        }
    }
    SExample {
        title: ".onKeyPress(phases:), .onModifierKeysChanged"
        note: "Клацни в рамку й натискай клавіші. Tab не перехоплюється, тож із рамки можна вийти."
        Item {
            id: pad
            property string label: "Поле для клавіш"
            property string phase: "—"
            property string key: "—"
            property int mods: 0
            property int count: 0
            readonly property var names: ({ [Qt.Key_Left]: "←", [Qt.Key_Right]: "→", [Qt.Key_Up]: "↑", [Qt.Key_Down]: "↓", [Qt.Key_Space]: "Пробіл", [Qt.Key_Return]: "Return", [Qt.Key_Enter]: "Enter", [Qt.Key_Escape]: "Esc",
                [Qt.Key_Backspace]: "Backspace", [Qt.Key_Delete]: "Delete", [Qt.Key_Home]: "Home", [Qt.Key_End]: "End", [Qt.Key_PageUp]: "Page Up", [Qt.Key_PageDown]: "Page Down" })
            readonly property var flags: ({ [Qt.Key_Shift]: Qt.ShiftModifier, [Qt.Key_Control]: Qt.ControlModifier, [Qt.Key_Alt]: Qt.AltModifier, [Qt.Key_Meta]: Qt.MetaModifier })
            function take(event: var, to: string): void {
                if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) return; // .ignored
                event.accepted = true; // .handled
                const flag = flags[event.key];
                if (flag) { mods = to === ".up" ? mods & ~flag : mods | flag; return; } // The event of the modifier itself comes before its flag
                mods = event.modifiers & (Qt.ShiftModifier | Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier);
                phase = to; count++;
                key = names[event.key] ?? (event.key >= Qt.Key_F1 && event.key <= Qt.Key_F12 ? "F" + (event.key - Qt.Key_F1 + 1)
                    : event.key > 32 && event.key < 127 ? String.fromCharCode(event.key) : event.text.trim() || "код " + event.key);
            }
            width: parent.width; height: padColumn.implicitHeight + 32
            activeFocusOnTab: true
            onActiveFocusChanged: if (!activeFocus) mods = 0
            Accessible.role: Accessible.Pane; Accessible.name: label; Accessible.focusable: true
            Keys.onPressed: event => take(event, event.isAutoRepeat ? ".repeat" : ".down")
            Keys.onReleased: event => { if (!event.isAutoRepeat) take(event, ".up"); }
            Rectangle { anchors.fill: parent; radius: Theme.radius.control; color: Theme.controlBg; border { width: 1; color: Theme.controlBorder } SFocusRing { shown: pad.activeFocus } }
            TapHandler { onPressedChanged: if (pressed) pad.forceActiveFocus(Qt.MouseFocusReason) }
            Column {
                id: padColumn
                x: 16; y: 16
                spacing: 12
                Row {
                    spacing: 6
                    Repeater { model: [["Shift", Qt.ShiftModifier], ["Ctrl", Qt.ControlModifier], ["Alt", Qt.AltModifier], ["Super", Qt.MetaModifier]]
                        SAccessKey { required property var modelData; text: modelData[0]; lit: (pad.mods & modelData[1]) !== 0 } }
                    SAccessKey { text: pad.key; lit: pad.phase === ".down" || pad.phase === ".repeat" }
                }
                SText { text: `phase: ${pad.phase}   подій: ${pad.count}`; level: "secondary"; font.features: ({ tnum: 1 }) }
            }
        }
    }
    SExample {
        title: ".keyboardShortcut(_:modifiers:)"
        note: "Натисни скорочення будь-де на цій сторінці або клацни рядок."
        result: page.shortcut ? `Спрацювало: ${page.shortcut}` : ""
        Column {
            width: parent.width
            Repeater {
                model: [["Зберегти", "Ctrl+S"], ["Зберегти як…", "Ctrl+Shift+S"], ["Знайти", "Ctrl+F"], ["Перейменувати", "F2"], ["Підтвердити", "Ctrl+Return"], ["Скасувати", "Ctrl+."]]
                SControl {
                    id: command
                    required property var modelData
                    required property int index
                    width: parent.width; height: commandName.implicitHeight + 20
                    label: modelData[0]
                    Accessible.description: modelData[1]
                    function run(): void { page.shortcut = modelData[0]; flash.restart(); }
                    onClicked: run()
                    Shortcut { sequence: command.modelData[1]; onActivated: command.run() }
                    Timer { id: flash; interval: 450 }
                    Rectangle { anchors.fill: parent; radius: Theme.radius.small; color: command.down ? Theme.fillPressed : command.hovered ? Theme.fill2 : command.index % 2 ? Theme.alternateRow : "transparent"; SFocusRing { shown: command.focusVisible; gap: -3 } }
                    SText { id: commandName; x: 10; anchors.verticalCenter: parent.verticalCenter; text: command.modelData[0] }
                    Row {
                        anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                        spacing: 4
                        Repeater { model: command.modelData[1].split("+"); SAccessKey { required property string modelData; text: modelData; lit: flash.running } }
                    }
                }
            }
        }
    }
    SExample {
        title: ".onHover, .onContinuousHover, .hoverEffect"
        Rectangle {
            width: 230; height: 96; radius: Theme.radius.control
            color: spot.hovered ? Theme.fillHover : Theme.fill
            Behavior on color { SFade {} }
            HoverHandler { id: spot }
            Rectangle { visible: spot.hovered; x: spot.point.position.x - 20; y: spot.point.position.y - 20; width: 40; height: 40; radius: 20; color: "transparent"; border { width: 2; color: Theme.accent } }
            SText { anchors.centerIn: parent; text: spot.hovered ? `.active(${Math.round(spot.point.position.x)}, ${Math.round(spot.point.position.y)})` : ".ended"; font.features: ({ tnum: 1 }) }
        }
        Repeater {
            model: [".highlight", ".lift"]
            Rectangle {
                id: hoverCard
                required property string modelData
                readonly property bool lift: modelData === ".lift"
                width: 120; height: 96; radius: Theme.radius.control
                color: over.hovered && !lift ? Theme.fillPressed : Theme.fill
                scale: over.hovered && lift && !Theme.reduceMotion ? 1.07 : 1
                border { width: over.hovered && lift ? 1 : 0; color: Theme.accent }
                Behavior on color { SFade {} }
                Behavior on scale { SSpring { response: 0.3; dampingFraction: 0.65; epsilon: 0.001 } }
                HoverHandler { id: over }
                SText { anchors.centerIn: parent; text: hoverCard.modelData }
            }
        }
    }
    SExample {
        title: ".pointerStyle(_:), .pointerVisibility(.hidden)"
        note: "Наведи вказівник. Угорі назва SwiftUI, унизу Qt; прочерк означає, що у SwiftUI такої форми немає. Для .zoomIn і .zoomOut форм у Qt немає."
        spacing2: 8
        Repeater {
            model: [[".default", "ArrowCursor"], [".link", "PointingHandCursor"], [".horizontalText", "IBeamCursor"], [".grabIdle", "OpenHandCursor"], [".grabActive", "ClosedHandCursor"], [".rectSelection", "CrossCursor"],
                [".columnResize", "SplitHCursor"], [".rowResize", "SplitVCursor"], [".frameResize(.trailing)", "SizeHorCursor"], [".frameResize(.bottom)", "SizeVerCursor"], [".frameResize(.topLeading)", "SizeFDiagCursor"], [".frameResize(.topTrailing)", "SizeBDiagCursor"],
                ["—", "SizeAllCursor"], ["—", "UpArrowCursor"], ["—", "WaitCursor"], ["—", "BusyCursor"], ["—", "ForbiddenCursor"], ["—", "WhatsThisCursor"], ["—", "DragCopyCursor"], ["—", "DragMoveCursor"], ["—", "DragLinkCursor"], [".hidden", "BlankCursor"]]
            Rectangle {
                id: shape
                required property var modelData
                width: Math.round(172 * Math.max(1, Theme.textScale * 0.95)); height: shapeText.implicitHeight + 16
                radius: Theme.radius.small
                color: shapeHover.hovered ? Theme.fillHover : Theme.fill
                HoverHandler { id: shapeHover; cursorShape: Qt[shape.modelData[1]] }
                Column {
                    id: shapeText
                    x: 10; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 20
                    SText { width: parent.width; elide: Text.ElideRight; text: shape.modelData[0]; style: "callout" }
                    SText { width: parent.width; elide: Text.ElideRight; text: shape.modelData[1]; style: "caption"; level: "secondary" }
                }
            }
        }
    }
    SExample {
        title: "Dynamic Type, ViewThatFits"
        note: "Коли рядок не вміщується, він складається у стовпчик. Текст переноситься, а не обрізається."
        SColorTabs { label: "Розмір тексту"; options: ["100 %", "150 %", "200 %", "300 %"]; currentIndex: [1, 1.5, 2, 3].indexOf(page.typeScale); onPicked: i => page.typeScale = [1, 1.5, 2, 3][i] }
        Rectangle {
            id: sample
            readonly property real inner: width - 32
            readonly property bool fits: person.implicitWidth + call.implicitWidth + 60 * page.typeScale <= inner
            width: Math.min(parent.width, 440); height: stack.implicitHeight + 32
            radius: Theme.radius.control
            color: Theme.fill2
            border { width: 1; color: Theme.separator }
            Grid {
                id: stack
                x: 16; y: 16
                columns: sample.fits ? 3 : 1
                spacing: 12
                verticalItemAlignment: Grid.AlignVCenter
                SIcon { name: "account_circle"; filled: true; size: 36 * page.typeScale; color: Theme.accent }
                Column {
                    id: words
                    width: sample.fits ? sample.inner - 36 * page.typeScale - call.width - 24 : sample.inner
                    SText { id: person; width: Math.min(implicitWidth, parent.width); text: "Олена Коваленко"; emphasized: true; wrapMode: Text.Wrap; font.pixelSize: Theme.textSize("body") * page.typeScale }
                    SText { width: parent.width; text: "Зустріч о 14:30, другий поверх"; level: "secondary"; wrapMode: Text.Wrap; font.pixelSize: Theme.textSize("callout") * page.typeScale }
                }
                SControl {
                    id: call
                    label: "Подзвонити"
                    implicitWidth: callText.implicitWidth + 24; implicitHeight: callText.implicitHeight + 12
                    onClicked: page.say("Дзвоню Олені", false)
                    Rectangle { anchors.fill: parent; radius: Theme.radius.control; color: call.down ? Theme.mix(Theme.accent, "#000000", 0.2) : Theme.accent; SFocusRing { shown: call.focusVisible } }
                    SText { id: callText; anchors.centerIn: parent; text: call.label; color: Theme.accentInk; font.weight: 600; font.pixelSize: Theme.textSize("body") * page.typeScale }
                }
            }
        }
    }
    SExample {
        id: tokens
        readonly property var inks: [["label", Theme.label], ["label2", Theme.label2], ["label3", Theme.label3], ["placeholder", Theme.placeholder], ["link", Theme.link], ["accent", Theme.accent], ["destructive", Theme.destructive], ["success", Theme.success]]
        readonly property var surfaces: [["windowBg", Theme.windowBg], ["groupedBg", Theme.groupedBg], ["controlBg", Theme.controlBg]]
        title: "Контраст токенів теми"
        note: "Справжні відношення WCAG для поточної теми, прозорі кольори змішано з тлом. Тексту треба 4.5, межам елементів і великому тексту 3."
        Column {
            spacing: 6
            Repeater {
                model: tokens.inks
                Flow {
                    id: inkRow
                    required property var modelData
                    readonly property real chip: Math.round(136 * Math.max(1, Theme.textScale))
                    width: Math.min(tokens.width - 36, Math.round(84 * Theme.textScale) + chip * 3 + 18)
                    spacing: 6
                    SText { width: Math.round(84 * Theme.textScale); topPadding: 5; text: inkRow.modelData[0]; style: "callout"; level: "secondary" }
                    Repeater { model: tokens.surfaces; SAccessContrast { required property var modelData; width: inkRow.chip; ink: inkRow.modelData[1]; surface: modelData[1]; caption: modelData[0] } }
                }
            }
        }
        Column {
            spacing: 6
            SText { text: "Текст на акценті, вибирає Theme.onColor"; style: "callout"; level: "secondary" }
            Grid { columns: 2; spacing: 6; Repeater { model: ["blue", "purple", "pink", "orange", "green", "gray", "red"]; SAccessContrast { required property string modelData; width: Math.round(132 * Math.max(1, Theme.textScale)); surface: Theme.system(modelData); ink: Theme.onColor(surface); caption: modelData } } }
            SText { text: "Не текст, треба 3"; style: "callout"; level: "secondary"; topPadding: 6 }
            Grid { columns: 2; spacing: 6; Repeater { model: [["controlBorder", Theme.controlBorder], ["focusRing", Theme.focusRing], ["track", Theme.track], ["separator", Theme.separator]]; SAccessContrast { required property var modelData; width: Math.round(150 * Math.max(1, Theme.textScale)); required: 3; ink: modelData[1]; surface: Theme.groupedBg; caption: modelData[0] } } }
        }
    }
    SExample {
        title: "Калькулятор контрасту"
        SColorPicker { id: ink; title: "Текст"; selection: Theme.gray }
        SColorPicker { id: paper; title: "Тло"; selection: Theme.windowBg; supportsOpacity: false }
        SAccessContrast { ink: ink.selection; surface: paper.selection; caption: "Звичайний текст" }
        SAccessContrast { ink: ink.selection; surface: paper.selection; required: 3; caption: "Великий, від 18 pt" }
        SAccessContrast { ink: ink.selection; surface: paper.selection; required: 7; caption: "AAA" }
    }
    SExample {
        title: "accessibilityDifferentiateWithoutColor"
        note: "Стан передають форма й слово. Без них чотири крапки відрізняються лише кольором."
        SButton { text: "Не лише колір"; toggled: page.noColor; onTriggered: page.noColor = !page.noColor }
        Repeater {
            model: [["Працює", "green", "check_circle"], ["Попередження", "yellow", "warning"], ["Помилка", "red", "cancel"], ["Вимкнено", "gray", "do_not_disturb_on"]]
            Row {
                id: status
                required property var modelData
                height: Theme.metrics("regular").height; spacing: 6
                Accessible.role: Accessible.StaticText
                Accessible.name: modelData[0]
                Item {
                    width: 18; height: parent.height
                    Rectangle { visible: !page.noColor; anchors.centerIn: parent; width: 12; height: 12; radius: 6; color: Theme.system(status.modelData[1]) }
                    SIcon { visible: page.noColor; anchors.centerIn: parent; name: status.modelData[2]; filled: true; size: 18; color: Theme.system(status.modelData[1]) }
                }
                SText { anchors.verticalCenter: parent.verticalCenter; text: page.noColor ? status.modelData[0] : "сервер" }
            }
        }
    }
    SExample {
        id: motion
        property bool there: false
        title: "accessibilityReduceMotion"
        note: "Та сама подія двома способами: рух пружиною і коротке згасання."
        SButton { text: "Показати"; icon: "play_arrow"; onTriggered: motion.there = !motion.there }
        SState {
            caption: "звичайний рух"
            Rectangle { width: 200; height: 60; radius: Theme.radius.control; color: Theme.fill2
                Rectangle { width: 44; height: 44; y: 8; radius: 10; color: Theme.accent; x: motion.there ? 148 : 8; Behavior on x { SSpring { response: 0.5; dampingFraction: 0.7 } } } }
        }
        SState {
            caption: "менше руху"
            Rectangle { width: 200; height: 60; radius: Theme.radius.control; color: Theme.fill2
                Repeater { model: [8, 148]
                    Rectangle { required property int modelData; required property int index; width: 44; height: 44; x: modelData; y: 8; radius: 10; color: Theme.accent; opacity: motion.there === (index === 1) ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 150 * Theme.slow } } } } }
        }
    }
    SExample {
        title: ".accessibilityAdjustableAction, .accessibilityValue"
        note: "Зірки намальовано власноруч, а для читача з екрана це повзунок. Стрілки, Home, End, цифри 0–5."
        result: `Читач скаже: «${rating.label}, повзунок, ${rating.value} з ${rating.maximumValue}»`
        SState { caption: "звичайна"; SAccessRating { id: rating; label: "Оцінка поїздки" } }
        SState { caption: ".disabled(true)"; SAccessRating { enabled: false; value: 4 } }
    }
    SExample {
        title: ".accessibilityElement(children: .combine), .accessibilityHidden, .accessibilityHeading"
        note: "Картка читається одним реченням, прикраса пропускається, назва позначена як заголовок."
        Rectangle {
            width: Math.min(parent.width, combined.implicitWidth + 32); height: combined.implicitHeight + 28
            radius: Theme.radius.control; color: Theme.fill2
            Accessible.role: Accessible.Grouping
            Accessible.name: "Погода, Київ, мінус 3 градуси, сніг"
            Row {
                id: combined
                x: 16; y: 14; spacing: 12
                SIcon { name: "weather_snowy"; size: 32; color: Theme.accent }
                Column {
                    SText { text: "Київ"; style: "headline"; Accessible.ignored: true }
                    SText { text: "−3°, сніг"; level: "secondary"; Accessible.ignored: true }
                }
            }
        }
        Column {
            spacing: 4
            SText { text: "Заголовок розділу"; style: "title3"; emphasized: true; Accessible.role: Accessible.Heading; Accessible.name: text }
            SText { text: "Accessible.role: Heading"; style: "callout"; level: "secondary" }
        }
    }
    SExample {
        title: "AccessibilityNotification.Announcement"
        note: "Озвучує Orca або інший читач з екрана. Рядок унизу показує той самий текст."
        result: page.said
        SButton { text: "Файл збережено"; onTriggered: page.say("Файл збережено", false) }
        SButton { text: "Немає зв'язку"; buttonRole: "destructive"; onTriggered: page.say("Немає зв'язку", true) }
    }
    SExample {
        title: ".environment(\\.layoutDirection, .rightToLeft)"
        note: "Дзеркалиться розкладка і стрілка «далі». Годинник і логотипи ні."
        SButton { text: "Справа наліво"; toggled: page.rtl; onTriggered: page.rtl = !page.rtl }
        Rectangle {
            id: mirror
            width: Math.min(parent.width, 360); height: rows.height + 16
            radius: Theme.radius.control; color: Theme.fill2
            LayoutMirroring.enabled: page.rtl
            LayoutMirroring.childrenInherit: true
            Column {
                id: rows
                y: 8; width: parent.width
                Repeater {
                    model: page.rtl ? [["الإشعارات", "notifications", true], ["لوحة المفاتيح", "keyboard", true], ["الوقت", "schedule", false]] : [["Сповіщення", "notifications", true], ["Клавіатура", "keyboard", true], ["Час", "schedule", false]]
                    Item {
                        id: line
                        required property var modelData
                        width: rows.width; height: lineText.implicitHeight + 18
                        SIcon { id: lead; anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter } name: line.modelData[1]; size: 18; color: Theme.accent }
                        SText { id: lineText; anchors { left: lead.right; leftMargin: 10; verticalCenter: parent.verticalCenter } text: line.modelData[0] }
                        SIcon { visible: line.modelData[2]; anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } name: page.rtl ? "chevron_left" : "chevron_right"; size: 18; color: Theme.label2 }
                        SText { visible: !line.modelData[2]; anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } text: "14:30"; level: "secondary" }
                    }
                }
            }
        }
    }
}
