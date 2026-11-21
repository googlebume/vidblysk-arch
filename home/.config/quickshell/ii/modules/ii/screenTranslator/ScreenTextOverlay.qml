pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

import qs.modules.common.functions
import qs.modules.common.models.gCloud
import qs.modules.common.utils
import qs.modules.common.widgets
import qs.services
import qs.kit

/** The translated text over the picture of the screen. What it is doing is in `phase` and `statusText`, the panel shows them. */
Item {
    id: root

    enum Phase { Loading, Error, Empty, Done }

    property double scaleFactor: 1
    required property string screenshotPath
    required property Item picture // The frozen screen, not scaled

    readonly property string wikiLink: "https://ii.clsty.link/en/ii-qs/02usage/#setting-it-up" // TODO: write a page for this
    readonly property string textColorDetectionScriptPath: Quickshell.shellPath("scripts/images/text-color-venv.sh")

    property int phase: ScreenTextOverlay.Phase.Loading
    property string errorMessage: ""
    readonly property string statusText: cloudVision.state === GCloudApi.State.Preparing ? Translation.tr("Sending the image")
        : cloudVision.state === GCloudApi.State.Processing ? Translation.tr("Reading the text")
        : cloudTrans.state === GCloudApi.State.Preparing ? Translation.tr("Preparing the translation")
        : cloudTrans.state === GCloudApi.State.Processing ? Translation.tr("Translating")
        : Translation.tr("Loading…")

    property var visionParagraphs: []
    property list<string> translationKeys: []
    property var translation: ({})
    function translate(s: string): string {
        return translation[s] ?? s;
    }

    function start(): void {
        phase = ScreenTextOverlay.Phase.Loading;
        cloudVision.annotateImage(screenshotPath);
    }
    function handleError(message): void {
        errorMessage = message?.length > 0 ? message : Translation.tr("Add the key of a Google Cloud service account");
        phase = ScreenTextOverlay.Phase.Error;
    }
    Component.onCompleted: {
        start();
        if (GoogleCloud.tokenReady && GoogleCloud.tokenError) handleError("");
    }

    Connections { // A new key
        target: GoogleCloud
        function onTokenReadyChanged() {
            if (root.phase === ScreenTextOverlay.Phase.Error && GoogleCloud.tokenReady && !GoogleCloud.tokenError) root.start();
        }
    }

    GCloudVisionResult {
        id: gcr
    }
    GCloudVision {
        id: cloudVision
        onError: message => root.handleError(message)
        onFinished: {
            gcr.initializeWithData(outputData);
            root.visionParagraphs = gcr.coherentParagraphs;
            root.translationKeys = gcr.coherentParagraphs.map(p => p.text);
            if (root.translationKeys.length) cloudTrans.translateStrings(root.translationKeys);
            else root.phase = ScreenTextOverlay.Phase.Empty;
        }
    }
    GCloudTranslate {
        id: cloudTrans
        onError: message => root.handleError(message)
        onFinished: {
            const translation = {};
            outputData.translations.forEach((t, i) => translation[root.translationKeys[i]] = t.translatedText);
            root.translation = translation;
            root.phase = ScreenTextOverlay.Phase.Done;
        }
    }

    Loader { // Three textures of the whole screen: only when there is something to cover
        active: root.phase === ScreenTextOverlay.Phase.Done
        anchors.fill: parent
        sourceComponent: Item {
            Item {
                id: blurMaskItem
                width: root.picture.width
                height: root.picture.height
                layer.enabled: true
                visible: false
                Repeater {
                    model: root.visionParagraphs
                    delegate: VisionBoundingBoxRect {
                        visible: root.translate(modelData.text) !== modelData.text
                        scaleFactor: 1
                    }
                }
            }
            MaskMultiEffect {
                anchors.fill: parent
                source: root.picture
                maskSource: blurMaskItem
                blurEnabled: true
                blur: 1
                blurMax: 50
                blurMultiplier: root.scaleFactor
                autoPaddingEnabled: false
            }
            Repeater {
                model: root.visionParagraphs
                delegate: TextItem {}
            }
        }
    }

    component VisionBoundingBoxRect: Rectangle {
        required property var modelData
        property real scaleFactor: root.scaleFactor
        property list<var> boundingVertices: modelData.boundingBox.vertices
        property real unscaledX: boundingVertices[0].x
        property real unscaledY: boundingVertices[0].y
        property real unscaledWidth: boundingVertices[1].x - boundingVertices[0].x
        property real unscaledHeight: boundingVertices[3].y - boundingVertices[0].y
        
        // Calculate rotation based on first two vertices (top-left to top-right)
        property real dx: boundingVertices[1].x - boundingVertices[0].x
        property real dy: boundingVertices[1].y - boundingVertices[0].y
        transformOrigin: Item.TopLeft
        rotation: {
            // Note rotation in qml is degrees clockwise
            var angle = Math.atan2(dy, dx) * 180 / Math.PI;
            return angle;
        }
        
        x: unscaledX * scaleFactor
        y: unscaledY * scaleFactor
        width: unscaledWidth * scaleFactor
        height: unscaledHeight * scaleFactor
        radius: Math.min(Theme.radius.small, height / 4)
    }

    component TextItem: VisionBoundingBoxRect {
        id: ti
        // {"boundingPoly": {"vertices": [{"x": 536,"y": 236},{"x": 583,"y": 236},{"x": 583,"y": 262},{"x": 536,"y": 262}]},"description": "宮坂"}
        readonly property string text: modelData.text
        readonly property string translatedText: root.translate(text)
        visible: translatedText != text

        color: Qt.alpha(Theme.raisedBg, 0.6)
        Behavior on color { SFade {} }

        Loader {
            active: ti.visible
            sourceComponent: MultiTurnProcess {
                Component.onCompleted: {
                    runSequence([ //
                        [ //
                            "bash", "-c", //
                            `magick ${StringUtils.shellSingleQuoteEscape(root.screenshotPath)} +repage -crop ${StringUtils.shellSingleQuoteEscape(ti.unscaledWidth)}x${StringUtils.shellSingleQuoteEscape(ti.unscaledHeight)}+${StringUtils.shellSingleQuoteEscape(ti.unscaledX)}+${StringUtils.shellSingleQuoteEscape(ti.unscaledY)} png:- | ${root.textColorDetectionScriptPath}`
                        ],
                        (out => {
                            var colorData = JSON.parse(out);
                            ti.color = ColorUtils.transparentize(colorData.background, 0.4);
                            tiText.color = colorData.text;
                        })
                    ]);
                }
            }
        }

        SqueezedAnnotationStyledText {
            id: tiText
            width: parent.width
            height: parent.height
            text: ti.translatedText
            scaleFactor: root.scaleFactor

            Behavior on color { SFade {} }
        }
    }
}
