import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtMultimedia
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common
import qs.modules.common.widgets

// Налаштування вебкамери через v4l2-ctl. Значення зберігаються в ~/.config/camera-tune.conf
// і застосовуються при вході скриптом ~/.local/bin/camera-tune (exec-once у hypr/custom/execs.conf).
ContentPage {
    id: page
    forceWidth: true

    property string device: ""
    property string cameraName: ""
    property var ctrls: ({}) // name -> { type, min, max, step, def, value, inactive, menu }
    property var order: []   // імена контролів у порядку v4l2-ctl (автоматичні режими йдуть перед залежними)
    property var pending: ({})
    property int fullW: 1920 // розмір сенсора: координати ROI задаються в ньому
    property int fullH: 1080
    property bool saveAfterRead: false
    property var writeQueue: [] // записи в камеру строго по черзі: інакше старіша команда може виконатися пізніше за новішу
    property int writeSerial: 0 // зростає з кожною локальною зміною; читання, почате до неї, застаріле
    property int readSerial: 0
    property bool glareAuto: true // режим служби camera-glare-auto, з ~/.config/camera-glare.conf
    readonly property string home: Quickshell.env("HOME")
    readonly property string confPath: `${home}/.config/camera-tune.conf`
    readonly property string tuneScript: `${home}/.local/bin/camera-tune`

    Component.onCompleted: startRead()

    Process {
        id: readProc
        command: ["sh", "-c", `for d in /dev/video*; do
            v4l2-ctl -d "$d" --get-ctrl=brightness >/dev/null 2>&1 || continue
            echo "DEV $d $(cat /sys/class/video4linux/\${d#/dev/}/name)"
            echo "GLARE $(grep -m1 '^mode=' "$HOME/.config/camera-glare.conf" 2>/dev/null)"
            v4l2-ctl -d "$d" --list-formats-ext | awk '/Size/ { print "SIZE", $3; exit }'
            v4l2-ctl -d "$d" --list-ctrls-menus
            exit
        done`]
        stdout: StdioCollector {
            onStreamFinished: {
                if (page.readSerial === page.writeSerial)
                    page.parse(text);
                else
                    saveTimer.restart(); // поки читали, користувач щось змінив — перечитаємо пізніше
            }
        }
    }

    Process {
        id: writer
        onExited: page.runNextWrite()
    }

    Process {
        id: resetProc
        command: [page.tuneScript, "reset"]
        onExited: {
            page.writeSerial++;
            page.startRead();
        }
    }

    Timer { // Злиття частих змін слайдера в один запис
        id: applyTimer
        interval: 40
        onTriggered: {
            const items = Object.keys(page.pending).map(k => `${k}=${page.pending[k]}`);
            page.pending = {};
            page.enqueueWrite(items);
        }
    }

    Timer { // Після змін перечитати стан з камери і зберегти його
        id: saveTimer
        interval: 600
        onTriggered: {
            if (writer.running || readProc.running || page.writeQueue.length > 0 || applyTimer.running) {
                restart();
                return;
            }
            page.saveAfterRead = true;
            page.startRead();
        }
    }

    function startRead() {
        if (readProc.running) {
            saveTimer.restart();
            return;
        }
        readSerial = writeSerial;
        readProc.running = true;
    }

    function enqueueWrite(items) {
        if (items.length === 0) return;
        writeQueue.push(items);
        if (!writer.running) runNextWrite();
    }

    function runNextWrite() {
        const items = writeQueue.shift();
        if (!items) return;
        // По одному контролу: кома в ROI "(l,t)/WxH" не змішується з іншими, а невдалий не блокує решту
        writer.command = ["sh", "-c", 'd=$1; shift; for kv; do v4l2-ctl -d "$d" --set-ctrl="$kv"; done', "sh", device, ...items];
        writer.running = true;
    }

    function parse(text) {
        const result = {};
        const names = [];
        let last = null;
        for (const line of text.split("\n")) {
            const dev = line.match(/^DEV (\S+) (.*)$/);
            if (dev) {
                device = dev[1];
                cameraName = dev[2].split(":")[0];
                continue;
            }
            const glare = line.match(/^GLARE (.*)$/);
            if (glare) {
                glareAuto = glare[1] !== "mode=manual"; // без файлу служба теж вважає режим автоматичним
                continue;
            }
            const size = line.match(/^SIZE (\d+)x(\d+)$/);
            if (size) {
                fullW = Number(size[1]);
                fullH = Number(size[2]);
                continue;
            }
            const m = line.match(/^\s*(\w+) 0x[0-9a-f]+ \((\w+)\)\s*:\s*(.*)$/);
            if (m) {
                const c = { type: m[2], menu: [] };
                const kvRe = /(\w+)=(\S+)/g;
                let kv;
                while ((kv = kvRe.exec(m[3])) !== null)
                    c[kv[1]] = kv[2];
                c.min = Number(c.min ?? 0);
                c.max = Number(c.max ?? 1);
                c.step = Number(c.step ?? 1);
                c.def = Number(c.default);
                if (c.type === "rect")
                    c.rect = parseRect(c.value); // value лишається рядком "(l,t)/WxH"
                else
                    c.value = Number(c.value);
                c.inactive = (c.flags ?? "").includes("inactive");
                c.readOnly = (c.flags ?? "").includes("read-only");
                result[m[1]] = c;
                names.push(m[1]);
                last = c;
                continue;
            }
            const item = line.match(/^\s*(\d+): (.*)$/);
            if (item && last)
                last.menu.push({ value: Number(item[1]), displayName: item[2] });
        }
        ctrls = result;
        order = names;
        if (saveAfterRead) {
            saveAfterRead = false;
            save();
        }
    }

    function save() {
        // Тільки змінені й активні контроли: решта лишається заводською
        const lines = order.filter(n => {
            const c = ctrls[n];
            if (c.type === "rect")
                return false; // ROI лишається на весь кадр (його повертає camera-tune reset)
            return !c.readOnly && !c.inactive && !isNaN(c.def) && c.value !== c.def;
        }).map(n => `${n}=${ctrls[n].value}\n`);
        Quickshell.execDetached(["sh", "-c", 'printf "%s" "$1" > "$2"', "sh", lines.join(""), confPath]);
    }

    function setLocal(name, value) {
        writeSerial++;
        const copy = Object.assign({}, ctrls);
        copy[name] = Object.assign({}, copy[name], { value: value });
        if (copy[name].type === "rect")
            copy[name].rect = parseRect(value);
        ctrls = copy;
    }

    // Захист від засвітів: сила −100 (світліше) … +100 (темніше). Спершу гамма, за її межею —
    // яскравість (гамма чистіша: не провалює тіні). Шкала та сама, що в ~/.local/bin/camera-glare-auto:
    // заміри 2026-11-04 — обличчя 33 (+100) … 99 (0) … ~160 (−100). В авто силу під час дзвінка
    // підбирає служба, сторінка лише показує її. Компенсація контрового світла тут вимикається.
    readonly property int gammaNeutral: 120
    readonly property int gammaDark: 90
    readonly property int gammaBright: 150
    readonly property int brightNeutral: 128
    readonly property int brightDark: 68
    readonly property int brightBright: 160
    readonly property string glareConf: `${home}/.config/camera-glare.conf`
    readonly property int glareStrength: {
        const gamma = ctrls.gamma?.value ?? gammaNeutral;
        const bright = ctrls.brightness?.value ?? brightNeutral;
        let s = (gammaNeutral - gamma) / (gammaNeutral - gammaDark) * 50;
        if (bright < brightNeutral)
            s += (brightNeutral - bright) / (brightNeutral - brightDark) * 50;
        else
            s -= (bright - brightNeutral) / (brightBright - brightNeutral) * 50;
        return Math.max(-100, Math.min(100, Math.round(s)));
    }

    function blcOff() {
        if ((ctrls.backlight_compensation?.value ?? 0) !== 0)
            setNow("backlight_compensation", 0);
    }

    function setGlareAuto(on) {
        glareAuto = on;
        Quickshell.execDetached(["sh", "-c", 'printf "mode=%s\\n" "$1" > "$2"', "sh", on ? "auto" : "manual", glareConf]);
        blcOff();
    }

    // Рух повзунка сам вимикає «Авто»
    function setGlareManual(strength) {
        if (glareAuto)
            setGlareAuto(false);
        blcOff();
        const g = strength >= 0
            ? gammaNeutral - (gammaNeutral - gammaDark) * Math.min(strength, 50) / 50
            : gammaNeutral + (gammaBright - gammaNeutral) * Math.min(-strength, 50) / 50;
        const b = strength >= 0
            ? brightNeutral - (brightNeutral - brightDark) * Math.max(strength - 50, 0) / 50
            : brightNeutral + (brightBright - brightNeutral) * Math.max(-strength - 50, 0) / 50;
        queueCtrl("gamma", Math.round(g));
        queueCtrl("brightness", Math.round(b));
    }

    function signed(v) {
        return v > 0 ? `+${v}` : `${v}`;
    }

    Timer { // В авто служба міняє силу під час дзвінка — показуємо її наживо
        interval: 2000
        repeat: true
        running: page.glareAuto && page.device.length > 0
        onTriggered: if (!readProc.running && !writer.running) page.startRead()
    }

    function parseRect(text) {
        const r = String(text).match(/\((-?\d+),(-?\d+)\)\/(\d+)x(\d+)/);
        return r ? { l: Number(r[1]), t: Number(r[2]), w: Number(r[3]), h: Number(r[4]) } : null;
    }


    function queueCtrl(name, value) {
        if (ctrls[name]?.value === value) return;
        setLocal(name, value);
        pending[name] = value;
        applyTimer.restart();
        saveTimer.restart();
    }

    // Перемикачі режимів змінюють, які контроли активні, тож одразу перечитуємо
    function setNow(name, value) {
        setLocal(name, value);
        enqueueWrite([`${name}=${value}`]);
        saveTimer.restart();
    }

    function previewFormat(cameraDevice) {
        // MJPEG 1280x720@30, а не YUYV 1080p@5 fps, який Qt інколи бере сам
        let best = null;
        for (const f of cameraDevice.videoFormats) {
            if (f.resolution.width === 1280 && f.resolution.height === 720 && f.maxFrameRate >= 29)
                best = f;
        }
        return best ?? cameraDevice.videoFormats[0];
    }

    component ValueSlider: RowLayout {
        id: sliderRow
        property string label
        property string icon
        property real value
        property real from: 0
        property real to: 1
        property real step: 1
        property real def: from
        property string suffix: ""
        property string valueText: "" // якщо задано — показується замість числа
        signal userMoved(int value)
        opacity: enabled ? 1 : 0.4
        spacing: 10
        Layout.leftMargin: 8
        Layout.rightMargin: 8

        OptionalMaterialSymbol {
            icon: sliderRow.icon
            iconSize: Appearance.font.pixelSize.larger
        }
        StyledText {
            Layout.preferredWidth: 150
            text: sliderRow.label
            color: Appearance.colors.colOnSecondaryContainer
        }
        StyledSlider {
            configuration: StyledSlider.Configuration.XS
            usePercentTooltip: false
            from: sliderRow.from
            to: sliderRow.to
            stepSize: sliderRow.step
            snapMode: Slider.SnapAlways
            stopIndicatorValues: [sliderRow.def]
            value: sliderRow.value
            onMoved: sliderRow.userMoved(Math.round(value))
        }
        StyledText {
            Layout.preferredWidth: 72
            horizontalAlignment: Text.AlignRight
            text: sliderRow.valueText || (Math.round(sliderRow.value) + sliderRow.suffix)
            color: Appearance.colors.colSubtext
        }
    }

    component CtrlSlider: ValueSlider {
        required property string name
        readonly property var c: page.ctrls[name]
        visible: c !== undefined
        enabled: c !== undefined && !c.inactive
        from: c?.min ?? 0
        to: c?.max ?? 1
        step: c?.step ?? 1
        def: c?.def ?? 0
        value: c?.value ?? 0
        onUserMoved: v => page.queueCtrl(name, v)
    }

    // Як ConfigSwitch, але стан завжди береться ззовні (з камери), а не з власного checked
    component StateSwitch: RippleButton {
        id: switchRow
        property string buttonIcon
        property bool on
        Layout.fillWidth: true
        implicitHeight: contentItem.implicitHeight + (Appearance.apple ? 2 : 8) * 2
        verticalPadding: Appearance.apple ? 2 : padding
        font.pixelSize: Appearance.font.pixelSize.small
        font.family: Appearance.apple ? Appearance.font.family.main : Qt.application.font.family
        font.variableAxes: Appearance.apple ? Appearance.font.variableAxes.main : ({})

        contentItem: RowLayout {
            spacing: 10
            OptionalMaterialSymbol {
                icon: switchRow.buttonIcon
                iconSize: Appearance.font.pixelSize.larger
            }
            StyledText {
                Layout.fillWidth: true
                wrapMode: Appearance.apple ? Text.WordWrap : Text.NoWrap
                text: switchRow.text
                font: switchRow.font
                color: Appearance.colors.colOnSecondaryContainer
            }
            StyledSwitch {
                down: switchRow.down
                Layout.fillWidth: false
                checked: switchRow.on
                onClicked: {
                    checked = Qt.binding(() => switchRow.on);
                    switchRow.clicked();
                }
            }
        }
    }

    component CtrlSwitch: StateSwitch {
        required property string name
        property int onValue: 1
        property int offValue: 0
        readonly property var c: page.ctrls[name]
        visible: c !== undefined
        on: c?.value === onValue
        onClicked: page.setNow(name, on ? offValue : onValue)
    }

    ContentSection {
        icon: "photo_camera"
        title: page.cameraName.length > 0 ? page.cameraName : Translation.tr("Camera")

        StyledText {
            visible: page.device.length === 0 && !readProc.running
            Layout.leftMargin: 8
            Layout.fillWidth: Appearance.apple
            wrapMode: Appearance.apple ? Text.WordWrap : Text.NoWrap
            text: Translation.tr("No camera found (v4l-utils and a camera with brightness controls are needed)")
            color: Appearance.colors.colSubtext
        }

        ConfigSwitch {
            id: previewSwitch
            visible: page.device.length > 0
            buttonIcon: "videocam"
            service: true
            text: Translation.tr("Live preview")
            checked: false
        }

        Rectangle {
            visible: previewSwitch.checked
            Layout.fillWidth: true
            Layout.preferredHeight: Appearance.apple ? width * 9 / 16 : 338 // 16:9 при ширині сторінки 600
            radius: Appearance.rounding.normal
            color: Appearance.colors.colLayer1
            clip: true

            MediaDevices {
                id: mediaDevices
            }

            CaptureSession {
                camera: Camera {
                    id: camera
                    active: previewSwitch.checked
                    cameraDevice: {
                        for (const d of mediaDevices.videoInputs)
                            if (d.id == page.device)
                                return d;
                        return mediaDevices.defaultVideoInput;
                    }
                    cameraFormat: page.previewFormat(cameraDevice)
                }
                videoOutput: videoOutput
            }

            VideoOutput {
                id: videoOutput
                anchors.fill: parent
                fillMode: VideoOutput.PreserveAspectFit
            }

            StyledText {
                anchors.centerIn: parent
                visible: camera.error !== Camera.NoError
                text: Translation.tr("The camera is in use by another app, such as Meet.\nThe settings still apply: see the result there.")
                horizontalAlignment: Text.AlignHCenter
                color: Appearance.colors.colSubtext
            }
        }
    }

    ContentSection {
        visible: page.device.length > 0
        icon: "tune"
        title: Translation.tr("Image")

        CtrlSlider { name: "contrast"; label: Translation.tr("Contrast"); icon: "contrast" }
        CtrlSlider { name: "saturation"; label: Translation.tr("Saturation"); icon: "palette" }
        CtrlSlider { name: "sharpness"; label: Translation.tr("Sharpness"); icon: "deblur" }
        CtrlSlider { name: "hue"; label: Translation.tr("Hue"); icon: "colorize" }
    }

    ContentSection {
        visible: page.device.length > 0
        icon: "wb_sunny"
        title: Translation.tr("Light and color")

        ContentSubsection {
            visible: page.ctrls.gamma !== undefined
            title: Translation.tr("Glare protection")
            tooltip: Translation.tr("Strength: from −100 (lighter) through 0 (standard) to +100 (darker).\nGamma is used first, then brightness beyond its range.\nAutomatic: during a call the camera-glare-auto service sets the strength by how bright the face is\n(works when Chrome gets the camera through PipeWire). Moving the slider switches to manual.\nBacklight compensation, which brightens the face, is off meanwhile.")

            StateSwitch {
                buttonIcon: "brightness_auto"
                text: Translation.tr("Automatic")
                on: page.glareAuto
                onClicked: page.setGlareAuto(!page.glareAuto)
            }
            ValueSlider {
                opacity: page.glareAuto ? 0.6 : 1
                label: page.glareAuto ? Translation.tr("Strength (automatic)") : Translation.tr("Strength (manual)")
                icon: "tonality"
                from: -100
                to: 100
                def: 0
                valueText: page.glareAuto ? Translation.tr("auto %1").arg(page.signed(page.glareStrength)) : page.signed(page.glareStrength)
                value: page.glareStrength
                onUserMoved: v => page.setGlareManual(v)
            }
        }

        CtrlSwitch {
            name: "white_balance_automatic"
            buttonIcon: "wb_auto"
            text: Translation.tr("Automatic white balance")
        }
        CtrlSlider { name: "white_balance_temperature"; label: Translation.tr("Temperature, K"); icon: "thermostat" }

        CtrlSwitch {
            name: "auto_exposure"
            buttonIcon: "brightness_auto"
            text: Translation.tr("Automatic exposure")
            onValue: 3  // Aperture Priority
            offValue: 1 // Manual
        }
        CtrlSlider { name: "exposure_time_absolute"; label: Translation.tr("Shutter speed"); icon: "shutter_speed" }

        CtrlSwitch {
            name: "exposure_dynamic_framerate"
            buttonIcon: "slow_motion_video"
            text: Translation.tr("Lower the frame rate in the dark (brighter, but blurs motion)")
        }

        ContentSubsection {
            visible: page.ctrls.power_line_frequency !== undefined
            title: Translation.tr("Mains frequency")
            tooltip: Translation.tr("Removes flickering bands caused by lamps. 50 Hz in Ukraine and the rest of Europe.")

            ConfigSelectionArray {
                currentValue: page.ctrls.power_line_frequency?.value
                onSelected: v => page.setNow("power_line_frequency", v)
                options: (page.ctrls.power_line_frequency?.menu ?? []).map(o => ({
                    displayName: o.value === 0 ? Translation.tr("Off") : Translation.tr(o.displayName),
                    value: o.value
                }))
            }
        }

        RippleButtonWithIcon {
            Layout.fillWidth: true
            Layout.topMargin: 8
            buttonRadius: Appearance.rounding.small
            materialIcon: "restart_alt"
            mainText: Translation.tr("Restore factory settings")
            enabled: !resetProc.running
            onClicked: resetProc.running = true
        }
    }
}
