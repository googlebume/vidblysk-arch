pragma ComponentBehavior: Bound

import qs
import qs.kit
import qs.services
import qs.modules.common
import QtQuick
import QtQuick.Layouts
import Quickshell

/** Text of a message: Markdown, formulas become pictures, paragraphs of a coming answer fade in. */
ColumnLayout {
    id: root
    readonly property string segmentType: "text"
    signal edited(string text)
    property bool editing: false
    property bool renderMarkdown: true
    property bool enableMouseSelection: false
    property var segmentContent: ({})
    property var messageData: {}
    property bool done: true
    property bool forceDisableChunkSplitting: false

    property list<string> renderedLatexHashes: []
    property string renderedSegmentContent: ""
    property string shownText: ""
    property bool fadeChunkSplitting: !forceDisableChunkSplitting && !editing && !/\n\|/.test(shownText) && Config.options.sidebar.ai.textFadeIn

    Layout.fillWidth: true

    Timer {
        id: renderTimer
        interval: 1000
        repeat: false
        onTriggered: {
            renderLatex()
            for (const hash of renderedLatexHashes) {
                handleRenderedLatex(hash, true);
            }
        }
    }

    function renderLatex() {
        // Regex for $...$, $$...$$, \[...\]
        // Note: This is a simple approach and may need refinement for edge cases
        let regex = /(\$\$([\s\S]+?)\$\$)|(\$([^\$]+?)\$)|(\\\[((?:.|\n)+?)\\\])|(\\\(([\s\S]+?)\\\))/g;
        let match;
        while ((match = regex.exec(segmentContent)) !== null) {
            let expression = match[1] || match[2] || match[3] || match[4] || match[5] || match[6] || match[7] || match[8];
            if (expression) {
                Qt.callLater(() => {
                    const [renderHash, isNew] = LatexRenderer.requestRender(expression.trim());
                    if (!renderedLatexHashes.includes(renderHash)) {
                        renderedLatexHashes.push(renderHash);
                    }
                });
            }
        }
    }

    function handleRenderedLatex(hash, force = false) {
        if (renderedLatexHashes.includes(hash) || force) {
            const imagePath = LatexRenderer.renderedImagePaths[hash];
            const markdownImage = `![latex](${imagePath})`;

            const expression = LatexRenderer.processedExpressions[hash];
            renderedSegmentContent = renderedSegmentContent.replace(expression, markdownImage);
        }
    }

    onDoneChanged: {
        renderTimer.restart();
    }
    onEditingChanged: if (!editing) { renderedSegmentContent = segmentContent; renderLatex(); }

    onSegmentContentChanged: {
        if (editing) return; // The editor has it already
        renderedSegmentContent = segmentContent;
        if (segmentContent) renderLatex();
    }

    onRenderedSegmentContentChanged: {
        if (renderedSegmentContent) {
            root.shownText = renderedSegmentContent;
        }
    }

    // When something finishes rendering
    // 1. Check if the hash is in the list
    // 2. If it is, replace the expression with the image path
    Connections {
        target: LatexRenderer
        function onRenderFinished(hash, imagePath) {
            root.handleRenderedLatex(hash);
        }
    }

    spacing: 0

    component Words: TextEdit {
        Layout.fillWidth: true
        topPadding: 6
        bottomPadding: 6
        readOnly: true
        selectByMouse: root.enableMouseSelection
        renderType: Text.NativeRendering
        font { family: Appearance.font.family.reading; pixelSize: Theme.textSize("body"); hintingPreference: Font.PreferNoHinting } // Without hinting it is not bold
        selectedTextColor: Theme.label
        selectionColor: Theme.textSelection
        wrapMode: TextEdit.Wrap
        color: root.messageData?.thinking ? Theme.label2 : Theme.label
    }

    Loader { // The source while it is edited
        active: root.editing
        visible: active
        Layout.fillWidth: true
        sourceComponent: Words {
            readOnly: false
            selectByMouse: true
            textFormat: TextEdit.PlainText
            Component.onCompleted: { text = root.segmentContent; watching = true; }
            property bool watching: false
            onTextChanged: if (watching) { root.segmentContent = text; root.edited(text); }
        }
    }
    Repeater {
        id: chunks
        model: ScriptModel {
            // Split by either double newlines or single newlines in a list
            values: root.editing ? [] : root.fadeChunkSplitting ? root.shownText.split(/\n\n(?= {0,2})|\n(?= {0,2}[-\*])/g).filter(line => line.trim() !== "") : [root.shownText]
        }
        delegate: Words {
            required property int index
            required property string modelData
            // The last paragraph of a coming answer waits until it is whole
            readonly property bool whole: !root.fadeChunkSplitting || (root.messageData?.done ?? true) || chunks.count > index + 1
            opacity: whole ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: Theme.duration(160) } }
            textFormat: root.renderMarkdown ? TextEdit.MarkdownText : TextEdit.PlainText
            text: modelData
            onLinkActivated: link => {
                Qt.openUrlExternally(link);
                GlobalStates.sidebarLeftOpen = false;
            }
            HoverHandler { cursorShape: parent.hoveredLink !== "" ? Qt.PointingHandCursor : Qt.ArrowCursor }
        }
    }
}
