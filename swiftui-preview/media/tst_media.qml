import QtQuick
import QtQuick.Effects
import QtTest
import "../kit"

/** Scenes for the clips in the README. ../media.sh plays them on a hidden display and records them. */
TestCase {
    id: tc
    name: "Media"; when: windowShown; width: 640; height: 440; visible: true
    readonly property real pace: 2 // Played slower and sped up in the clip: a software renderer keeps up
    property Item scene: null

    component Backdrop: Item { // Stripes and circles show how the glass bends
        id: back
        property var tones: [Theme.indigo, Theme.pink, Theme.orange]
        anchors.fill: parent
        clip: true
        Rectangle { anchors.fill: parent; gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: back.tones[0] } GradientStop { position: 0.55; color: back.tones[1] } GradientStop { position: 1; color: back.tones[2] } } }
        Repeater { model: 5; Rectangle { required property int index; readonly property real d: 150 + index * 40; x: back.width * (0.04 + index * 0.21) - d / 3; y: index % 2 ? back.height * 0.55 : -d * 0.2; width: d; height: d; radius: d / 2; color: Qt.lighter(back.tones[index % 3], 1.3); opacity: 0.5 } }
        Repeater { model: 14; Rectangle { required property int index; x: index * 54; y: -60; width: 9; height: back.height + 120; rotation: 18; color: "#ffffff"; opacity: 0.15 } }
    }

    Component {
        id: drops
        Item {
            property alias first: a
            Backdrop { id: b1 }
            SGlassContainer {
                anchors.fill: parent; backdrop: b1; spacing: 28
                SGlassShape { id: a; draggable: true; interactive: true; x: 60; y: 150; width: 140; height: 140; label: "1"; SIcon { anchors.centerIn: parent; name: "water_drop"; size: 54; filled: true } }
                SGlassShape { draggable: true; interactive: true; x: 380; y: 160; width: 190; height: 120; label: "2"; SIcon { anchors.centerIn: parent; name: "sunny"; size: 50; filled: true } }
            }
        }
    }
    Component {
        id: segment
        Item {
            property alias picker: p
            property alias slider: s
            property alias toggle: t
            Backdrop { id: b2; tones: [Theme.teal, Theme.blue, Theme.purple] }
            Column {
                anchors.centerIn: parent; scale: 1.5; spacing: 30
                SPicker { id: p; anchors.horizontalCenter: parent.horizontalCenter; options: ["Day", "Week", "Month"]; selection: "Day"; pickerStyle: "segmented"; design: "glass"; backdrop: b2; controlSize: "extraLarge" }
                SSlider { id: s; width: 300; label: "Volume"; value: 0.25; design: "glass"; backdrop: b2; controlSize: "extraLarge" }
                SToggle { id: t; anchors.horizontalCenter: parent.horizontalCenter; label: "Mode"; toggleStyle: "switch"; design: "glass"; backdrop: b2; controlSize: "extraLarge"; tint: Theme.green }
            }
        }
    }
    Component {
        id: menu
        Item {
            property alias button: m
            Backdrop { id: b3; tones: [Theme.blue, Theme.mint, Theme.green] }
            SMenuButton { id: m; x: 60; y: 40; text: "Document"; icon: "description"; controlSize: "extraLarge"; buttonStyle: "glass"; backdrop: b3
                items: [{ text: "New", icon: "note_add" }, { text: "Open…", icon: "folder_open" }, "-", { text: "Duplicate", icon: "content_copy" }, { text: "Share", icon: "ios_share" }, "-", { text: "Delete", icon: "delete", role: "destructive" }] }
        }
    }
    Component {
        id: quick
        Item {
            property alias button: q
            Backdrop { id: b4; tones: [Theme.purple, Theme.pink, Theme.orange] }
            SQuickActions { id: q; x: 280; y: 330; size: 80; under: b4
                items: [["photo_camera", "Photo"], ["mic", "Record"], ["edit_note", "Note"], ["timer", "Timer"], ["qr_code_scanner", "Scan"]].map(a => ({ icon: a[0], text: a[1] })) }
        }
    }
    Component {
        id: genie
        Item {
            property alias effect: g
            Backdrop { tones: [Theme.indigo, Theme.blue, Theme.teal] }
            Rectangle {
                id: win
                x: 90; y: 26; width: 420; height: 262; radius: 16; color: Theme.raisedBg
                Row { x: 16; y: 15; spacing: 9; Repeater { model: [Theme.red, Theme.yellow, Theme.green]; Rectangle { required property color modelData; width: 15; height: 15; radius: 8; color: modelData } } }
                Rectangle { y: 44; width: parent.width; height: 1; color: Theme.separator }
                Column { x: 22; y: 64; spacing: 15
                    Repeater { model: [340, 260, 310]; Rectangle { required property int modelData; width: modelData; height: 15; radius: 8; color: Theme.fill } }
                    Row { spacing: 14; Repeater { model: [Theme.teal, Theme.orange, Theme.purple]; Rectangle { required property color modelData; width: 80; height: 64; radius: 12; color: modelData } } } }
            }
            Rectangle {
                id: shelf
                x: 210; y: 344; width: 220; height: 80; radius: 24; color: "#66ffffff"
                Row { x: 14; y: 10; spacing: 6
                    Repeater { id: tiles; model: [["folder", Theme.blue], ["mail", Theme.teal], ["edit_note", Theme.orange]]
                        Rectangle { required property var modelData; width: 60; height: 60; radius: 15; color: modelData[1]; SIcon { anchors.centerIn: parent; name: parent.modelData[0]; filled: true; size: 36; color: "white" } } } }
            }
            SGenie { id: g; anchors.fill: parent; window: win; tile: tiles.count > 2 ? tiles.itemAt(2) : null }
        }
    }
    Component {
        id: press
        Item {
            property alias middle: mid
            Backdrop { id: b6; tones: [Theme.orange, Theme.pink, Theme.indigo] }
            Row {
                anchors.centerIn: parent; spacing: 8; scale: 1.7
                SButton { icon: "chevron_left"; label: "Back"; buttonStyle: "glass"; borderShape: "circle"; controlSize: "extraLarge"; backdrop: b6 }
                SButton { id: mid; text: "Save"; buttonStyle: "glassProminent"; borderShape: "capsule"; controlSize: "extraLarge"; backdrop: b6 }
                SButton { icon: "favorite"; label: "Like"; buttonStyle: "glass"; borderShape: "circle"; controlSize: "extraLarge"; backdrop: b6 }
                SButton { icon: "ios_share"; label: "Share"; buttonStyle: "glass"; borderShape: "circle"; controlSize: "extraLarge"; backdrop: b6 }
            }
        }
    }

    Rectangle { id: dot; property bool down: false; z: 1e6; width: 26; height: 26; radius: 13; x: at.x - 13; y: at.y - 13; property point at: Qt.point(600, 410); color: down ? "#e6ffffff" : "#80ffffff"; border { width: 2; color: "#66000000" } scale: down ? 0.8 : 1 }

    // One pointer for the scene and for the dot that shows it
    function rest(ms: real): void { wait(ms * pace); }
    function glide(x: real, y: real, ms: real): void {
        const from = Qt.point(dot.at.x, dot.at.y), start = Date.now();
        for (let k = 0; k < 1;) {
            k = Math.min(1, (Date.now() - start) / (ms * pace));
            const e = k * k * (3 - 2 * k);
            dot.at = Qt.point(from.x + (x - from.x) * e, from.y + (y - from.y) * e);
            mouseMove(tc, dot.at.x, dot.at.y, -1, dot.down ? Qt.LeftButton : Qt.NoButton);
            wait(8);
        }
    }
    function hold(): void { dot.down = true; mousePress(tc, dot.at.x, dot.at.y); }
    function free(): void { dot.down = false; mouseRelease(tc, dot.at.x, dot.at.y); }
    function tap(): void { hold(); rest(90); free(); }
    function centre(item: Item): point { return item.mapToItem(tc, item.width / 2, item.height / 2); }
    function play(part: Component, act: var): void {
        Theme.dark = false; Theme.slow = pace; Theme.windowActive = true;
        dot.at = Qt.point(600, 410);
        scene = part.createObject(tc, { width: tc.width, height: tc.height });
        wait(900);
        console.log("RECORD"); wait(500);
        act(scene);
        console.log("STOP"); wait(600);
        scene.destroy();
    }

    function test_drops() { play(drops, s => {
        glide(130, 220, 350); hold(); glide(300, 220, 700); rest(250); glide(250, 120, 400); glide(130, 220, 450); free(); rest(900); glide(600, 410, 350); }); }
    function test_segment() { play(segment, s => {
        const p = s.picker, at = i => p.mapToItem(tc, p.width * (i + 0.5) / 3, p.height / 2), k = v => s.slider.mapToItem(tc, 14 + (s.slider.width - 28) * v, s.slider.height / 2);
        let q = at(0); glide(q.x, q.y, 350); hold(); q = at(2); glide(q.x, q.y, 700); free(); rest(350);
        q = k(0.25); glide(q.x, q.y, 300); hold(); q = k(0.85); glide(q.x, q.y, 600); q = k(0.25); glide(q.x, q.y, 500); free(); rest(150);
        q = centre(s.toggle); glide(q.x, q.y, 250); tap(); rest(700); tap();
        q = at(0); glide(q.x, q.y, 300); tap(); rest(500); glide(600, 410, 300); }); }
    function test_menu() { play(menu, s => {
        const c = centre(s.button); glide(c.x, c.y, 400); tap(); rest(650);
        glide(c.x, c.y + 70, 250); glide(c.x, c.y + 230, 800); glide(c.x, c.y + 110, 400); rest(100);
        glide(600, 410, 350); tap(); rest(700); }); }
    function test_quick() { play(quick, s => {
        const c = centre(s.button); glide(c.x, c.y, 350); tap(); rest(700);
        for (const i of [0, 2, 4]) { const p = s.button.mapToItem(tc, s.button.slots[i].x, s.button.slots[i].y); glide(p.x, p.y, 380); rest(120); }
        glide(600, 410, 300); tap(); rest(800); }); }
    function test_genie() { play(genie, s => {
        glide(122, 49, 500); tap(); s.effect.minimized = true; rest(1000);
        glide(396, 384, 400); tap(); s.effect.minimized = false; rest(1000); glide(600, 410, 300); }); }
    function test_press() { play(press, s => {
        const c = centre(s.middle); glide(c.x, c.y, 350); hold(); rest(250); glide(c.x + 110, c.y + 10, 500); rest(200); glide(c.x - 110, c.y - 30, 600); glide(c.x, c.y, 250); free(); rest(700); glide(600, 410, 300); }); }
}
