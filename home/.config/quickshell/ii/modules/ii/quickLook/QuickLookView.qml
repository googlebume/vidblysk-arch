pragma ComponentBehavior: Bound
import qs
import qs.kit
import qs.services
import qs.modules.common.functions
import QtQuick
import QtQuick.Window

/**
 * A picture with a toolbar: pinch or Ctrl and the wheel, + − 0, turning, moving. `zoom` is 1 when the picture fits;
 * `now` is the true scale, 1 is a pixel of the picture on a pixel of the screen.
 */
FocusScope {
    id: root
    property var shown
    signal closed
    signal erased
    focus: true
    Component.onCompleted: forceActiveFocus() // The loaders above are focus scopes that nobody has entered
    Accessible.role: Accessible.Dialog
    Accessible.name: bar.title

    // A huge picture is loaded smaller, its own size is asked for then
    property size original
    readonly property size pixels: original.width > 0 ? original : Qt.size(picture.implicitWidth, picture.implicitHeight)
    readonly property size natural: Qt.size(pixels.width / Screen.devicePixelRatio, pixels.height / Screen.devicePixelRatio)
    readonly property real turn: tilt.value * Math.PI / 180
    // The box around the turned picture
    readonly property real boxWidth: natural.width * Math.abs(Math.cos(turn)) + natural.height * Math.abs(Math.sin(turn))
    readonly property real boxHeight: natural.width * Math.abs(Math.sin(turn)) + natural.height * Math.abs(Math.cos(turn))
    readonly property real fit: boxWidth > 0 ? Math.max(0.0001, Math.min(1, (view.width - 24) / boxWidth, (view.height - 24) / boxHeight)) : 1
    readonly property real zoom: scaling.value
    readonly property bool zoomed: scaling.target > 1.001
    readonly property real now: fit * zoom
    readonly property real most: Math.max(4, 8 / fit)
    readonly property bool ready: picture.status === Image.Ready
    readonly property int turned: ((Math.round(tilt.target / 90) * 90) % 360 + 360) % 360
    property string note
    property string noteIcon

    function room(k: real): point { return Qt.point(Math.max(0, (boxWidth * fit * k - view.width) / 2 + 12), Math.max(0, (boxHeight * fit * k - view.height) / 2 + 12)); }
    function held(p: point, k: real): point {
        const r = room(k), fits = Qt.point(boxWidth * fit * k <= view.width, boxHeight * fit * k <= view.height);
        return Qt.point(fits.x ? 0 : Math.max(-r.x, Math.min(r.x, p.x)), fits.y ? 0 : Math.max(-r.y, Math.min(r.y, p.y)));
    }
    /** `at` stays where it is on the screen, from the middle of the view */
    function zoomTo(k: real, at: point, smooth: bool): void {
        if (!ready) return;
        const from = smooth ? scaling.target : scaling.value, x = smooth ? shiftX.target : shiftX.value, y = smooth ? shiftY.target : shiftY.value;
        const p = held(Qt.point(at.x - (at.x - x) * k / from, at.y - (at.y - y) * k / from), k);
        if (smooth) { scaling.target = k; shiftX.target = p.x; shiftY.target = p.y; }
        else { scaling.track(k); shiftX.track(p.x); shiftY.track(p.y); }
    }
    function step(by: real): void { zoomTo(Math.max(1, Math.min(most, scaling.target * by)), Qt.point(0, 0), true); }
    function rotate(by: int): void {
        if (!ready) return;
        tilt.target = Math.round(tilt.target / 90) * 90 + by;
        scaling.target = 1; shiftX.target = 0; shiftY.target = 0;
    }
    function pan(x: real, y: real): void {
        const p = held(Qt.point(shiftX.target + x, shiftY.target + y), scaling.target);
        shiftX.target = p.x; shiftY.target = p.y;
    }
    function reset(): void { scaling.jump(1); shiftX.jump(0); shiftY.jump(0); tilt.jump(0); }
    function say(text: string, icon: string): void { note = text; noteIcon = icon; quiet.restart(); }
    function act(action: string): void { if (ready) QuickLook[action](turned); }

    readonly property string path: shown?.path ?? ""
    onPathChanged: { original = Qt.size(0, 0); reset(); }
    function measure(): void {
        const of = path, w = picture.implicitWidth, h = picture.implicitHeight;
        if (Math.max(w, h) < limit) return;
        QuickLook.measure(of, (x, y) => {
            if (!root || of !== path || !x || !y) return;
            original = (x > y) === (w > h) ? Qt.size(x, y) : Qt.size(y, x); // A photo may lie on its side in the file
        });
    }
    readonly property int limit: 4096

    SSpringValue { id: scaling; target: 1; response: 0.36; epsilon: 0.0005 }
    SSpringValue { id: shiftX; response: 0.36; epsilon: 0.2 }
    SSpringValue { id: shiftY; response: 0.36; epsilon: 0.2 }
    SSpringValue { id: tilt; response: 0.4; epsilon: 0.05 }

    Keys.onPressed: event => {
        const ctrl = event.modifiers & Qt.ControlModifier;
        switch (event.key) {
        case Qt.Key_Escape: case Qt.Key_Space: root.closed(); break;
        case Qt.Key_Plus: case Qt.Key_Equal: root.step(1.5); break;
        case Qt.Key_Minus: case Qt.Key_Underscore: root.step(1 / 1.5); break;
        case Qt.Key_0: root.zoomTo(1, Qt.point(0, 0), true); break;
        case Qt.Key_1: root.zoomTo(1 / root.fit, Qt.point(0, 0), true); break;
        case Qt.Key_R: root.rotate(event.modifiers & Qt.ShiftModifier ? -90 : 90); break;
        case Qt.Key_Left: root.pan(80, 0); break;
        case Qt.Key_Right: root.pan(-80, 0); break;
        case Qt.Key_Up: root.pan(0, 80); break;
        case Qt.Key_Down: root.pan(0, -80); break;
        case Qt.Key_C: if (!ctrl) return; root.act("copy"); break;
        case Qt.Key_S: if (!ctrl || !root.shown?.kept) return; root.act("save"); break;
        case Qt.Key_Delete: if (!root.shown?.own) return; QuickLook.remove(false); break;
        default: return;
        }
        event.accepted = true;
    }

    Connections { // It goes back as it came: straight and whole
        target: GlobalStates
        function onQuickLookOpenChanged(): void {
            if (GlobalStates.quickLookOpen) return;
            scaling.target = 1; shiftX.target = 0; shiftY.target = 0;
            tilt.track(((tilt.value + 180) % 360 + 360) % 360 - 180); // The short way
            tilt.target = 0;
        }
    }

    Rectangle { anchors.fill: parent; color: Theme.windowBg }
    Item {
        id: view
        anchors { fill: parent; topMargin: bar.height }
        clip: true
        Image {
            id: picture
            anchors.centerIn: parent
            anchors.horizontalCenterOffset: shiftX.value
            anchors.verticalCenterOffset: shiftY.value
            width: root.natural.width * root.now
            height: root.natural.height * root.now
            rotation: tilt.value
            asynchronous: true
            cache: false
            autoTransform: true
            smooth: root.now < 3 // Then the pixels themselves are of interest
            mipmap: root.now < 0.6
            source: QuickLook.urlOf(root.path)
            // A huge photo would take hundreds of MB. A drawing would be blown up to this size instead
            sourceSize: root.path.toLowerCase().endsWith(".svg") ? undefined : Qt.size(root.limit, root.limit)
            onStatusChanged: if (status === Image.Ready) root.measure()
        }
        SDragGesture { // Only when there is something to move, otherwise the pull belongs to the whole window
            id: mover
            property point from
            minimumDistance: 2
            enabled: root.zoomed
            cursorShape: active ? Qt.ClosedHandCursor : Qt.OpenHandCursor
            onStarted: { from = Qt.point(shiftX.value, shiftY.value); }
            onChanged: {
                const p = root.held(Qt.point(from.x + translation.x, from.y + translation.y), scaling.value);
                shiftX.track(p.x); shiftY.track(p.y);
            }
            onEnded: {
                const p = root.held(Qt.point(from.x + predictedEndTranslation.x, from.y + predictedEndTranslation.y), scaling.value);
                shiftX.animateTo(p.x, velocity.x); shiftY.animateTo(p.y, velocity.y);
            }
        }
        SMagnifyGesture {
            id: magnify
            property real from: 1
            property point at
            onStarted: {
                from = scaling.value;
                at = Qt.point((startAnchor.x - 0.5) * width, (startAnchor.y - 0.5) * height);
            }
            onChanged: root.zoomTo(Math.max(0.7, Math.min(root.most * 1.15, from * magnification)), at, false)
            onEnded: root.zoomTo(Math.max(1, Math.min(root.most, scaling.value)), at, true)
        }
        SRotateGesture {
            id: twist
            property real from: 0
            onStarted: from = tilt.value
            onChanged: tilt.track(from + twist.angle)
            onEnded: tilt.target = Math.round(tilt.value / 90) * 90 // Pictures lie straight
        }
        WheelHandler {
            acceptedModifiers: Qt.NoModifier
            enabled: root.zoomed
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            target: null
            onWheel: event => {
                const d = event.pixelDelta.x || event.pixelDelta.y ? event.pixelDelta : Qt.point(event.angleDelta.x / 2, event.angleDelta.y / 2);
                root.pan(d.x, d.y);
            }
        }
        TapHandler {
            onDoubleTapped: point => root.zoomTo(root.zoom > 1.01 ? 1 : root.fit < 0.99 ? 1 / root.fit : 2, Qt.point(point.position.x - view.width / 2, point.position.y - view.height / 2), true)
        }
        SContentUnavailable {
            anchors.fill: parent
            visible: picture.status === Image.Error
            icon: "broken_image"
            title: Translation.tr("This picture can't be shown")
            description: root.path
        }
        Loader {
            anchors.centerIn: parent
            active: picture.status === Image.Loading && late.done
            sourceComponent: SProgressView { progressViewStyle: "circular" }
            Timer { id: late; property bool done: false; interval: 400; running: true; onTriggered: done = true } // A quick one needs no spinner
        }
    }

    SToolbar {
        id: bar
        width: parent.width
        leadingInset: 18
        backgroundVisible: true // Over a picture the title could not be read
        title: root.shown?.own ? Translation.tr("Screenshot") : FileUtils.fileNameForPath(root.path)
        subtitle: !root.ready ? "" : `${root.pixels.width} × ${root.pixels.height} · ${Math.round(root.fit * scaling.target * 100)} %`
        SToolbarItem { icon: "zoom_out"; text: Translation.tr("Magnify the image less"); group: "zoom"; enabled: root.ready && scaling.target > 1.001; onTriggered: root.step(1 / 1.5) }
        SToolbarItem { icon: "fit_screen"; text: Translation.tr("Fit to window"); group: "zoom"; enabled: root.ready && scaling.target > 1.001; onTriggered: root.zoomTo(1, Qt.point(0, 0), true) }
        SToolbarItem { icon: "zoom_in"; text: Translation.tr("Magnify the image"); group: "zoom"; enabled: root.ready && scaling.target < root.most - 0.001; onTriggered: root.step(1.5) }
        SToolbarSpacer {}
        SToolbarItem { icon: "rotate_left"; text: Translation.tr("Rotate left"); group: "turn"; enabled: root.ready; onTriggered: root.rotate(-90) }
        SToolbarItem { icon: "rotate_right"; text: Translation.tr("Rotate right"); group: "turn"; enabled: root.ready; onTriggered: root.rotate(90) }
        SToolbarSpacer {}
        SToolbarItem { icon: root.noteIcon === "content_copy" ? "check" : "content_copy"; text: Translation.tr("Copy"); group: "file"; enabled: root.ready; onTriggered: root.act("copy") }
        SToolbarItem { icon: "save"; text: Translation.tr("Save"); group: "file"; hidden: !root.shown?.own; enabled: root.ready && root.shown?.kept === true; onTriggered: root.act("save") }
        SToolbarItem { icon: "edit"; text: Translation.tr("Edit"); group: "file"; enabled: root.ready; onTriggered: root.act("edit") }
        SToolbarItem { icon: "delete"; text: Translation.tr("Delete"); placement: "destructiveAction"; hidden: !root.shown?.own; onTriggered: QuickLook.remove(false) }
        SToolbarItem { icon: "close"; text: Translation.tr("Close"); placement: "confirmationAction"; prominent: false; onTriggered: root.closed() }
    }

    Rectangle { // What came of an action
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 20 }
        width: said.width + 32; height: said.height + 18
        radius: height / 2
        color: Theme.raisedBg
        border.width: 1
        border.color: Theme.controlBorder
        visible: opacity > 0
        opacity: root.note ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.duration(140) } }
        SText {
            id: said
            property string kept // Stays readable while it fades
            anchors.centerIn: parent
            width: Math.min(implicitWidth, view.width - 80)
            elide: Text.ElideMiddle
            text: root.note || kept
            onTextChanged: if (root.note) kept = root.note
            Accessible.role: Accessible.AlertMessage
            Accessible.name: text
        }
    }
    Timer { id: quiet; interval: 2400; onTriggered: { root.note = ""; root.noteIcon = ""; } }

    Connections {
        target: QuickLook
        function onFinished(action: string, ok: bool, text: string): void {
            if (action === "trash" && !ok) question.isPresented = true;
            else if (action === "trash" || action === "drop") ok ? root.erased() : root.say(Translation.tr("Couldn't delete the file"), "");
            else if (action === "copy") root.say(ok ? Translation.tr("Copied") : Translation.tr("Couldn't copy the picture"), ok ? "content_copy" : "");
            else if (action === "save") root.say(ok ? Translation.tr("Saved to %1").arg(text) : Translation.tr("Couldn't save the picture"), "");
            else if (action === "edit") ok ? root.closed() : root.say(Translation.tr("The editor didn't open. Choose another one in Settings → Screenshots"), "");
        }
    }
    SAlert {
        id: question
        opaque: true
        title: Translation.tr("Delete this screenshot forever?")
        message: Translation.tr("It can't be moved to the trash")
        actions: [
            { text: Translation.tr("Cancel"), role: "cancel" },
            { text: Translation.tr("Delete"), role: "destructive", action: () => QuickLook.remove(true) }
        ]
    }
}
