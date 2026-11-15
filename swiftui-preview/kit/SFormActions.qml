import QtQuick

/** The bottom of a form. While something is missing, the button is off and the line beside it says what; a click goes there */
Item {
    id: root
    property Item form
    property string text: Theme.tr("Зберегти")
    property string cancelText
    property string intent: "create" // The filled button has its color already; this is for the other styles
    property alias buttonStyle: main.buttonStyle
    property string done // Shown after a success
    readonly property alias button: main
    signal cancelled
    width: parent?.width ?? 400
    readonly property bool narrow: width < 380 || status.implicitWidth + buttons.width + 24 > width * 1.6
    implicitHeight: narrow ? buttons.height + status.implicitHeight + 8 : Math.max(buttons.height, status.implicitHeight)
    SControl {
        id: status
        readonly property bool useful: !(root.form?.isValid ?? true)
        visible: line.text !== ""
        focusable: useful
        width: root.narrow ? parent.width : parent.width - buttons.width - 16
        height: implicitHeight
        implicitWidth: line.implicitWidth + 22
        implicitHeight: Math.max(18, line.implicitHeight)
        anchors.verticalCenter: root.narrow ? undefined : parent.verticalCenter
        label: line.text
        cursorShape: useful ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: if (useful) root.form.reveal()
        SFocusRing { shown: status.focusVisible; targetRadius: 4 }
        SIcon {
            id: sign
            readonly property bool ok: !status.useful
            readonly property SShake yes: SShake { target: sign; strength: 3 }
            onOkChanged: if (ok) yes.settle() // Everything is there
            anchors.verticalCenter: parent.verticalCenter; name: status.useful ? "info" : "check_circle"; filled: !status.useful; size: 16; color: status.useful ? Theme.label2 : Theme.success
        }
        SText {
            id: line
            x: 22
            width: parent.width - 22
            anchors.verticalCenter: parent.verticalCenter
            text: status.useful ? Theme.tr("Ще потрібно: %1").arg(root.form.missing.join(", ").toLocaleLowerCase()) : root.done
            style: "callout"; level: "secondary"; wrapMode: Text.WordWrap
            font.underline: status.useful && status.hovered
        }
    }
    Row {
        id: buttons
        anchors { right: parent.right; bottom: parent.bottom }
        spacing: 8
        SButton { visible: root.cancelText !== ""; text: root.cancelText; buttonRole: "cancel"; onTriggered: root.cancelled() }
        SButton { id: main; intent: root.intent; text: root.text; buttonStyle: "borderedProminent"; enabled: (root.form?.isValid ?? true); working: (root.form?.working ?? false); onTriggered: root.form.submit() }
    }
}
