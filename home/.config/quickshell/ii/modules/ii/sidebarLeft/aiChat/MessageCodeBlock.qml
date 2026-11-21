pragma ComponentBehavior: Bound
import qs.kit
import qs.services
import qs.modules.common
import qs.modules.common.functions
import QtQuick
import QtQuick.Layouts
import Quickshell
import org.kde.syntaxhighlighting

/** A code block of a message: language, copy, save, numbers of lines. A command of the model is approved here. */
Rectangle {
    id: root
    readonly property string segmentType: "code"
    property bool editing: false
    property bool renderMarkdown: true
    property bool enableMouseSelection: false
    property var segmentContent: ({})
    property var segmentLang: "txt"
    property var messageData: {}
    property bool isCommandRequest: segmentLang === "command"
    property var displayLang: (isCommandRequest ? "bash" : segmentLang)

    Layout.fillWidth: true
    implicitHeight: column.implicitHeight
    radius: Theme.radius.control
    color: Theme.fill2
    border { width: Theme.increaseContrast ? 1 : 0; color: Theme.controlBorder }

    Column {
        id: column
        width: parent.width
        Item {
            width: parent.width
            height: 32
            SText {
                x: 10
                anchors.verticalCenter: parent.verticalCenter
                style: "subheadline"
                emphasized: true
                level: "secondary"
                text: root.displayLang ? Repository.definitionForName(root.displayLang).name : Translation.tr("text")
            }
            Row {
                anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
                CopyControlButton { value: root.segmentContent; toolTip: Translation.tr("Copy code") }
                AiMessageControlButton {
                    id: save
                    buttonIcon: activated ? "check" : "save"
                    toolTip: Translation.tr("Save to Downloads")
                    onTriggered: {
                        const target = `${FileUtils.trimFileProtocol(Directories.downloads)}/code.${root.segmentLang || "txt"}`;
                        Quickshell.execDetached(["bash", "-c", `echo '${StringUtils.shellSingleQuoteEscape(root.segmentContent)}' > '${StringUtils.shellSingleQuoteEscape(target)}'`]);
                        Quickshell.execDetached(["notify-send", Translation.tr("Code saved"), Translation.tr("Saved to %1").arg(target), "-a", Translation.tr("Shell")]);
                        activated = true;
                        back.restart();
                    }
                    Timer { id: back; interval: 1500; onTriggered: save.activated = false }
                }
            }
        }
        Rectangle { width: parent.width; height: 1; color: Theme.separator }
        Item {
            width: parent.width
            height: code.implicitHeight + 16
            Text {
                id: numbers
                x: 8
                y: 8
                width: Math.max(18, implicitWidth)
                horizontalAlignment: Text.AlignRight
                font: code.font
                color: Theme.label3
                text: Array.from({ length: code.lineCount }, (_, i) => i + 1).join("\n")
                Accessible.ignored: true
            }
            Flickable {
                id: scroller
                anchors { fill: parent; leftMargin: numbers.x + numbers.width + 10 }
                contentWidth: Math.max(width, code.implicitWidth + 10)
                clip: true
                flickableDirection: Flickable.HorizontalFlick
                boundsBehavior: Flickable.StopAtBounds
                TextEdit {
                    id: code
                    y: 8
                    readOnly: !root.editing
                    selectByMouse: root.enableMouseSelection || root.editing
                    renderType: Text.NativeRendering
                    font { family: Theme.monoFamily; pixelSize: Theme.textSize("callout"); hintingPreference: Font.PreferNoHinting } // Without hinting it is not bold
                    selectedTextColor: Theme.label
                    selectionColor: Theme.textSelection
                    color: root.messageData?.thinking ? Theme.label2 : Theme.label
                    text: root.segmentContent.replace(/\n$/, "")
                    onTextChanged: if (root.editing) root.segmentContent = text
                    onCursorRectangleChanged: { // The end of a long line comes into view
                        if (!activeFocus) return;
                        const at = cursorRectangle.x;
                        if (at < scroller.contentX) scroller.contentX = at;
                        else if (at > scroller.contentX + scroller.width - 10) scroller.contentX = at - scroller.width + 10;
                    }
                    Keys.onPressed: event => {
                        if (event.key !== Qt.Key_Tab) return;
                        insert(cursorPosition, "    ");
                        event.accepted = true;
                    }
                    SyntaxHighlighter {
                        textEdit: code
                        repository: Repository
                        definition: Repository.definitionForName(root.displayLang || "plaintext")
                        theme: Appearance.syntaxHighlightingTheme
                    }
                }
                Rectangle { // How far the long line is scrolled
                    visible: scroller.contentWidth > scroller.width + 1
                    x: scroller.contentX + scroller.visibleArea.xPosition * scroller.width
                    y: scroller.height - height - 2
                    width: scroller.visibleArea.widthRatio * scroller.width
                    height: 4
                    radius: height / 2
                    color: Theme.track
                }
            }
        }
        Loader {
            active: root.isCommandRequest && (root.messageData?.functionPending ?? false)
            visible: active
            x: parent.width - width - 8
            height: active ? 36 : 0
            sourceComponent: Row {
                spacing: 8
                SButton { text: Translation.tr("Reject"); onTriggered: Ai.rejectCommand(root.messageData) }
                SButton { text: Translation.tr("Allow"); buttonStyle: "borderedProminent"; onTriggered: Ai.approveCommand(root.messageData) }
            }
        }
    }
}
