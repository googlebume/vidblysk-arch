import QtQuick

/**
 * .alert(_:isPresented:actions:message:). actions: [{ text, role: "destructive" | "cancel", isDefault, enabled, intent, keepsOpen, action: () => … }]. `intent`: the color of a press, see SControl.
 * It flows out of `source`, if there is one, as a drop of glass and back into it. Return presses the default button, or the one Tab has gone to, Escape the cancel one. Without actions there is one button OK.
 */
SSheetPresenter {
    id: root
    property string title
    property string message
    property var actions: []
    property string dialogIcon: "" // Symbol; empty: the icon of the app
    property color dialogIconColor: Theme.accent
    property string severity: "automatic" // .dialogSeverity: automatic, standard, critical
    property string suppressionTitle: "" // .dialogSuppressionToggle
    property alias isSuppressed: check.isOn
    property string fieldPrompt: "" // A TextField inside of the alert
    property bool fieldSecure: false
    property alias fieldText: field.text
    property string details: "" // Hidden under "Подробиці"
    property bool showsDetails: false
    property bool stacked: false // One button under another
    property bool titleVisible: true
    property bool showsIcon: true
    property real cardWidth: 280
    property Component accessory: null // Own content between the message and the buttons, as wide as they are
    signal triggered(int index)

    readonly property var buttons: {
        const list = (actions.length ? actions : [{ text: "OK" }]).map((a, i) => Object.assign({ index: i, role: "", enabled: true }, a));
        // The first button without a role is the default one. A cancel button never is, a destructive one only when asked
        let main = list.findIndex(a => a.isDefault === true);
        if (main < 0) main = list.findIndex(a => a.role === "" && a.isDefault !== false);
        return list.map((a, i) => Object.assign(a, { main: i === main }));
    }
    readonly property bool inRow: !stacked && buttons.length === 2 && Math.max(...buttons.map(b => meter.advance(b.text))) + 34 < (cardWidth - pad * 2 - 8) / 2
    readonly property var ordered: { // In a row the default one is last, in a stack it is first and cancel is last
        const rank = b => b.role === "cancel" ? 2 : b.main ? 0 : 1;
        const list = buttons.slice().sort((a, b) => rank(a) - rank(b) || a.index - b.index);
        return inRow ? list.reverse() : list;
    }
    readonly property real pad: 18
    // The keyboard is on a button, with a ring: Return presses that one, not the default one
    readonly property bool chosen: { const f = Window.activeFocusItem; return f !== null && f?.buttonRole !== undefined && f.focusVisible === true; }
    readonly property bool critical: severity === "critical"

    function run(button: var): void {
        if (!button || button.enabled === false || !isPresented) return;
        if (!button.keepsOpen) dismiss(); // keepsOpen: the owner checks the answer and calls dismiss()
        triggered(button.index);
        if (button.action) button.action();
    }
    function pressDefault(): void { run(buttons.find(b => b.main)); }
    function pressCancel(): void {
        const cancel = buttons.find(b => b.role === "cancel") ?? (buttons.length === 1 ? buttons[0] : null);
        if (cancel) run(cancel); else nudge.animateTo(0, 520); // The question needs an answer
    }
    label: title
    closesOnEscape: false
    response: 0.32
    dampingFraction: 0.78
    holds: morph.active
    initialFocus: fieldPrompt !== "" ? field : null
    onPresented: { showsDetails = false; if (fieldPrompt !== "") field.selectAll(); }
    Keys.priority: Keys.BeforeItem
    Keys.onEscapePressed: pressCancel()
    Shortcut { sequences: ["Return", "Enter"]; enabled: root.isPresented && !root.covered && !root.chosen && root.buttons.some(b => b.main); onActivated: root.pressDefault() }
    FontMetrics { id: meter; font.family: Theme.fontFamily; font.pixelSize: Theme.metrics("large").font; font.weight: 600; function advance(t: string): real { return advanceWidth(t); } }
    SSheetMotion { id: nudge; response: 0.22; dampingFraction: 0.35 }

    SGlassMorph { // Flows out of `source`, or grows in its place
        id: morph
        anchors.fill: parent
        shown: root.isPresented && root.parent !== null && card.height > 60
        source: root.source
        panel: Qt.rect(card.x, card.y, card.width, card.height)
        radius: Theme.radius.sheet + 4
        backdrop: root.overOther ? null : Theme.backdrop
        opaque: root.dense
        response: 0.4; dampingFraction: 0.8
    }
    Item {
        id: card
        readonly property real liquidWall: morph.radius // See SLiquid
        width: Math.min(root.cardWidth * Math.max(1, Math.min(1.5, Theme.textScale)), root.width - 32)
        height: Math.min(content.implicitHeight + root.pad * 2, root.height - 24)
        x: (root.width - width) / 2 + nudge.value
        y: (root.height - height) * 0.42
        opacity: morph.contentOpacity
        transform: morph.contentTransform
        Behavior on height { enabled: root.isPresented && root.reveal > 0.9 && !Theme.reduceMotion; SSpring { response: 0.3 } }
        Flickable {
            anchors.fill: parent
            contentHeight: content.implicitHeight + root.pad * 2
            interactive: contentHeight > height + 1
            clip: interactive
            Column {
                id: content
                x: root.pad; y: root.pad
                width: card.width - root.pad * 2
                spacing: 6
                Item {
                    visible: root.showsIcon
                    width: 52; height: 52
                    Rectangle {
                        width: 48; height: 48; radius: 12
                        visible: !root.critical
                        color: root.dialogIcon ? Qt.alpha(root.dialogIconColor, 0.2) : Theme.accent
                        SIcon { anchors.centerIn: parent; name: root.dialogIcon || "layers"; size: 28; filled: true; color: root.dialogIcon ? root.dialogIconColor : Theme.accentInk }
                    }
                    SIcon { visible: root.critical; name: "warning"; size: 50; filled: true; color: Theme.yellow
                        Rectangle { // The icon moves into the corner of the sign
                            x: 30; y: 28; width: 22; height: 22; radius: 6; color: root.dialogIcon ? root.dialogIconColor : Theme.accent
                            SIcon { anchors.centerIn: parent; name: root.dialogIcon || "layers"; size: 14; filled: true; color: Theme.onColor(parent.color) }
                        }
                    }
                }
                SText { visible: root.titleVisible && text !== ""; text: root.title; style: "headline"; width: parent.width; wrapMode: Text.Wrap; topPadding: root.showsIcon ? 4 : 0 }
                SText { visible: text !== ""; text: root.message; style: "callout"; width: parent.width; wrapMode: Text.Wrap; color: Theme.label2; lineHeight: 1.1 }
                Loader { active: root.accessory !== null; visible: active; width: parent.width; sourceComponent: root.accessory }
                SAlertField { id: field; visible: root.fieldPrompt !== ""; prompt: root.fieldPrompt; secure: root.fieldSecure; width: parent.width }
                Column {
                    visible: root.details !== ""
                    width: parent.width
                    spacing: 4
                    SButton { text: Theme.tr("Подробиці"); icon: root.showsDetails ? "keyboard_arrow_down" : "chevron_right"; buttonStyle: "borderless"; controlSize: "small"; onTriggered: root.showsDetails = !root.showsDetails }
                    Rectangle {
                        visible: root.showsDetails
                        width: parent.width; height: detailText.implicitHeight + 16; radius: Theme.radius.control
                        color: Theme.fill2
                        SText { id: detailText; x: 8; y: 8; width: parent.width - 16; text: root.details; style: "subheadline"; level: "secondary"; wrapMode: Text.Wrap; font.family: Theme.monoFamily }
                    }
                }
                SAlertCheck { id: check; visible: root.suppressionTitle !== ""; text: root.suppressionTitle; width: Math.min(implicitWidth, parent.width) }
                Item { width: 1; height: 4 }
                Grid {
                    id: grid
                    columns: root.inRow ? 2 : 1
                    spacing: 8
                    Repeater {
                        model: root.ordered
                        SButton {
                            required property var modelData
                            width: root.inRow ? (content.width - 8) / 2 : content.width
                            text: modelData.text
                            icon: modelData.icon ?? ""
                            controlSize: "large"
                            borderShape: "capsule"
                            buttonRole: modelData.role
                            intent: Theme.intentOfItem(modelData)
                            isDefault: modelData.main
                            enabled: modelData.enabled
                            onTriggered: root.run(modelData)
                        }
                    }
                }
            }
        }
    }
}
