import QtQuick
import "../kit"

SPage {
    id: page
    title: "Button"
    lead: "Натисни, перетягни вказівник за край і назад, пройди клавішею Tab, натисни Пробіл."
    property int count: 0

    Repeater {
        model: [["automatic / bordered", "bordered"], ["borderedProminent", "borderedProminent"], ["borderless", "borderless"], ["plain", "plain"], ["link", "link"], ["accessoryBar", "accessoryBar"]]
        SExample {
            id: example
            required property var modelData
            title: `.buttonStyle(.${modelData[0]})`
            SState { caption: "звичайна"; SButton { text: "Зберегти"; buttonStyle: example.modelData[1]; onTriggered: page.count++ } }
            SState { caption: "з іконкою"; SButton { text: "Додати"; icon: "add"; buttonStyle: example.modelData[1]; onTriggered: page.count++ } }
            SState { caption: "лише іконка"; SButton { icon: "ios_share"; label: "Поділитися"; buttonStyle: example.modelData[1]; onTriggered: page.count++ } }
            SState { caption: "role: .destructive"; SButton { text: "Видалити"; buttonRole: "destructive"; buttonStyle: example.modelData[1]; onTriggered: page.count++ } }
            SState { caption: "виконується"; SButton { text: "Надіслати"; working: true; buttonStyle: example.modelData[1] } }
            SState { caption: ".disabled(true)"; SButton { text: "Недоступна"; enabled: false; buttonStyle: example.modelData[1] } }
        }
    }
    SExample {
        title: ".buttonStyle(.glass), .glassProminent"
        note: "Скло показує й заломлює те, що під ним."
        padding2: 0
        Item {
            width: parent.width; height: 150
            Rectangle {
                id: scene
                anchors.fill: parent
                radius: Theme.radius.card
                gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: Theme.indigo } GradientStop { position: 0.5; color: Theme.pink } GradientStop { position: 1; color: Theme.orange } }
                Row { anchors.centerIn: parent; spacing: 18; Repeater { model: 22; Rectangle { width: 8; height: 130; rotation: 20; color: "#ffffff"; opacity: 0.35 } } }
            }
            Row {
                anchors.centerIn: parent
                spacing: 16
                SButton { text: "Скло"; buttonStyle: "glass"; controlSize: "large"; backdrop: scene; onTriggered: page.count++ }
                SButton { text: "Головна"; buttonStyle: "glassProminent"; controlSize: "large"; backdrop: scene; onTriggered: page.count++ }
                SButton { icon: "favorite"; label: "Уподобати"; buttonStyle: "glass"; controlSize: "extraLarge"; borderShape: "circle"; backdrop: scene; toggled: false }
                SButton { text: "Недоступна"; buttonStyle: "glass"; controlSize: "large"; backdrop: scene; enabled: false }
            }
        }
    }
    SExample {
        title: "intent: колір дії під натиском"
        note: "Натисни й тримай. Червоне видаляє, жовте змінює, зелене додає або зберігає, синє надсилає чи відкриває. У звичайних дій кольору немає. Кнопка впізнає дію за значком, тож intent потрібен лише там, де значка мало. Перемикач вимикає ці кольори всюди."
        SToggle { text: "Кольори дій"; toggleStyle: "switch"; isOn: Theme.actionColors; onToggled: value => { Theme.actionColors = value; isOn = Qt.binding(() => Theme.actionColors); } }
        SButton { text: "Видалити"; icon: "delete"; buttonRole: "destructive"; controlSize: "large" }
        SButton { text: "Змінити"; icon: "edit"; intent: "change"; controlSize: "large" }
        SButton { text: "Додати"; icon: "add"; intent: "create"; controlSize: "large" }
        SButton { text: "Надіслати"; icon: "send"; intent: "info"; controlSize: "large" }
        SButton { text: "Звичайна"; controlSize: "large" }
        SControlGroup { controlSize: "large"; controlGroupStyle: "navigation"; items: [{ icon: "archive", text: "Архівувати", intent: "change" }, { icon: "ios_share", text: "Поділитися", intent: "info" }, { icon: "delete", text: "Видалити", intent: "destructive" }] }
    }
    SExample {
        title: ".controlSize(…)"
        Repeater { model: ["mini", "small", "regular", "large", "extraLarge"]; SState { id: st; required property string modelData; caption: "." + modelData; SButton { text: "Кнопка"; controlSize: st.modelData; buttonStyle: "borderedProminent" } } }
    }
    SExample {
        title: ".buttonBorderShape(…), .buttonRepeatBehavior(.enabled)"
        note: "Останню можна тримати."
        SButton { text: "roundedRectangle"; borderShape: "roundedRectangle" }
        SButton { text: "capsule"; borderShape: "capsule" }
        SButton { icon: "close"; label: "Закрити"; borderShape: "circle" }
        SButton { text: "Тримай мене"; icon: "add"; repeats: true; onTriggered: page.count++ }
        result: `Натискань: ${page.count}`
    }
}
