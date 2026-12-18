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
import qs.kit
import "../common/functions/messages.js" as Messages

ContentPage {
    id: page
    forceWidth: true

    property var info: null // See scripts/system_info.py
    Process {
        id: infoProc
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

    readonly property var openLink: url => { // In the browser chosen in Settings
        Launch.open(url.toString());
        return true;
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
                page.updatesError = Translation.tr("Cannot find checkupdates. Install the pacman-contrib package.");
            } else if (online) {
                page.updatesError = Translation.tr("Cannot find updates. Make sure that the internet connection works.");
            }
        }
    }
    function checkUpdates(): void {
        page.updatesError = "";
        page.update = { stage: "idle" }; // The last result is old
        checker.online = true;
        checker.running = true;
    }
    function checkedText(): string {
        const date = new Date(page.checkedAt), now = DateTime.clock.date;
        const time = Translation.locale.toString(date, page.timeFormat);
        return date.toDateString() === now.toDateString() ? Translation.tr("Last check: today at %1").arg(time)
            : Translation.tr("Last check: %1 at %2").arg(Translation.locale.toString(date, Config.options.time.shortDateFormat)).arg(time);
    }
    readonly property string timeFormat: Config.options.time.format

    // The update itself goes on in a terminal. How far it is, wherever it was started, see scripts/system_update.py
    property var update: ({ stage: "idle" })
    property bool opening: false // The terminal, until pacman or the question for the password is there
    readonly property bool updating: opening || update.stage !== "idle"
    Process {
        running: true
        command: ["python3", "-B", Quickshell.shellPath("scripts/system_update.py"), "watch"]
        stdout: SplitParser {
            onRead: line => {
                try {
                    page.update = JSON.parse(line);
                } catch (e) {
                    return console.warn("[About] Could not read the state of the update:", e);
                }
                if (page.update.stage !== "idle") page.opening = false;
                else if (page.update.result) page.countUpdates();
            }
        }
    }
    // The command in the settings is for those who have set their own one
    readonly property bool ownCommand: !["", "kitty -1 --hold=yes fish -i -c 'pkexec pacman -Syu'"].includes(Config.options.apps.update)
    property string openingError: ""
    Process {
        id: opener
        command: ["python3", "-B", Quickshell.shellPath("scripts/system_update.py"), "terminal", Config.options.apps.terminal]
        stdout: SplitParser {
            onRead: line => {
                const answer = JSON.parse(line);
                if (answer.ok) return;
                page.opening = false;
                page.openingError = page.say(answer.error);
            }
        }
    }
    function startUpdate(): void {
        page.openingError = "";
        page.updatesError = "";
        page.update = { stage: "idle" };
        page.opening = true;
        if (page.ownCommand) Launch.shell(Config.options.apps.update);
        else opener.running = true;
    }
    function say(message: var): string {
        return Messages.say(message, text => Translation.tr(text), text => console.warn("[About]", text));
    }
    readonly property bool failed: !updating && update.result === "failed" && updates !== 0
    Timer {
        interval: 10000
        running: page.opening
        onTriggered: page.opening = false
    }
    function countUpdates(): void { // Offline: what is left of those already found
        if (checker.running) return;
        checker.online = false;
        checker.running = true;
    }
    function stageText(): string {
        if (page.opening) return Translation.tr("The terminal opens…");
        const update = page.update, packages = update.total > 0 ? Translation.tr("Packages: %1").arg(update.total) : "";
        switch (update.stage) {
        case "password": return Translation.tr("Enter your password");
        case "preparing": return Translation.tr("Downloading the lists of packages…");
        case "answer": return [Translation.tr("Answer the question in the terminal"), packages].filter(part => part).join(". ");
        case "downloading": return [Translation.tr("Downloading…"), packages].filter(part => part).join(" ");
        case "checking": return Translation.tr("Checking the packages…");
        case "installing": return update.total > 0 ? Translation.tr("Installed: %1 of %2").arg(update.done).arg(update.total) : Translation.tr("Installing…");
        case "finishing": return Translation.tr("Finishing the update…");
        }
        return "";
    }
    function resultText(): string {
        switch (page.update.result) {
        case "done": return Translation.tr("Updated: %1").arg(page.update.done);
        case "nothing": return Translation.tr("The update ended without changes");
        case "failed": return page.updates === 0 ? "" : page.update.error ? page.say(page.update.error) : Translation.tr("The terminal shows the reason");
        }
        return "";
    }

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
            icon: page.updates === 0 && !page.updating ? "check" : "deployed_code_update"
            active: page.updating || page.updates > 0
            name: page.updating ? Translation.tr("Updating the system") : checker.running && checker.online ? Translation.tr("Checking…") : page.failed ? Translation.tr("The update did not finish") : page.updates < 0 ? Translation.tr("Not checked")
                : page.updates === 0 ? Translation.tr("The system is up to date") : Translation.tr("Updates available: %1").arg(page.updates)
            error: !page.updating && (page.updatesError !== "" || page.openingError !== "" || page.failed)
            status: page.updating ? page.stageText() : page.openingError || page.updatesError || page.resultText() || (page.checkedAt > 0 ? page.checkedText() : "")
            below: SProgressView {
                Layout.fillWidth: true
                visible: page.updating && !["password", "answer"].includes(page.update.stage) // Then it waits for the user
                controlSize: "small"
                value: page.update.stage === "installing" && page.update.total > 0 ? page.update.done / page.update.total : page.update.stage === "finishing" ? 1 : null
                Accessible.name: Translation.tr("Updating the system")
                Accessible.description: page.stageText()
            }
            SButton {
                // search: оновлення пакунки pacman updates check
                working: checker.running
                enabled: !page.updating
                text: Translation.tr("Find updates")
                onTriggered: page.checkUpdates()
            }
            SButton {
                // search: встановити оновлення pacman upgrade install updates
                buttonStyle: page.updates > 0 ? "borderedProminent" : "bordered"
                enabled: !page.updating
                text: page.failed ? Translation.tr("Retry") : Translation.tr("Update…")
                onTriggered: page.startUpdate()
            }
        }
    }

    ContentSection {
        icon: "computer"
        title: Translation.tr("Computer")

        SettingsWait {
            visible: infoProc.running
            text: Translation.tr("Wait…")
        }
        Fact {
            // search: cpu процесор processor intel amd
            label: Translation.tr("Processor")
            value: page.info ? Translation.tr("%1 (threads: %2)").arg(page.info.processor).arg(page.info.cores) : ""
        }
        Fact {
            // search: відеокарта gpu graphics video card графіка graphics
            label: Translation.tr("Graphics card")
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
                SProgressView {
                    readonly property real used: 1 - disk.modelData.free / disk.modelData.total
                    Layout.fillWidth: true
                    Layout.leftMargin: 8
                    Layout.rightMargin: 8
                    value: used
                    tint: used > 0.9 ? Theme.destructive : Theme.accent
                    Accessible.name: Translation.tr("Used disk space")
                }
            }
        }
        SettingsLink {
            // search: диспетчер завдань процеси навантаження task manager system monitor processes
            icon: "monitoring"
            label: Translation.tr("System monitor")
            note: Translation.tr("Apps, processes and the load")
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
            // search: аптайм скільки працює uptime перезавантаження
            label: Translation.tr("Time since the last restart")
            value: page.info ? page.duration(page.info.uptime) : ""
        }
        SCopyButton {
            // search: копіювати характеристики copy system info specs відомості
            Layout.alignment: Qt.AlignRight
            Layout.rightMargin: 8
            text: Translation.tr("Copy the details")
            value: {
                const i = page.info;
                return !i ? "" : [
                    i.model, `${Translation.tr("Processor")}: ${i.processor}`, `${Translation.tr("Graphics card")}: ${i.graphics.join(", ")}`,
                    `${Translation.tr("Memory")}: ${Translation.tr("%1 GB").arg(page.decimal(i.memory / 1073741824))}`,
                    ...i.disks.map(disk => `${Translation.tr("Disk")} ${disk.mount}: ${page.diskSpace(disk)}`),
                    `${SystemInfo.distroName}, Linux ${i.kernel}`, `Hyprland ${i.hyprland}, Quickshell ${i.quickshell}`
                ].join("\n");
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
            spacing: 16
            Repeater {
                model: links.entries.filter(entry => entry.url)
                SLink {
                    required property var modelData
                    text: modelData.name
                    destination: modelData.url
                    openURL: page.openLink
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
            SLink {
                // search: автор розробник author developer googlebume github
                text: "GitHub"
                destination: "https://github.com/googlebume"
                openURL: page.openLink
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
            text: "© 2026 googlebume\n" + Translation.tr("This is free software. You can use, change and share it under the terms of GPL-3.0. There is no warranty.")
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
