import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.kit

ContentPage {
    id: page
    forceWidth: true

    readonly property var monitor: Config.options.notifications.monitor

    ContentSection {
        icon: "notifications"
        title: Translation.tr("Notifications")

        SettingsSlider {
            // search: тривалість час timeout duration скільки показувати show for
            icon: "av_timer"
            label: Translation.tr("Time on the screen")
            note: Translation.tr("If the app does not set a different time")
            from: 1
            to: 60
            format: v => Translation.tr("%1 s").arg(Math.round(v))
            value: Config.options.notifications.timeout / 1000
            onCommitted: newValue => Config.options.notifications.timeout = newValue * 1000
        }
        SettingsPicker {
            // search: монітор дисплей monitor screen
            title: Translation.tr("Show on")
            note: page.monitor.enable && !Quickshell.screens.some(s => s.name === page.monitor.name) ? Translation.tr("This display is not connected now") : ""
            currentValue: page.monitor.enable ? page.monitor.name : ""
            onSelected: newValue => {
                if (newValue) page.monitor.name = newValue;
                page.monitor.enable = newValue !== "";
            }
            options: {
                const names = Quickshell.screens.map(s => s.name);
                const list = [{ displayName: Translation.tr("The display in use"), value: "" }];
                for (const s of Quickshell.screens) list.push({ displayName: s.model ? `${s.model} (${s.name})` : s.name, value: s.name });
                if (page.monitor.enable && !names.includes(page.monitor.name)) list.push({ displayName: page.monitor.name || Translation.tr("Not specified"), value: page.monitor.name });
                return list;
            }
        }
        RowLayout {
            Layout.leftMargin: 8
            Layout.rightMargin: 8
            StyledText {
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                text: Translation.tr("See an example")
                color: Appearance.colors.colOnSecondaryContainer
            }
            SButton {
                // search: перевірити тест test
                text: Translation.tr("Show an example")
                onTriggered: Quickshell.execDetached(["notify-send", "-a", Translation.tr("Settings"), Translation.tr("Example notification"), Translation.tr("Notifications from apps look like this")])
            }
        }
    }

    ContentSection {
        icon: "voting_chip"
        title: Translation.tr("Volume and brightness indicator")

        SettingsChoice {
            // search: osd position place vertical left top вертикальний ліворуч вгорі посередині місце
            title: Translation.tr("Position")
            currentValue: Config.options.osd.position
            onSelected: newValue => Config.options.osd.position = newValue
            options: [
                { displayName: Translation.tr("Top center"), icon: "align_vertical_top", value: "top" },
                { displayName: Translation.tr("Top left, vertical"), icon: "align_horizontal_left", value: "left" }
            ]
        }
        SettingsSlider {
            // search: osd on-screen display timeout скільки показувати show for
            icon: "av_timer"
            label: Translation.tr("Time of the indicator on the screen")
            from: 0.1
            to: 3
            stepSize: 0.1
            format: v => Translation.tr("%1 s").arg(Number(v).toLocaleString(Translation.locale, "f", 1))
            value: Config.options.osd.timeout / 1000
            onCommitted: newValue => Config.options.osd.timeout = Math.round(newValue * 1000)
        }
    }
}
