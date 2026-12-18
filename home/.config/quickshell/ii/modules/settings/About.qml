pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets

ContentPage {
    id: page
    forceWidth: true

    property var info: null // See scripts/system_info.py
    Process {
        running: true
        command: [Quickshell.shellPath("scripts/system_info.py")]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    page.info = JSON.parse(text);
                } catch (e) {
                    console.warn("[About] Could not read the system info:", e);
                }
            }
        }
    }
    function gigabytes(bytes: real): string { // As on the box of a disk, not in powers of two
        return bytes >= 1e12 ? Translation.tr("%1 TB").arg(page.decimal(bytes / 1e12)) : Translation.tr("%1 GB").arg(Math.round(bytes / 1e9));
    }
    function decimal(number: real): string {
        return Number(number).toLocaleString(Qt.locale(Translation.languageCode), "f", 1);
    }
    function duration(seconds: int): string {
        const days = Math.floor(seconds / 86400), hours = Math.floor(seconds / 3600) % 24, minutes = Math.floor(seconds / 60) % 60;
        return [days ? Translation.tr("%1 d").arg(days) : "", hours ? Translation.tr("%1 h").arg(hours) : "", days ? "" : Translation.tr("%1 min").arg(minutes)].filter(part => part).join(" ");
    }

    function diskSpace(disk: var): string {
        return Translation.tr("%1 free of %2").arg(page.gigabytes(disk.free)).arg(page.gigabytes(disk.total));
    }

    // Updates. The service of the shell and this page share what checkupdates has downloaded,
    // so on opening the page only counts them and doesn't go online

    property int updates: -1 // Unknown
    property real checkedAt: 0
    property string updatesError: ""
    Process {
        id: checker
        property bool online: false
        running: true
        // The last line is when the lists of packages were last downloaded
        command: ["bash", "-c", `
            db="\${CHECKUPDATES_DB:-\${TMPDIR:-/tmp}/checkup-db-$UID}"
            if [ "$1" = online ]; then list=$(checkupdates --nocolor); code=$?; [ $code != 1 ] && touch "$db/sync"
            elif [ -d "$db/sync" ]; then list=$(checkupdates --nocolor --nosync); code=$?
            else exit 4; fi
            [ $code = 0 ] || [ $code = 2 ] || exit $code
            printf '%s' "$list" | grep -c .
            stat -c %Y "$db/sync"`, "checkupdates", online ? "online" : "cached"]
        stdout: StdioCollector {
            id: checkerOutput
        }
        onExited: code => {
            if (code === 0) {
                const lines = checkerOutput.text.trim().split("\n");
                page.updates = parseInt(lines[0]);
                page.checkedAt = parseInt(lines[1]) * 1000;
                page.updatesError = "";
            } else if (code === 127) {
                page.updatesError = Translation.tr("checkupdates is not installed (package pacman-contrib)");
            } else if (online) {
                page.updatesError = Translation.tr("Couldn't check. Is there an internet connection?");
            }
        }
    }
    function checkUpdates(): void {
        page.updatesError = "";
        checker.online = true;
        checker.running = true;
    }
    function checkedText(): string {
        const date = new Date(page.checkedAt), now = DateTime.clock.date;
        const time = Qt.locale().toString(date, page.timeFormat);
        return date.toDateString() === now.toDateString() ? Translation.tr("Checked today at %1").arg(time)
            : Translation.tr("Checked on %1 at %2").arg(Qt.locale().toString(date, Config.options.time.shortDateFormat)).arg(time);
    }
    readonly property string timeFormat: Config.options.time.format

    component Fact: RowLayout {
        id: fact
        property string label
        property string value
        visible: value !== ""
        Layout.fillWidth: true
        Layout.leftMargin: 8
        Layout.rightMargin: 8
        spacing: 16
        StyledText {
            Layout.alignment: Qt.AlignTop
            text: fact.label
            color: Appearance.colors.colOnSecondaryContainer
        }
        StyledText {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignRight
            wrapMode: Text.Wrap
            textFormat: Text.PlainText
            text: fact.value
            color: Appearance.colors.colSubtext
        }
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 4
        IconImage {
            Layout.alignment: Qt.AlignHCenter
            implicitSize: 72
            source: ["", "linux-symbolic"].includes(SystemInfo.logo) ? "" : Quickshell.iconPath(SystemInfo.logo) // Set in two steps
        }
        StyledText {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: page.info?.model ?? " "
            font.pixelSize: Appearance.font.pixelSize.title
            color: Appearance.colors.colOnLayer1
        }
        StyledText {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: SystemInfo.distroName
            color: Appearance.colors.colSubtext
        }
    }

    ContentSection {
        icon: "deployed_code_update"
        title: Translation.tr("Updates")

        DeviceRow {
            icon: page.updates === 0 ? "check" : "deployed_code_update"
            active: page.updates > 0
            name: checker.running && checker.online ? Translation.tr("Checking…") : page.updates < 0 ? Translation.tr("Not checked yet")
                : page.updates === 0 ? Translation.tr("The system is up to date") : Translation.tr("Updates available: %1").arg(page.updates)
            error: page.updatesError !== ""
            status: page.updatesError || (page.checkedAt > 0 ? page.checkedText() : "")
            DialogButton {
                // search: оновлення пакунки pacman updates check
                enabled: !checker.running
                buttonText: Translation.tr("Check")
                onClicked: page.checkUpdates()
            }
            DialogButton {
                // search: встановити оновлення pacman upgrade install updates
                primary: page.updates > 0
                buttonText: Translation.tr("Update…")
                onClicked: Launch.shell(Config.options.apps.update)
            }
        }
    }

    ContentSection {
        icon: "computer"
        title: Translation.tr("Computer")

        Fact {
            // search: cpu процесор processor intel amd
            label: Translation.tr("Processor")
            value: page.info ? Translation.tr("%1 (threads: %2)").arg(page.info.processor).arg(page.info.cores) : ""
        }
        Fact {
            // search: відеокарта gpu graphics video card
            label: Translation.tr("Graphics")
            value: page.info?.graphics.join("\n") ?? ""
        }
        Fact {
            // search: оперативна ram memory
            label: Translation.tr("Memory")
            value: page.info ? Translation.tr("%1 GB").arg(page.decimal(page.info.memory / 1073741824)) : ""
        }
        Fact {
            // search: ім'я комп'ютера hostname host name
            label: Translation.tr("Host name")
            value: page.info?.host ?? ""
        }
        Repeater {
            model: page.info?.disks ?? []
            ColumnLayout {
                id: disk
                required property var modelData
                Layout.fillWidth: true
                spacing: 6
                Fact {
                    // search: місце сховище накопичувач ssd disk storage free space
                    label: Translation.tr("Disk")
                    value: (disk.modelData.mount === "/" ? "" : `${disk.modelData.mount}: `) + page.diskSpace(disk.modelData)
                }
                StyledProgressBar {
                    readonly property real used: 1 - disk.modelData.free / disk.modelData.total
                    Layout.fillWidth: true
                    Layout.leftMargin: 8
                    Layout.rightMargin: 8
                    value: used
                    highlightColor: used > 0.9 ? Appearance.colors.colError : Appearance.colors.colPrimary
                    Accessible.name: Translation.tr("Disk space used")
                }
            }
        }
        SettingsLink {
            // search: диспетчер завдань процеси навантаження task manager system monitor processes
            icon: "monitoring"
            label: Translation.tr("System monitor")
            note: Translation.tr("Apps, processes and the current load")
            onClicked: Launch.shell(Config.options.apps.taskManager)
        }
    }

    ContentSection {
        icon: "info"
        title: Translation.tr("Versions")

        Fact {
            // search: лінукс arch linux kernel
            label: Translation.tr("Linux kernel")
            value: page.info?.kernel ?? ""
        }
        Fact {
            // search: версія version
            label: "Hyprland"
            value: page.info?.hyprland ?? ""
        }
        Fact {
            // search: версія version
            label: "Quickshell"
            value: page.info?.quickshell ?? ""
        }
        Fact {
            // search: аптайм скільки працює uptime
            label: Translation.tr("Time since restart")
            value: page.info ? page.duration(page.info.uptime) : ""
        }
        DialogButton {
            // search: копіювати характеристики copy system info specs
            id: copyButton
            property bool copied: false
            Layout.alignment: Qt.AlignRight
            Layout.rightMargin: 8
            enabled: page.info !== null
            buttonText: Translation.tr("Copy details")
            onClicked: {
                const i = page.info;
                Quickshell.clipboardText = [
                    i.model, `${Translation.tr("Processor")}: ${i.processor}`, `${Translation.tr("Graphics")}: ${i.graphics.join(", ")}`,
                    `${Translation.tr("Memory")}: ${Translation.tr("%1 GB").arg(page.decimal(i.memory / 1073741824))}`,
                    ...i.disks.map(disk => `${Translation.tr("Disk")} ${disk.mount}: ${page.diskSpace(disk)}`),
                    `${SystemInfo.distroName}, Linux ${i.kernel}`, `Hyprland ${i.hyprland}, Quickshell ${i.quickshell}`
                ].join("\n");
                copied = true;
                copiedTimer.restart();
            }
            Timer {
                id: copiedTimer
                interval: 2000
                onTriggered: copyButton.copied = false
            }
            Binding {
                when: copyButton.copied
                copyButton.buttonText: Translation.tr("Copied")
            }
        }
    }

    component Links: ContentSubsection {
        id: links
        property var entries: [] // [{ name, url }]
        Flow {
            Layout.fillWidth: true
            Layout.leftMargin: 8
            Layout.rightMargin: 8
            spacing: 6
            Repeater {
                model: links.entries.filter(entry => entry.url)
                DialogButton {
                    required property var modelData
                    buttonText: modelData.name
                    onClicked: Launch.open(modelData.url)
                }
            }
        }
    }
    ContentSection {
        icon: "link"
        title: Translation.tr("Links")

        Links {
            // search: arch wiki документація довідка підтримка помилка documentation help support bug privacy
            title: Translation.tr("Distribution")
            entries: [
                { name: Translation.tr("Website"), url: SystemInfo.homeUrl },
                { name: Translation.tr("Documentation"), url: SystemInfo.documentationUrl },
                { name: Translation.tr("Help"), url: SystemInfo.supportUrl },
                { name: Translation.tr("Report a bug"), url: SystemInfo.bugReportUrl },
                { name: Translation.tr("Privacy policy"), url: SystemInfo.privacyPolicyUrl }
            ]
        }
    }

    ContentSection {
        icon: "person"
        title: Translation.tr("Author")

        DeviceRow {
            icon: "person"
            name: "googlebume"
            status: Translation.tr("Author of Vidblysk")
            DialogButton {
                // search: автор розробник author developer googlebume github
                buttonText: "GitHub"
                onClicked: Launch.open("https://github.com/googlebume")
            }
        }
        Links {
            // search: dotfiles vidblysk оболонка shell github документація помилка issues documentation bug
            title: "Vidblysk"
            entries: [
                { name: Translation.tr("Source code"), url: "https://github.com/googlebume/vidblysk-arch" },
                { name: Translation.tr("Documentation"), url: "https://github.com/googlebume/vidblysk-arch#readme" },
                { name: Translation.tr("Report a bug"), url: "https://github.com/googlebume/vidblysk-arch/issues" }
            ]
        }
    }

    ContentSection {
        icon: "license"
        title: Translation.tr("License")

        SettingsNote { // The notices of other authors are in NOTICE.md
            text: "© 2026 googlebume\n" + Translation.tr("This is free software: you may use, change and share it under the terms of GPL-3.0. It comes with no warranty.")
        }
        Links {
            // search: ліцензія авторські права гарантія license copyright gpl warranty
            title: "GPL-3.0"
            entries: [
                { name: Translation.tr("License text"), url: "https://www.gnu.org/licenses/gpl-3.0.html" },
                { name: Translation.tr("Notices"), url: "https://github.com/googlebume/vidblysk-arch/blob/main/NOTICE.md" }
            ]
        }
    }
}
