pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.kit

ContentPage {
    id: page
    forceWidth: true
    readonly property var time: Config.options.time

    // System clock

    property var clock: null // See scripts/time_zones.py
    property string clockError: ""
    readonly property bool changingClock: timedatectl.running || clockReader.running
    Process {
        id: clockReader
        running: true
        command: [Quickshell.shellPath("scripts/time_zones.py"), Translation.languageCode]
        onCommandChanged: running = true // Names of the cities in the new language
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    page.clock = JSON.parse(text);
                } catch (e) {
                    page.clockError = Translation.tr("Cannot read the clock settings");
                }
            }
        }
    }
    Process { // The shell shows the password prompt
        id: timedatectl
        environment: ({ LC_ALL: "C" })
        stderr: StdioCollector {
            id: timedatectlError
        }
        onExited: code => {
            const reason = timedatectlError.text.trim();
            page.clockError = code === 0 ? "" : /denied|authenti|authoriz|dismissed/i.test(reason)
                ? Translation.tr("Not changed. An administrator password is necessary.") : Translation.tr("Cannot change: %1").arg(reason || code);
            clockReader.running = true;
        }
    }
    function changeClock(args: list<string>): void {
        if (page.changingClock) return;
        page.clockError = "";
        timedatectl.command = ["timedatectl", ...args];
        timedatectl.running = true;
    }

    ContentSection {
        icon: "schedule"
        title: Translation.tr("Time")

        SettingsOption {
            // search: синхронізація інтернет годинник ntp automatic time sync clock встановлювати
            icon: "cloud_sync"
            service: true
            label: Translation.tr("Set the time automatically")
            enabled: (page.clock?.canNtp ?? false) && !page.changingClock
            note: !page.clock ? "" : !page.clock.canNtp ? Translation.tr("The system does not have a time synchronization service")
                : !page.clock.ntp ? Translation.tr("The clock can slowly become incorrect")
                : page.clock.synchronized ? Translation.tr("The clock agrees with the internet time") : Translation.tr("The clock does not agree with the internet time yet")
            value: page.clock?.ntp ?? false
            onEdited: newValue => page.changeClock(["set-ntp", newValue ? "true" : "false"])
        }
        SettingsLink {
            // search: таймзона місто країна київ utc gmt timezone time zone city
            id: zoneRow
            property bool open: false
            readonly property var current: page.clock?.zones.find(zone => zone.id === page.clock.zone)
            icon: "public"
            label: Translation.tr("Time zone")
            note: current ? page.zoneName(current) : ""
            symbol: open ? "expand_less" : "expand_more"
            enabled: page.clock !== null && !page.changingClock
            onClicked: {
                open = !open;
                zoneSearch.text = "";
                if (open) zoneSearch.present();
            }
        }
        ColumnLayout {
            id: zonePicker
            visible: zoneRow.open
            Layout.fillWidth: true
            spacing: 4
            readonly property var found: {
                if (!zoneRow.open) return [];
                const plain = text => text.toLowerCase().replace(/[_\/'’]/g, " ");
                const words = plain(zoneSearch.text).split(/\s+/).filter(word => word);
                const textOf = zone => plain(` ${zone.city} ${zone.country} ${zone.id} ${zone.offset} ${zone.search}`);
                const zones = page.clock.zones.filter(zone => {
                    const text = textOf(zone);
                    return words.every(word => text.includes(" " + word));
                });
                return zones.length === 0 && Config.options.search.sloppy ? Levendist.search(page.clock.zones, zoneSearch.text, textOf) : zones;
            }
            function choose(zone: var): void {
                zoneRow.open = false;
                if (zone.id !== page.clock.zone) page.changeClock(["set-timezone", zone.id]);
            }
            SSearchField {
                id: zoneSearch
                Layout.fillWidth: true
                Layout.leftMargin: 8
                Layout.rightMargin: 8
                prompt: Translation.tr("City or country")
                onSubmitted: if (text.trim() && zonePicker.found.length > 0) zonePicker.choose(zonePicker.found[0])
                onDismissed: zoneRow.open = false
            }
            Repeater {
                model: zonePicker.found.slice(0, 7)
                SControl {
                    id: zoneButton
                    required property var modelData
                    Layout.fillWidth: true
                    liquid: false
                    implicitHeight: Appearance.sizes.controlHeight
                    label: page.zoneName(modelData)
                    onClicked: zonePicker.choose(modelData)
                    SettingsRowPlate {
                        owner: zoneButton
                        gap: zonePicker.spacing
                    }
                    SFocusRing { shown: zoneButton.focusVisible; targetRadius: Theme.radius.small }
                    StyledText {
                        anchors.fill: parent
                        leftPadding: 8
                        rightPadding: 8
                        verticalAlignment: Text.AlignVCenter
                        elide: Text.ElideRight
                        text: zoneButton.label
                        color: Appearance.colors.colOnSecondaryContainer
                    }
                }
            }
            SettingsNote {
                text: zonePicker.found.length === 0 ? Translation.tr("Nothing found. Enter the country or the largest city near you.")
                    : zonePicker.found.length > 7 ? Translation.tr("More results: %1. Enter more letters.").arg(zonePicker.found.length - 7) : ""
            }
        }
        SettingsNote {
            text: page.clockError
            color: Appearance.colors.colError
        }
        SettingsChoice {
            // search: 24 години 12 годин am pm time format
            title: Translation.tr("Time format")
            currentValue: page.time.format
            onSelected: newValue => page.time.format = newValue
            options: [
                { displayName: "18:30", value: "hh:mm" },
                { displayName: "6:30 pm", value: "h:mm ap" },
                { displayName: "6:30 PM", value: "h:mm AP" }
            ]
        }
        SettingsOption {
            // search: секунди секундна стрілка seconds second hand
            icon: "pace"
            label: Translation.tr("Show seconds")
            note: Translation.tr("Adds a second hand to the round desktop clock. Uses a little more power.")
            value: page.time.secondPrecision
            onEdited: newValue => page.time.secondPrecision = newValue
        }
    }
    function zoneName(zone: var): string {
        return `${zone.city}${zone.country ? `, ${zone.country}` : ""} (${zone.offset})`;
    }

    ContentSection {
        icon: "calendar_today"
        title: Translation.tr("Date")

        SettingsPicker {
            // search: формат дати день тижня місяць календар date format weekday
            title: Translation.tr("Date next to the clock")
            options: page.dateOptions(["ddd, dd/MM", "ddd, dd.MM", "ddd, MM/dd", "ddd, d MMM", "dddd, d MMMM", "yyyy-MM-dd"], currentValue)
            currentValue: page.time.dateFormat
            onSelected: newValue => page.time.dateFormat = newValue
        }
        SettingsPicker {
            // search: формат дати рік date format year
            title: Translation.tr("Short date")
            note: Translation.tr("In the vertical menu bar and in the weather details")
            options: page.dateOptions(["dd/MM/yyyy", "dd.MM.yyyy", "MM/dd/yyyy", "yyyy-MM-dd"], currentValue)
            currentValue: page.time.dateWithYearFormat
            onSelected: newValue => {
                page.time.dateWithYearFormat = newValue;
                page.time.shortDateFormat = newValue.replace(/^yyyy\W|\Wyyyy$/, "");
            }
        }
    }
    function dateOptions(formats: list<string>, current: string): list<var> {
        const today = DateTime.clock.date;
        const all = formats.includes(current) ? formats : [current, ...formats];
        return all.map(format => ({ displayName: Translation.locale.toString(today, format), value: format }));
    }

    ContentSection {
        icon: "language"
        title: Translation.tr("Language")

        SettingsPicker {
            // search: переклад інтерфейсу українська англійська interface language translation
            title: Translation.tr("Shell language")
            note: Translation.tr("Language of the menu bar, sidebars, notifications and this window")
            options: [{ displayName: Translation.tr("Same as the system"), value: "auto" }, ...Translation.allAvailableLanguages.map(code => ({ displayName: page.languageName(code), value: code }))]
            currentValue: Config.options.language.ui
            onSelected: newValue => Config.options.language.ui = newValue
        }
        ContentSubsection {
            // search: перекласти gemini ai translate generate locale
            title: Translation.tr("Translate into a different language")
            note: translator.error || (translator.running ? Translation.tr("Translating. This takes approximately 2 minutes. Do not close the window.")
                : Translation.tr("Gemini translates the shell into a language that is not in the list. A Gemini key is necessary. Add it with the /key command in the left sidebar."))
            noteColor: translator.error ? Appearance.colors.colError : Appearance.colors.colSubtext
            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 8
                Layout.rightMargin: 8
                spacing: 8
                STextField {
                    id: locale
                    Layout.fillWidth: true
                    enabled: !translator.running
                    title: Translation.tr("Language code")
                    prompt: Translation.tr("Language code, for example pl_PL")
                    readonly property bool wellFormed: /^[a-z]{2,3}_[A-Z]{2}$/.test(text.trim())
                    onSubmitted: if (wellFormed) translator.start()
                }
                SButton {
                    enabled: locale.wellFormed
                    working: translator.running
                    text: Translation.tr("Translate")
                    onTriggered: translator.start()
                }
            }
        }
    }
    Process {
        id: translator
        property string error: ""
        function start(): void {
            error = "";
            // Without a key the script would save an empty translation
            command = ["bash", "-c", "timeout 60 secret-tool lookup application illogical-impulse | jq -e '.apiKeys.gemini | strings | length > 0' >/dev/null || exit 3; exec \"$0\" \"$1\"",
                Directories.aiTranslationScriptPath, locale.text.trim()];
            running = true;
        }
        onExited: code => error = code === 0 ? "" : code === 3 ? Translation.tr("There is no Gemini key. Add it with the /key command in the left sidebar.") : Translation.tr("Cannot translate")
    }
    function languageName(code: string): string {
        const name = Qt.locale(code).nativeLanguageName;
        return name ? `${name[0].toUpperCase()}${name.slice(1)} (${code})` : code;
    }

    ContentSection {
        icon: "av_timer"
        title: Translation.tr("Pomodoro timer")

        SettingsNumber {
            // search: помодоро фокус робота focus work minutes
            icon: "target"
            label: Translation.tr("Focus, min")
            from: 1
            to: 180
            stepSize: 5
            value: Math.round(page.time.pomodoro.focus / 60)
            onEdited: newValue => page.time.pomodoro.focus = newValue * 60
        }
        SettingsNumber {
            // search: помодоро відпочинок пауза break minutes
            icon: "coffee"
            label: Translation.tr("Break, min")
            from: 1
            to: 60
            value: Math.round(page.time.pomodoro.breakTime / 60)
            onEdited: newValue => page.time.pomodoro.breakTime = newValue * 60
        }
        SettingsNumber {
            // search: помодоро відпочинок пауза long break minutes
            icon: "weekend"
            label: Translation.tr("Long break, min")
            from: 1
            to: 120
            stepSize: 5
            value: Math.round(page.time.pomodoro.longBreak / 60)
            onEdited: newValue => page.time.pomodoro.longBreak = newValue * 60
        }
        SettingsNumber {
            // search: помодоро цикли cycles підходи rounds
            icon: "repeat"
            label: Translation.tr("Work periods before a long break")
            from: 1
            to: 12
            value: page.time.pomodoro.cyclesBeforeLongBreak
            onEdited: newValue => page.time.pomodoro.cyclesBeforeLongBreak = newValue
        }
    }

    ContentSection {
        icon: "work_alert"
        title: Translation.tr("In public places")

        SettingsOption {
            // search: робота приватність безпека 18+ nsfw work safety clipboard картинки
            icon: "assignment"
            label: Translation.tr("Blur sensitive images in the clipboard")
            note: Translation.tr("Images that you copied together with a link to an adult site")
            value: Config.options.workSafety.enable.clipboard
            onEdited: newValue => Config.options.workSafety.enable.clipboard = newValue
        }
        SettingsOption {
            // search: робота приватність аніме nsfw work safety wallpaper
            icon: "wallpaper"
            label: Translation.tr("Hide sensitive and anime wallpapers")
            note: Translation.tr("The shell finds them by the name of the file or folder")
            value: Config.options.workSafety.enable.wallpaper
            onEdited: newValue => Config.options.workSafety.enable.wallpaper = newValue
        }
        SettingsField {
            // search: wi-fi вайфай громадська мережа network keywords
            title: Translation.tr("In these networks")
            wide: true
            shown: Config.options.workSafety.enable.clipboard || Config.options.workSafety.enable.wallpaper
            hint: Translation.tr("This works when the Wi-Fi name contains one of these words. Put commas between the words.")
            value: Config.options.workSafety.triggerCondition.networkNameKeywords.join(", ")
            onEdited: newValue => Config.options.workSafety.triggerCondition.networkNameKeywords =
                newValue.toLowerCase().split(",").map(word => word.trim()).filter(word => word)
        }
    }
}
