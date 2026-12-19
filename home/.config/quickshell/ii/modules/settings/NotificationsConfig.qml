import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.common.widgets

ContentPage {
    id: page
    forceWidth: true

    readonly property var monitor: Config.options.notifications.monitor

    ContentSection {
        icon: "notifications"
        title: Translation.tr("Notifications")

        SettingsSlider {
            // search: тривалість час timeout duration
            icon: "av_timer"
            label: Translation.tr("Show for")
            note: Translation.tr("Unless the app itself says otherwise")
            from: 1
            to: 60
            format: v => Translation.tr("%1 s").arg(Math.round(v))
            value: Config.options.notifications.timeout / 1000
            onCommitted: newValue => Config.options.notifications.timeout = newValue * 1000
        }
        SettingsPicker {
            // search: монітор дисплей monitor screen
            title: Translation.tr("Show on")
            note: page.monitor.enable && !Quickshell.screens.some(s => s.name === page.monitor.name) ? Translation.tr("This display isn't connected right now") : ""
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
                text: Translation.tr("See how it looks")
                color: Appearance.colors.colOnSecondaryContainer
            }
            DialogButton {
                // search: перевірити тест test
                buttonText: Translation.tr("Show an example")
                onClicked: Quickshell.execDetached(["notify-send", "-a", Translation.tr("Settings"), Translation.tr("Example notification"), Translation.tr("This is how notifications from apps will look")])
            }
        }
    }

    ContentSection {
        icon: "voting_chip"
        title: Translation.tr("Volume and brightness indicator")

        SettingsSlider {
            // search: osd on-screen display timeout
            icon: "av_timer"
            label: Translation.tr("Show the indicator for")
            from: 0.1
            to: 3
            stepSize: 0.1
            format: v => Translation.tr("%1 s").arg(Number(v).toLocaleString(Qt.locale(), "f", 1))
            value: Config.options.osd.timeout / 1000
            onCommitted: newValue => Config.options.osd.timeout = Math.round(newValue * 1000)
        }
    }
}
