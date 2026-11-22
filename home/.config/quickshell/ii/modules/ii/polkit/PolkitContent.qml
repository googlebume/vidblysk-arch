import QtQuick
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.kit

/** Asks for the password in the look of SAlert. Unlike SAlert it stays until the answer is checked. */
FocusScope {
    id: root
    readonly property bool usePasswordChars: !PolkitService.flow?.responseVisible ?? true
    readonly property bool checking: attempted && !PolkitService.interactionAvailable
    property bool attempted: false
    readonly property real pad: 18

    function submit(): void {
        if (!PolkitService.interactionAvailable || !PolkitService.flow) return;
        field.error = "";
        attempted = true;
        PolkitService.submit(field.text);
    }
    function ask(): void {
        field.text = "";
        field.forceActiveFocus();
    }
    Component.onCompleted: {
        shown = true;
        ask();
    }
    Connections {
        target: PolkitService
        function onInteractionAvailableChanged() {
            if (!PolkitService.interactionAvailable) return;
            root.ask();
            if (!root.attempted) return;
            root.attempted = false;
            field.error = root.usePasswordChars ? Translation.tr("Incorrect password") : Translation.tr("Try again");
            no.start();
        }
    }
    Keys.onEscapePressed: PolkitService.cancel()

    property bool shown: false
    Rectangle {
        anchors.fill: parent
        color: Appearance.colors.colScrim
        opacity: root.shown ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.duration(160) } }
        MouseArea { // Nothing below may be pressed while the question is open
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            hoverEnabled: true
            onPressed: field.forceActiveFocus()
        }
    }

    SShake { id: no; target: shaken }
    Item {
        id: shaken // The glass and what lies on it
        anchors.fill: parent
        PanelFlow {
            id: flow
            target: card
            kind: "dialog"
            shown: root.shown
            radius: body.radius
            color: body.glass
            edge: "middle"
            depth: Appearance.sizes.elevationMargin / 2 // Hyprland blurs under a wide shadow on the scrim
        }
        Item {
            id: card
            width: Math.min(320 * Math.max(1, Math.min(1.5, Theme.textScale)), root.width - 32)
            height: content.implicitHeight + root.pad * 2
            x: Math.round((root.width - width) / 2)
            y: Math.round((root.height - height) * 0.42)
            opacity: flow.on ? flow.contentOpacity : root.shown ? 1 : 0
            transform: flow.contentTransform
            scale: root.shown || flow.on || Theme.reduceMotion ? 1 : 0.94
            Behavior on opacity { enabled: !flow.on; NumberAnimation { duration: Theme.duration(160) } }
            Behavior on scale { enabled: !flow.on; SSpring { response: 0.32; dampingFraction: 0.78; epsilon: 0.001 } }
            Accessible.role: Accessible.Dialog
            Accessible.name: title.text

            StyledRectangularShadow { target: body; visible: !flow.on }
            Rectangle {
                id: body
                anchors.fill: parent
                radius: Theme.radius.sheet + 4
                readonly property color glass: Qt.alpha(Appearance.m3colors.m3surfaceContainerHigh, Theme.glassFillThick) // Like the menus and dialogs of the kit
                color: flow.on ? "transparent" : glass
                border.width: flow.on ? 0 : 1
                border.color: Theme.increaseContrast ? Theme.label2 : Appearance.colors.colLayer0Border
                GlassRim {}
            }
            Column {
                id: content
                x: root.pad
                y: root.pad
                width: parent.width - root.pad * 2
                spacing: 6

                Rectangle {
                    width: 48
                    height: 48
                    radius: Theme.radius.card
                    color: Qt.alpha(Theme.accent, 0.2)
                    SIcon { anchors.centerIn: parent; name: "lock"; filled: true; size: 28; color: Theme.accent }
                }
                SText {
                    id: title
                    width: parent.width
                    topPadding: 4
                    style: "headline"
                    wrapMode: Text.Wrap
                    text: Translation.tr("Confirm your identity")
                }
                SText {
                    width: parent.width
                    visible: text !== ""
                    style: "callout"
                    level: "secondary"
                    wrapMode: Text.Wrap
                    maximumLineCount: 8
                    elide: Text.ElideRight
                    text: PolkitService.cleanMessage
                }
                Item { width: 1; height: 2 }
                SSecureField {
                    id: field
                    width: parent.width
                    controlSize: "large"
                    title: PolkitService.cleanPrompt
                    echoMode: root.usePasswordChars && !revealed ? TextInput.Password : TextInput.Normal
                    revealButton: root.usePasswordChars
                    readOnly: root.checking // Not disabled: the focus has to stay
                    working: root.checking
                    onEdited: error = ""
                    onSubmitted: root.submit()
                }
                Row {
                    spacing: 8
                    SButton {
                        width: (content.width - parent.spacing) / 2
                        controlSize: "large"
                        borderShape: "capsule"
                        buttonRole: "cancel"
                        text: Translation.tr("Cancel")
                        onTriggered: PolkitService.cancel()
                    }
                    SButton {
                        width: (content.width - parent.spacing) / 2
                        controlSize: "large"
                        borderShape: "capsule"
                        isDefault: true
                        working: root.checking
                        enabled: PolkitService.interactionAvailable || root.checking
                        text: Translation.tr("OK")
                        intent: "change"
                        onTriggered: root.submit()
                    }
                }
            }
        }
    }
}
