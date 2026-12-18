pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets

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
                    page.clockError = Translation.tr("Couldn't read the clock settings");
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
                ? Translation.tr("Not changed: an administrator password is required") : Translation.tr("Couldn't change: %1").arg(reason || code);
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
            // search: синхронізація інтернет годинник ntp automatic time sync clock
            icon: "cloud_sync"
            label: Translation.tr("Set time automatically")
            enabled: (page.clock?.canNtp ?? false) && !page.changingClock
            note: !page.clock ? "" : !page.clock.canNtp ? Translation.tr("The system has no time synchronization service")
                : !page.clock.ntp ? Translation.tr("The clock may slowly run ahead or behind")
                : page.clock.synchronized ? Translation.tr("The clock is in sync with the internet") : Translation.tr("Not yet in sync with the internet")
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
                if (open) zoneSearch.forceActiveFocus();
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
            MaterialTextField {
                id: zoneSearch
                showLabel: false
                Layout.fillWidth: true
                Layout.leftMargin: 8
                Layout.rightMargin: 8
                placeholderText: Translation.tr("City or country")
                Accessible.name: Translation.tr("Search for a time zone")
                onAccepted: if (text.trim() && zonePicker.found.length > 0) zonePicker.choose(zonePicker.found[0])
                Keys.onEscapePressed: zoneRow.open = false
            }
            Repeater {
                model: zonePicker.found.slice(0, 7)
                RippleButton {
                    id: zoneButton
                    required property var modelData
                    Layout.fillWidth: true
                    liquid: false
                    padding: 0
                    implicitHeight: Appearance.sizes.controlHeight
                    buttonRadius: Appearance.rounding.verysmall
                    Accessible.name: page.zoneName(modelData)
                    onClicked: zonePicker.choose(modelData)
                    contentItem: StyledText {
                        leftPadding: 8
                        rightPadding: 8
                        verticalAlignment: Text.AlignVCenter
                        elide: Text.ElideRight
                        text: page.zoneName(zoneButton.modelData)
                        color: Appearance.colors.colOnSecondaryContainer
                    }
                }
            }
            SettingsNote {
                text: zonePicker.found.length === 0 ? Translation.tr("Nothing found. Try the country or the biggest city nearby.")
                    : zonePicker.found.length > 7 ? Translation.tr("More results: %1. Type more to narrow them down.").arg(zonePicker.found.length - 7) : ""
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
            onSelected: newValue => {
                // Hyprlock has a variable for each: $TIME is 24-hour, $TIME12 is 12-hour with AM/PM
                const variable = newValue === "hh:mm" ? "$TIME" : "$TIME12";
                Quickshell.execDetached(["sed", "-i", "--follow-symlinks", "-E", `s/\\$TIME(12)?\\b/${variable}/g`, `${FileUtils.trimFileProtocol(Directories.config)}/hypr/hyprlock.conf`]);
                page.time.format = newValue;
            }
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
            note: Translation.tr("A second hand on the round desktop clock. Uses a little more battery.")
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
            note: Translation.tr("On the vertical menu bar and in the weather details")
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
        return all.map(format => ({ displayName: Qt.locale().toString(today, format), value: format }));
    }

    ContentSection {
        icon: "language"
        title: Translation.tr("Language")

        SettingsPicker {
            // search: переклад інтерфейсу українська англійська interface language translation
            title: Translation.tr("Shell language")
            note: Translation.tr("Language of the menu bar, sidebars, notifications and this window")
            options: [{ displayName: Translation.tr("Same as system"), value: "auto" }, ...Translation.allAvailableLanguages.map(code => ({ displayName: page.languageName(code), value: code }))]
            currentValue: Config.options.language.ui
            onSelected: newValue => Config.options.language.ui = newValue
        }
        ContentSubsection {
            // search: перекласти gemini ai translate generate locale
            title: Translation.tr("Translate into another language")
            note: translator.error || (translator.running ? Translation.tr("Translating, this takes about two minutes. Don't close the window.")
                : Translation.tr("Gemini translates the shell into a language that is not in the list. It needs a Gemini key: use the /key command in the left sidebar."))
            noteColor: translator.error ? Appearance.colors.colError : Appearance.colors.colSubtext
            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 8
                Layout.rightMargin: 8
                spacing: 8
                MaterialTextField {
                    id: locale
                    showLabel: false
                    Layout.fillWidth: true
                    enabled: !translator.running
                    placeholderText: Translation.tr("Language code, for example pl_PL")
                    Accessible.name: Translation.tr("Language code")
                    readonly property bool valid: /^[a-z]{2,3}_[A-Z]{2}$/.test(text.trim())
                    onAccepted: if (valid) translator.start()
                }
                DialogButton {
                    enabled: locale.valid && !translator.running
                    buttonText: Translation.tr("Translate")
                    onClicked: translator.start()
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
        onExited: code => error = code === 0 ? "" : code === 3 ? Translation.tr("There is no Gemini key. Add it with the /key command in the left sidebar.") : Translation.tr("Couldn't translate")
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
            // search: помодоро цикли cycles
            icon: "repeat"
            label: Translation.tr("Rounds before a long break")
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
            // search: робота приватність безпека 18+ nsfw work safety clipboard
            icon: "assignment"
            label: Translation.tr("Blur sensitive images in the clipboard")
            note: Translation.tr("Images copied along with a link to an adult site")
            value: Config.options.workSafety.enable.clipboard
            onEdited: newValue => Config.options.workSafety.enable.clipboard = newValue
        }
        SettingsOption {
            // search: робота приватність аніме nsfw work safety wallpaper
            icon: "wallpaper"
            label: Translation.tr("Hide sensitive and anime wallpapers")
            note: Translation.tr("Recognized by the name of the file or folder")
            value: Config.options.workSafety.enable.wallpaper
            onEdited: newValue => Config.options.workSafety.enable.wallpaper = newValue
        }
        SettingsField {
            // search: wi-fi вайфай громадська мережа network keywords
            title: Translation.tr("On these networks")
            wide: true
            enabled: Config.options.workSafety.enable.clipboard || Config.options.workSafety.enable.wallpaper
            hint: Translation.tr("Applies when the Wi-Fi name contains one of these words. Separated by commas.")
            value: Config.options.workSafety.triggerCondition.networkNameKeywords.join(", ")
            onEdited: newValue => Config.options.workSafety.triggerCondition.networkNameKeywords =
                newValue.toLowerCase().split(",").map(word => word.trim()).filter(word => word)
        }
    }
}
