import QtQuick
import QtQuick.Window
import "kit"

/** Gallery. Arguments: --page Name --dark|--light --contrast --reduce-motion --scale 1.3 --scroll 400 --size 1280x860 --shot out.png --delay 600 */
Window {
    id: window
    readonly property var args: Qt.application.arguments
    function arg(name: string, fallback: var): var { const i = args.indexOf("--" + name); return i < 0 ? fallback : args[i + 1]; }
    function flag(name: string): bool { return args.indexOf("--" + name) >= 0; }
    readonly property var pages: [
        { name: "Buttons", title: "Button", icon: "smart_button", group: "Керування" },
        { name: "Menus", title: "Menu і команди", icon: "menu_open", group: "Керування" },
        { name: "Quick", title: "Швидкі дії, Dock", icon: "bolt", group: "Керування" },
        { name: "Selection", title: "Toggle, Picker, Slider", icon: "toggle_on", group: "Керування" },
        { name: "Indicators", title: "Progress, Gauge", icon: "speed", group: "Керування" },
        { name: "DateColor", title: "Дата і колір", icon: "calendar_month", group: "Керування" },
        { name: "TextInput", title: "Текст і поля", icon: "text_fields", group: "Керування" },
        { name: "Forms", title: "Form і пошук", icon: "list_alt", group: "Керування" },
        { name: "Lists", title: "List", icon: "lists", group: "Дані" },
        { name: "Tables", title: "Table, Outline", icon: "table", group: "Дані" },
        { name: "Charts", title: "Charts", icon: "bar_chart", group: "Дані" },
        { name: "Navigation", title: "Навігація", icon: "side_navigation", group: "Структура" },
        { name: "Containers", title: "Контейнери й layout", icon: "dashboard", group: "Структура" },
        { name: "Scrolling", title: "ScrollView", icon: "swipe_vertical", group: "Структура" },
        { name: "Presentation", title: "Sheet, Alert, Popover", icon: "layers", group: "Структура" },
        { name: "Glass", title: "Скло й матеріали", icon: "blur_on", group: "Графіка й рух" },
        { name: "Shapes", title: "Фігури й малювання", icon: "category", group: "Графіка й рух" },
        { name: "Animation", title: "Анімації", icon: "animation", group: "Графіка й рух" },
        { name: "Gestures", title: "Жести, drag and drop", icon: "touch_app", group: "Графіка й рух" },
        { name: "Access", title: "Фокус і доступність", icon: "accessibility_new", group: "Графіка й рух" }
    ]
    property string current: arg("page", "Buttons")
    readonly property string shot: arg("shot", "")
    readonly property var wanted: String(arg("size", "1280x860")).split("x")
    width: Number(wanted[0]); height: Number(wanted[1])
    minimumWidth: 720; minimumHeight: 480
    visible: true
    title: "SwiftUI для Linux: превью"
    color: Theme.windowBg
    onActiveChanged: Theme.windowActive = active || shot !== ""
    Component.onCompleted: {
        Theme.dark = !flag("light");
        Theme.increaseContrast = flag("contrast");
        Theme.reduceMotion = flag("reduce-motion");
        Theme.textScale = Number(arg("scale", 1));
        Theme.accentName = arg("accent", "blue");
        Theme.backdrop = everything;
    }
    Timer { // The page is as long as it will be only after its first layout
        interval: 250; running: window.arg("scroll", "") !== ""
        onTriggered: if (loader.item && "contentY" in loader.item) loader.item.contentY = Math.min(Number(window.arg("scroll", 0)), Math.max(0, loader.item.contentHeight - loader.item.height))
    }
    Timer {
        interval: Number(window.arg("delay", 700)); running: window.shot !== ""
        onTriggered: window.contentItem.grabToImage(r => { r.saveToFile(window.shot); Qt.quit(); })
    }

    // --idle: how many frames the page draws while nothing happens. Should be 0 where no clock or spinner is visible
    Timer {
        property int frames: 0
        property bool counting: false
        interval: counting ? 2000 : 2500; running: window.flag("idle"); repeat: true
        onTriggered: { if (counting) { console.log("idle", window.current, frames); Qt.quit(); } frames = 0; counting = true; }
        readonly property Connections c: Connections { target: window; function onFrameSwapped(): void { idle.frames++; } }
        id: idle
    }

    Item {
        id: everything
        anchors.fill: parent
        Rectangle { anchors.fill: parent; color: Theme.windowBg }
        Rectangle { // Sidebar
            id: side
            x: 8; y: 8; width: 218; height: parent.height - 16
            radius: Theme.concentric(Theme.radius.window + 6, 8)
            color: Theme.groupedBg
            border.width: 1; border.color: Theme.separator
            ListView {
                id: list
                anchors.fill: parent; anchors.margins: 10
                clip: true
                model: window.pages
                activeFocusOnTab: true
                currentIndex: window.pages.findIndex(p => p.name === window.current)
                Keys.onUpPressed: window.current = window.pages[Math.max(0, currentIndex - 1)].name
                Keys.onDownPressed: window.current = window.pages[Math.min(count - 1, currentIndex + 1)].name
                delegate: Column {
                    id: row
                    required property var modelData
                    required property int index
                    readonly property bool first: index === 0 || window.pages[index - 1].group !== modelData.group
                    readonly property bool on: window.current === modelData.name
                    width: list.width
                    SText { visible: row.first; text: row.modelData.group; style: "subheadline"; emphasized: true; level: "secondary"; leftPadding: 8; topPadding: row.index ? 14 : 4; bottomPadding: 4 }
                    SControl {
                        width: parent.width; height: 30; focusable: false
                        label: row.modelData.title; role: Accessible.ListItem
                        onClicked: { window.current = row.modelData.name; list.forceActiveFocus(); }
                        Rectangle { anchors.fill: parent; radius: 8; color: row.on ? Theme.selection : parent.down ? Theme.fillPressed : parent.hovered ? Theme.fill2 : "transparent" }
                        SIcon { x: 8; anchors.verticalCenter: parent.verticalCenter; name: row.modelData.icon; size: 17; filled: row.on; color: row.on ? Theme.selectionInk : Theme.accent }
                        SText { x: 33; width: parent.width - 38; anchors.verticalCenter: parent.verticalCenter; text: row.modelData.title; elide: Text.ElideRight; color: row.on ? Theme.selectionInk : Theme.label }
                    }
                }
            }
        }
        Item { // Toolbar: the environment
            id: bar
            x: side.x + side.width + 8; width: parent.width - x - 12; height: 50
            Row {
                id: tools
                readonly property bool tight: bar.width < 640 * Math.max(1, Theme.textScale)
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                spacing: 6
                Repeater {
                    model: ["blue", "purple", "pink", "orange", "green", "gray"]
                    SControl {
                        id: dot
                        required property string modelData
                        width: 20; height: 28; label: "Акцент: " + modelData; role: Accessible.RadioButton
                        onClicked: Theme.accentName = modelData
                        Rectangle { anchors.centerIn: parent; width: 14; height: 14; radius: 7; color: Theme.system(dot.modelData)
                            Rectangle { anchors.centerIn: parent; width: 5; height: 5; radius: 3; color: "white"; visible: Theme.accentName === dot.modelData }
                            SFocusRing { shown: dot.focusVisible } }
                    }
                }
                Item { width: 6; height: 1 }
                SButton { icon: "text_decrease"; label: "Менший текст"; onTriggered: Theme.textScale = Math.max(0.85, Theme.textScale - 0.15) }
                SButton { icon: "text_increase"; label: "Більший текст"; onTriggered: Theme.textScale = Math.min(1.9, Theme.textScale + 0.15) }
                SButton { text: tools.tight ? "" : "Повільно"; label: "Повільно"; icon: "slow_motion_video"; toggled: Theme.slow > 1; onTriggered: Theme.slow = Theme.slow > 1 ? 1 : 5 }
                SButton { text: tools.tight ? "" : "Менше руху"; label: "Менше руху"; icon: "motion_photos_off"; toggled: Theme.reduceMotion; onTriggered: Theme.reduceMotion = !Theme.reduceMotion }
                SButton { text: tools.tight ? "" : "Контраст"; label: "Контраст"; icon: "contrast"; toggled: Theme.increaseContrast; onTriggered: Theme.increaseContrast = !Theme.increaseContrast }
                SButton { icon: "opacity"; label: "Менше прозорості"; toggled: Theme.reduceTransparency; onTriggered: Theme.reduceTransparency = !Theme.reduceTransparency }
                SButton { icon: "palette"; label: "Кольори дій під натиском"; toggled: Theme.actionColors; onTriggered: Theme.actionColors = !Theme.actionColors }
                SButton { icon: Theme.dark ? "light_mode" : "dark_mode"; label: "Світла або темна тема"; onTriggered: Theme.dark = !Theme.dark }
            }
        }
        Loader {
            id: loader
            anchors { left: side.right; right: parent.right; top: bar.bottom; bottom: parent.bottom }
            source: `pages/${window.current}Page.qml`
            onLoaded: if ("contentY" in item) item.contentY = Number(window.arg("scroll", 0))
            Column {
                anchors.centerIn: parent
                visible: loader.status === Loader.Error
                spacing: 8
                SIcon { name: "construction"; size: 40; color: Theme.label3; anchors.horizontalCenter: parent.horizontalCenter }
                SText { text: "Ця сторінка ще не готова"; level: "secondary" }
            }
        }
    }
}
