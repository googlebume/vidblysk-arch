pragma ComponentBehavior: Bound
import qs.kit
import qs.services
import qs.modules.common.widgets
import qs.modules.common.functions
import QtQuick
import QtQuick.Layouts
import Qt.labs.qmlmodels
import Quickshell

/** One message: who wrote it, its buttons, its parts, its sources. Your own ones are tinted and moved to the right. */
Rectangle {
    id: root
    property int messageIndex
    property var messageData
    property var messageInputField

    property real messagePadding: 7
    property real contentSpacing: 3

    property bool enableMouseSelection: false
    property bool renderMarkdown: true
    property bool editing: false

    property list<var> messageBlocks: StringUtils.splitMarkdownBlocks(root.messageData?.content)

    readonly property bool ownBubble: messageData?.role === "user"
    readonly property var model: messageData?.role === "assistant" ? Ai.models[messageData?.model] ?? null : null
    readonly property string author: model ? model.name : ownBubble && SystemInfo.username ? SystemInfo.username : Translation.tr("Interface")
    anchors.left: parent?.left
    anchors.leftMargin: ownBubble ? 40 : 0
    anchors.right: parent?.right
    implicitHeight: columnLayout.implicitHeight + root.messagePadding * 2
    radius: Theme.radius.card
    color: ownBubble ? Qt.alpha(Theme.accent, Theme.dark ? 0.3 : 0.18) : Theme.fill2
    border { width: Theme.increaseContrast ? 1 : 0; color: Theme.controlBorder }

    function saveMessage() {
        if (!root.editing) return;
        const parts = Array.from(messageContentColumnLayout.children).filter(child => child.segmentType !== undefined);
        const newContent = parts.map(part => part.segmentType === "code" ? "```" + (part.segmentLang || "") + "\n" + part.segmentContent.replace(/\n+$/, "") + "\n```"
            : part.segmentType === "think" ? "<think>" + part.segmentContent + "</think>" : part.segmentContent).join("");
        root.editing = false
        root.messageData.content = newContent;
    }

    Keys.onPressed: (event) => {
        if ( // Prevent de-select
            event.key === Qt.Key_Control || 
            event.key == Qt.Key_Shift || 
            event.key == Qt.Key_Alt || 
            event.key == Qt.Key_Meta
        ) {
            event.accepted = true
        }
        // Ctrl + S to save
        if ((event.key === Qt.Key_S) && event.modifiers == Qt.ControlModifier) {
            root.saveMessage();
            event.accepted = true;
        }
    }

    ColumnLayout {
        id: columnLayout
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: root.messagePadding }
        spacing: root.contentSpacing

        Item {
            Layout.fillWidth: true
            implicitHeight: 28
            Loader {
                id: modelIcon
                active: !!root.model?.icon
                visible: active
                x: 6
                anchors.verticalCenter: parent.verticalCenter
                sourceComponent: CustomIcon {
                    width: 16
                    height: 16
                    source: root.model?.icon ?? ""
                    colorize: true
                    color: Theme.label2
                }
            }
            SIcon {
                visible: !modelIcon.visible
                x: 6
                anchors.verticalCenter: parent.verticalCenter
                size: 16
                color: Theme.label2
                name: ({ user: "person", "interface": "settings", assistant: "neurology" })[root.messageData?.role] ?? "computer"
            }
            SText {
                x: 28
                width: buttons.x - x - 6
                anchors.verticalCenter: parent.verticalCenter
                emphasized: true
                elide: Text.ElideRight
                text: root.author
            }
            Row {
                id: buttons
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                SIcon {
                    visible: root.messageData?.role === "interface"
                    width: 24
                    anchors.verticalCenter: parent.verticalCenter
                    name: "visibility_off"
                    size: 14
                    color: Theme.label2
                    SHelpTag { text: Translation.tr("The model does not see this message") }
                }
                AiMessageControlButton {
                    buttonIcon: "refresh"
                    toolTip: Translation.tr("Get a new answer")
                    visible: root.messageData?.role === "assistant"
                    onTriggered: Ai.regenerate(root.messageIndex)
                }
                CopyControlButton { value: root.messageData?.content ?? "" }
                AiMessageControlButton {
                    buttonIcon: "edit"
                    toolTip: root.editing ? Translation.tr("Save") : Translation.tr("Edit")
                    activated: root.editing
                    intent: root.editing ? "create" : "change"
                    enabled: root.messageData?.done ?? false
                    onTriggered: if (root.editing) root.saveMessage(); else root.editing = true
                }
                AiMessageControlButton {
                    buttonIcon: "code"
                    toolTip: Translation.tr("Show the Markdown source")
                    activated: !root.renderMarkdown
                    onTriggered: root.renderMarkdown = !root.renderMarkdown
                }
                AiMessageControlButton {
                    buttonIcon: "close"
                    toolTip: Translation.tr("Delete")
                    intent: "destructive"
                    onTriggered: Ai.removeMessage(root.messageIndex)
                }
            }
        }

        Loader {
            Layout.fillWidth: true
            Layout.leftMargin: 6
            Layout.rightMargin: 6
            active: (root.messageData?.localFilePath ?? "").length > 0
            visible: active
            sourceComponent: AttachedFileIndicator {
                filePath: root.messageData?.localFilePath
                canRemove: false
            }
        }

        ColumnLayout {
            id: messageContentColumnLayout
            spacing: 6
            Layout.fillWidth: true
            Layout.leftMargin: 6
            Layout.rightMargin: 6
            Loader {
                readonly property bool waiting: root.messageBlocks.length < 1 && !(root.messageData?.done ?? true)
                active: waiting
                visible: waiting
                Layout.preferredHeight: 28
                sourceComponent: SSpinner {}
            }
            Repeater {
                model: ScriptModel { values: root.messageBlocks }
                delegate: DelegateChooser {
                    role: "type"
                    DelegateChoice {
                        roleValue: "code"
                        MessageCodeBlock {
                            required property var modelData
                            editing: root.editing
                            renderMarkdown: root.renderMarkdown
                            enableMouseSelection: root.enableMouseSelection
                            segmentContent: modelData.content
                            segmentLang: modelData.lang
                            messageData: root.messageData
                        }
                    }
                    DelegateChoice {
                        roleValue: "think"
                        MessageThinkBlock {
                            required property var modelData
                            editing: root.editing
                            renderMarkdown: root.renderMarkdown
                            enableMouseSelection: root.enableMouseSelection
                            segmentContent: modelData.content
                            messageData: root.messageData
                            done: root.messageData?.done ?? false
                            completed: modelData.completed ?? false
                        }
                    }
                    DelegateChoice {
                        roleValue: "text"
                        MessageTextBlock {
                            required property var modelData
                            editing: root.editing
                            renderMarkdown: root.renderMarkdown
                            enableMouseSelection: root.enableMouseSelection
                            segmentContent: modelData.content
                            messageData: root.messageData
                            done: root.messageData?.done ?? false
                            forceDisableChunkSplitting: root.messageData?.content.includes("```") ?? true
                        }
                    }
                }
            }
        }

        Flow { // Sources
            visible: root.messageData?.annotationSources?.length > 0
            spacing: 5
            Layout.fillWidth: true
            Layout.margins: 6
            Repeater {
                model: ScriptModel { values: root.messageData?.annotationSources || [] }
                AnnotationSourceButton {
                    required property var modelData
                    displayText: modelData.text
                    url: modelData.url
                }
            }
        }
        Flow { // What it searched for
            visible: root.messageData?.searchQueries?.length > 0
            spacing: 5
            Layout.fillWidth: true
            Layout.margins: 6
            Repeater {
                model: ScriptModel { values: root.messageData?.searchQueries || [] }
                SearchQueryButton {
                    required property var modelData
                    query: modelData
                }
            }
        }
    }
}
