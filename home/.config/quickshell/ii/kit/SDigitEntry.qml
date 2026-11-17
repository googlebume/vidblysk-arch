import QtQuick

/** TVDigitEntryViewController and .textContentType(.oneTimeCode): a cell for each digit. Typing, paste, Backspace, arrows. */
Item {
    id: root
    property string title
    property string prompt
    property string code: ""
    property int numberOfDigits: 6
    property int group: 3 // A gap after so many cells, 0: none
    property bool isSecure: false
    property bool invalid: false // Cleared by the next digit
    property bool working: false
    property bool verified: false
    property real cellWidth: Math.round(38 * Math.max(1, Theme.textScale * 0.9))
    readonly property alias input: input
    signal completed(string code)

    function clear(): void { input.text = ""; code = ""; }
    function take(t: string): void { // Digits of a pasted text: "123 456" works too
        const digits = t.replace(/\D/g, "").slice(0, numberOfDigits);
        if (digits) { input.text = digits; input.cursorPosition = digits.length; changed(); }
    }
    function changed(): void {
        invalid = false;
        code = input.text;
        if (code.length === numberOfDigits) completed(code);
    }
    onInvalidChanged: if (invalid) no.start()
    SShake { id: no; target: cells }
    onCodeChanged: if (input.text !== code) input.text = code

    opacity: enabled || (parent && !parent.enabled) ? 1 : Theme.disabledOpacity
    implicitWidth: column.implicitWidth
    implicitHeight: column.implicitHeight
    Column {
        id: column
        spacing: 8
        SText { visible: root.title !== ""; text: root.title; style: "headline" }
        SText { visible: root.prompt !== ""; text: root.prompt; level: "secondary"; style: "callout" }
        Item {
            implicitWidth: cells.width + 26
            implicitHeight: cells.height
            Row {
                id: cells
                spacing: 6
                Repeater {
                    model: root.numberOfDigits
                    Item {
                        id: cell
                        required property int index
                        readonly property bool filled: index < input.text.length
                        readonly property bool active: input.activeFocus && !root.working && (index === input.cursorPosition || (index === root.numberOfDigits - 1 && input.cursorPosition === root.numberOfDigits))
                        width: root.cellWidth + (root.group && (index + 1) % root.group === 0 && index < root.numberOfDigits - 1 ? 10 : 0)
                        height: Math.round(root.cellWidth * 1.2)
                        // A right code: one soft bump runs along the cells. A digit pushes its cell a little
                        SShake { id: yes; target: box; strength: root.verified ? 1.5 : 0.7 }
                        Timer { id: turn; interval: cell.index * 45 * Theme.slow; onTriggered: yes.settle() }
                        Connections { target: root; function onVerifiedChanged() { if (root.verified) turn.restart(); else turn.stop(); } }
                        onFilledChanged: if (filled) yes.settle()
                        Rectangle {
                            id: box
                            width: root.cellWidth; height: parent.height
                            radius: Theme.radius.control
                            color: Theme.controlBg
                            border.width: root.invalid || root.verified ? 2 : 1
                            border.color: root.invalid ? Theme.destructive : root.verified ? Theme.success : Theme.controlBorder
                            Behavior on border.color { SFade {} }
                            SFocusRing { shown: cell.active; gap: -2 }
                            SText {
                                anchors.centerIn: parent
                                text: !cell.filled ? "" : root.isSecure ? "•" : input.text[cell.index]
                                style: "title"; font.weight: 500; font.features: ({ tnum: 1 })
                                scale: cell.filled || Theme.reduceMotion ? 1 : 0.5
                                Behavior on scale { SSpring { response: 0.3; dampingFraction: 0.5; epsilon: 0.001 } }
                            }
                            Rectangle { // Caret
                                anchors.centerIn: parent
                                visible: cell.active && !cell.filled && blink.lit
                                width: 2; height: parent.height * 0.45; radius: 1
                                color: Theme.accent
                            }
                        }
                    }
                }
            }
            SSpinner { anchors { verticalCenter: parent.verticalCenter; right: parent.right } visible: root.working; size: 16 }
            SIcon { anchors { verticalCenter: parent.verticalCenter; right: parent.right } visible: !root.working && (root.verified || root.invalid); name: root.verified ? "check_circle" : "error"; filled: true; size: 18; color: root.verified ? Theme.success : Theme.destructive
                scale: visible || Theme.reduceMotion ? 1 : 0.3
                Behavior on scale { SSpring { response: 0.36; dampingFraction: 0.5; epsilon: 0.001 } }
            }
            TextInput { // Real input under the cells: input methods and screen readers work with it
                id: input
                width: cells.width; height: cells.height
                opacity: 0
                activeFocusOnTab: root.enabled
                readOnly: root.working
                maximumLength: root.numberOfDigits
                validator: RegularExpressionValidator { regularExpression: /[0-9]*/ }
                inputMethodHints: Qt.ImhDigitsOnly | Qt.ImhNoPredictiveText
                echoMode: root.isSecure ? TextInput.Password : TextInput.Normal
                selectByMouse: false
                onTextEdited: root.changed()
                Keys.onPressed: event => {
                    if (!root.working && event.matches(StandardKey.Paste)) { clipboard.clear(); clipboard.paste(); root.take(clipboard.text); event.accepted = true; }
                    else if (!root.working && /^[0-9]$/.test(event.text) && cursorPosition < text.length) remove(cursorPosition, cursorPosition + 1); // Type over
                }
                Accessible.role: Accessible.EditableText
                Accessible.name: root.title || Theme.tr("Код")
                Accessible.passwordEdit: root.isSecure
                Accessible.description: root.invalid ? Theme.tr("Неправильний код") : root.verified ? Theme.tr("Код прийнято") : Theme.tr("Введено %1 з %2").arg(text.length).arg(root.numberOfDigits)
            }
            MouseArea {
                anchors.fill: cells
                cursorShape: Qt.IBeamCursor
                onPressed: event => {
                    input.forceActiveFocus(Qt.MouseFocusReason);
                    let i = 0;
                    for (const c of cells.children) if (c.index !== undefined && event.x > c.x + root.cellWidth) i = c.index + 1;
                    input.cursorPosition = Math.min(i, input.text.length);
                }
            }
        }
    }
    TextEdit { id: clipboard; visible: false; textFormat: TextEdit.PlainText }
    Timer { id: blink; property bool lit: true; interval: 530; repeat: true; running: input.activeFocus && root.visible && !root.working && input.text.length < root.numberOfDigits; onTriggered: lit = !lit; onRunningChanged: lit = true }
    SForbiddenArea {}
}
