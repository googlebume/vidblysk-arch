pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.common.widgets

// The shell applies changes by itself. This page only writes config, and only in response to the user.
ContentPage {
    id: page
    forceWidth: true

    readonly property var apple: Config.options.appearance.apple

    readonly property bool atLowestLoad: apple.glass === "solid" && apple.blur === "light" && !apple.specular && !apple.shadows
        && !apple.dockMagnification && !Config.options.sidebar.keepRightSidebarLoaded && Config.options.resources.updateInterval === 5000
    readonly property bool atDefaultLoad: apple.glass === "regular" && apple.blur === "balanced" && apple.specular && apple.shadows
        && apple.dockMagnification && Config.options.sidebar.keepRightSidebarLoaded && Config.options.resources.updateInterval === 3000

    function setLowestLoad(on: bool) {
        apple.glass = on ? "solid" : "regular";
        apple.blur = on ? "light" : "balanced";
        apple.specular = !on;
        apple.shadows = !on;
        apple.dockMagnification = !on;
        Config.options.sidebar.keepRightSidebarLoaded = !on;
        Config.options.resources.updateInterval = on ? 5000 : 3000;
    }

    component AccentSwatch: AbstractButton {
        id: swatch
        required property var modelData
        readonly property bool wallpaper: modelData.value === "wallpaper"
        readonly property bool selected: page.apple.accent === modelData.value
        readonly property color wallpaperColor: MaterialThemeLoader.lastContent ? (JSON.parse(MaterialThemeLoader.lastContent).primary ?? "#8e8e93") : "#8e8e93"
        readonly property color swatchColor: AppleDesign.accentColor(modelData.value, Appearance.m3colors.darkmode, page.apple.increaseContrast, wallpaperColor)
        implicitWidth: 36
        implicitHeight: 36
        opacity: enabled ? (down ? 0.7 : 1) : 0.4
        hoverEnabled: true
        checked: selected
        Accessible.role: Accessible.RadioButton
        Accessible.name: modelData.name
        Keys.onReturnPressed: click()
        onClicked: if (!selected) page.apple.accent = modelData.value

        Rectangle { // Selection
            anchors.centerIn: parent
            width: 28
            height: 28
            radius: 14
            visible: swatch.selected
            color: "transparent"
            border.width: 2
            border.color: swatch.swatchColor
        }
        Item {
            anchors.centerIn: parent
            width: 28
            height: 28
            FocusRing {
                shown: swatch.visualFocus
                radius: 14
            }
        }
        Rectangle {
            anchors.centerIn: parent
            width: 20
            height: 20
            radius: 10
            color: swatch.swatchColor
            MaterialSymbol {
                anchors.centerIn: parent
                visible: swatch.selected || swatch.wallpaper
                text: swatch.selected ? "check" : "wallpaper"
                iconSize: swatch.selected ? 16 : 13
                color: AppleDesign.onAccent(swatch.swatchColor, page.apple.increaseContrast)
            }
        }
        PointingHandInteraction {}
        StyledToolTip {
            text: swatch.modelData.name
        }
    }

    component ActionButton: RippleButtonWithIcon {
        colBackground: Appearance.apple ? Appearance.colors.colFill : Appearance.colors.colSecondaryContainer
        colBackgroundHover: Appearance.apple ? Appearance.colors.colFillHover : Appearance.colors.colSecondaryContainerHover
        colRipple: Appearance.apple ? Appearance.colors.colFillActive : Appearance.colors.colSecondaryContainerActive
    }

    ContentSection {
        icon: "palette"
        title: "Вигляд"

        SettingsChoice {
            title: "Тема"
            currentValue: Appearance.m3colors.darkmode
            onSelected: newValue => Quickshell.execDetached(["bash", "-c", `${Directories.wallpaperSwitchScriptPath} --mode ${newValue ? "dark" : "light"} --noswitch`])
            options: [
                { displayName: "Світла", icon: "light_mode", value: false },
                { displayName: "Темна", icon: "dark_mode", value: true }
            ]
        }
        ContentSubsection {
            title: "Акцентний колір"
            Flow {
                Layout.fillWidth: true
                Layout.leftMargin: 4
                Repeater {
                    model: [
                        { value: "wallpaper", name: "Зі шпалер" },
                        { value: "blue", name: "Синій" },
                        { value: "purple", name: "Фіолетовий" },
                        { value: "pink", name: "Рожевий" },
                        { value: "red", name: "Червоний" },
                        { value: "orange", name: "Помаранчевий" },
                        { value: "yellow", name: "Жовтий" },
                        { value: "green", name: "Зелений" },
                        { value: "graphite", name: "Графітовий" }
                    ]
                    AccentSwatch {}
                }
            }
        }
        ContentSubsection {
            title: "Шрифт"
            note: fontInput.notFound ? "Такого шрифту немає в системі. Перевірте назву або встановіть його." : "Натисніть Enter, щоб застосувати"
            noteColor: fontInput.notFound ? Appearance.colors.colError : Appearance.colors.colSubtext
            MaterialTextArea {
                id: fontInput
                property bool notFound: false
                Layout.fillWidth: true
                Layout.leftMargin: 8
                Layout.rightMargin: 8
                opacity: enabled ? 1 : 0.4
                wrapMode: TextEdit.NoWrap
                color: Appearance.m3colors.m3onSurface
                placeholderText: Appearance.apple ? "" : "Назва встановленого шрифту"
                Accessible.name: "Назва встановленого шрифту"
                text: page.apple.font

                function commit() {
                    const wanted = text.trim();
                    const family = Qt.fontFamilies().find(name => name.toLowerCase() === wanted.toLowerCase());
                    notFound = family === undefined && wanted !== page.apple.font;
                    if (family !== undefined && family !== page.apple.font) page.apple.font = family;
                }
                onActiveFocusChanged: if (!activeFocus) commit()
                Keys.onReturnPressed: commit()
                Keys.onEnterPressed: commit()
                Keys.onTabPressed: nextItemInFocusChain(true).forceActiveFocus(Qt.TabFocusReason)
            }
        }
        SettingsChoice {
            title: "Заокруглені кути екрана"
            currentValue: Config.options.appearance.fakeScreenRounding
            onSelected: newValue => Config.options.appearance.fakeScreenRounding = newValue
            options: [
                { displayName: "Ні", value: 0 },
                { displayName: "Так", value: 1 },
                { displayName: "Крім повноекранних вікон", value: 2 }
            ]
        }
    }

    ContentSection {
        icon: "blur_on"
        title: "Скло"

        SettingsChoice {
            title: "Прозорість"
            note: "Тло смуги меню вибирається на сторінці «Смуга меню»"
            currentValue: page.apple.glass
            onSelected: newValue => page.apple.glass = newValue
            options: [
                { displayName: "Прозоре", value: "clear" },
                { displayName: "Звичайне", value: "regular" },
                { displayName: "Без прозорості", value: "solid" }
            ]
        }
        SettingsChoice {
            enabled: page.apple.glass !== "solid"
            title: "Якість розмиття"
            note: !enabled ? "Без прозорості розмиття вимкнене" : "Що нижча якість, то менше навантаження на відеокарту"
            currentValue: page.apple.blur
            onSelected: newValue => page.apple.blur = newValue
            options: [
                { displayName: "Економне", value: "light" },
                { displayName: "Збалансоване", value: "balanced" },
                { displayName: "Насичене", value: "rich" }
            ]
        }
        SettingsOption {
            icon: "flare"
            label: "Блік по краю"
            value: page.apple.specular
            onEdited: newValue => page.apple.specular = newValue
        }
        SettingsOption {
            icon: "ev_shadow"
            label: "Тіні"
            value: page.apple.shadows
            onEdited: newValue => page.apple.shadows = newValue
        }
    }

    ContentSection {
        id: terminalSection
        icon: "terminal"
        title: "Термінал"

        readonly property var terminal: Config.options.appearance.terminal
        readonly property bool themed: Config.options.appearance.wallpaperTheming.enableTerminal

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 8
                Layout.rightMargin: 8
                spacing: 10
                enabled: terminalSection.themed
                opacity: enabled ? 1 : 0.4

                OptionalMaterialSymbol {
                    icon: "opacity"
                }
                StyledText {
                    Layout.fillWidth: true
                    text: "Непрозорість"
                    color: Appearance.colors.colOnSecondaryContainer
                }
                StyledSlider {
                    Layout.fillWidth: false
                    Layout.preferredWidth: 220
                    configuration: StyledSlider.Configuration.XS
                    stopIndicatorValues: []
                    from: 40
                    to: 100
                    stepSize: 5
                    snapMode: Slider.SnapAlways
                    tooltipContent: `${Math.round(value)}%`
                    value: terminalSection.terminal.opacity
                    Accessible.name: "Непрозорість термінала"
                    onMoved: { // Only the user causes this, unlike valueChanged
                        const percent = Math.round(value / 5) * 5;
                        if (percent !== terminalSection.terminal.opacity) terminalSection.terminal.opacity = percent;
                    }
                }
                StyledText {
                    Layout.preferredWidth: 44
                    horizontalAlignment: Text.AlignRight
                    text: `${terminalSection.terminal.opacity}%`
                    color: Appearance.colors.colSubtext
                }
            }
            SettingsNote {
                Layout.leftMargin: 36
                text: terminalSection.themed ? "" : `Спершу увімкніть «${Translation.tr("Terminal")}» на сторінці «${Translation.tr("Advanced")}», у розділі «${Translation.tr("Color generation")}»`
            }
        }
        SettingsOption {
            readonly property bool opaque: terminalSection.terminal.opacity >= 100
            readonly property bool solidGlass: page.apple.glass === "solid"
            enabled: !opaque && !solidGlass
            icon: "blur_on"
            label: "Розмивати тло"
            note: opaque ? "Діє, коли термінал напівпрозорий" : solidGlass ? "Без прозорості розмиття вимкнене" : ""
            value: terminalSection.terminal.blur
            onEdited: newValue => terminalSection.terminal.blur = newValue
        }
    }

    ContentSection {
        icon: "accessibility_new"
        title: "Доступність"

        SettingsOption {
            icon: "contrast"
            label: "Підвищити контраст"
            value: page.apple.increaseContrast
            onEdited: newValue => page.apple.increaseContrast = newValue
        }
        SettingsOption {
            icon: "animation"
            label: "Зменшити рух"
            value: page.apple.reduceMotion
            onEdited: newValue => page.apple.reduceMotion = newValue
        }
    }

    ContentSection {
        icon: "memory"
        title: "Ресурси"

        SettingsOption {
            icon: "side_navigation"
            label: "Тримати праву панель у пам'яті"
            note: "Вимкніть, щоб зекономити пам'ять. Панель відкриватиметься трохи повільніше."
            value: Config.options.sidebar.keepRightSidebarLoaded
            onEdited: newValue => Config.options.sidebar.keepRightSidebarLoaded = newValue
        }
        SettingsChoice {
            title: "Оновлення показників системи"
            note: "Що рідше, то менше навантаження на процесор"
            currentValue: Config.options.resources.updateInterval
            onSelected: newValue => Config.options.resources.updateInterval = newValue
            options: {
                const current = Config.options.resources.updateInterval;
                const steps = [1000, 3000, 5000, 10000];
                if (!steps.includes(current)) steps.push(current); // Set elsewhere, keep it visible
                return steps.sort((a, b) => a - b).map(ms => ({ displayName: `${ms / 1000} с`, value: ms }));
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 8
            SettingsNote {
                text: "«Найменше навантаження» вимикає прозорість, блік, тіні та збільшення піктограм Dock, ставить економне розмиття, не тримає праву панель у пам'яті й оновлює показники раз на 5 секунд. «Повернути типові» відновлює початкові значення цих параметрів."
            }
            Flow {
                Layout.fillWidth: true
                Layout.leftMargin: 8
                Layout.rightMargin: 8
                spacing: 8
                ActionButton {
                    enabled: !page.atLowestLoad
                    materialIcon: page.atLowestLoad ? "check" : "energy_savings_leaf"
                    mainText: "Найменше навантаження"
                    onClicked: page.setLowestLoad(true)
                }
                ActionButton {
                    enabled: !page.atDefaultLoad
                    materialIcon: "restart_alt"
                    mainText: "Повернути типові"
                    onClicked: page.setLowestLoad(false)
                }
            }
        }
    }
}
