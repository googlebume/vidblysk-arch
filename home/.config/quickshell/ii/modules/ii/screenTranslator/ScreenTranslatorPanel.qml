pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland

import qs.modules.common
import qs.modules.common.utils
import qs.modules.ii.regionSelector
import qs.services
import qs.kit

PanelWindow {
    id: root

    // Interface
    signal dismiss

    // Window props
    visible: false
    color: "black"
    WlrLayershell.namespace: "quickshell:regionSelector"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Ignore
    anchors {
        left: true
        right: true
        top: true
        bottom: true
    }

    // Config
    readonly property string screenshotDir: Directories.screenshotTemp
    readonly property string screenshotPath: `${root.screenshotDir}/image-${screen.name}`

    TempScreenshotProcess {
        running: true
        screen: root.screen
        screenshotDir: root.screenshotDir
        screenshotPath: root.screenshotPath
        onExited: {
            root.visible = true;
            overlay.active = true;
        }
    }

    // Actual content
    property real scale: 1.0
    property real contentX: 0
    property real contentY: 0

    FocusScope {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: root.dismiss()

        Item {
            id: scene // What the glass of the bar and of the card shows
            anchors.fill: parent
            clip: true

            ScreencopyView { // Freeze screen
                id: screencopy
                width: parent.width
                height: parent.height
                x: root.contentX
                y: root.contentY
                scale: root.scale
                transformOrigin: Item.TopLeft
                live: false
                captureSource: root.screen
            }

            Loader {
                id: overlay
                width: parent.width * root.scale
                height: parent.height * root.scale
                x: root.contentX
                y: root.contentY
                active: false
                sourceComponent: ScreenTextOverlay {
                    screenshotPath: root.screenshotPath
                    picture: screencopy
                    scaleFactor: root.scale
                }
            }
        }

        Rectangle {
            anchors.fill: parent
            color: Theme.scrim
            opacity: overlay.item?.phase !== ScreenTextOverlay.Phase.Done ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: Theme.duration(200) } }
        }

        MouseArea { // Moves and zooms the picture
            anchors.fill: parent
            cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
            property real lastX: 0
            property real lastY: 0

            onPressed: mouse => {
                lastX = mouse.x;
                lastY = mouse.y;
            }
            onPositionChanged: mouse => {
                if (!pressed) return;
                root.contentX += (mouse.x - lastX);
                root.contentY += (mouse.y - lastY);
                lastX = mouse.x;
                lastY = mouse.y;
            }
            onWheel: event => {
                const oldScale = root.scale;
                const newScale = Math.min(Math.max(0.1, oldScale * (event.angleDelta.y > 0 ? 1.1 : 0.9)), 5);
                if (newScale === oldScale) return;
                // The point of the picture under the pointer stays there
                const localX = (event.x - root.contentX) / oldScale;
                const localY = (event.y - root.contentY) / oldScale;
                root.scale = newScale;
                root.contentX = event.x - localX * newScale;
                root.contentY = event.y - localY * newScale;
            }
        }

        Loader {
            anchors.centerIn: parent
            active: overlay.item !== null && overlay.item.phase !== ScreenTextOverlay.Phase.Done
            sourceComponent: StatusCard {
                overlay: overlay.item as ScreenTextOverlay
            }
        }

        Loader {
            active: root.visible
            anchors {
                horizontalCenter: parent.horizontalCenter
                bottom: parent.bottom
                bottomMargin: 8
            }
            sourceComponent: GlassBar {
                backdrop: scene
                onDismiss: root.dismiss()

                SButton {
                    id: keyButton
                    anchors.verticalCenter: parent.verticalCenter
                    controlSize: "extraLarge"
                    borderShape: "circle"
                    icon: "key"
                    label: Translation.tr("API key")
                    Accessible.checkable: true
                    Accessible.checked: toggled
                    onTriggered: {
                        toggled = !toggled;
                        if (toggled) keyInput.forceActiveFocus();
                    }
                    SHelpTag { text: keyButton.label }
                }
                Item { // The field slides out of the button
                    height: parent.height
                    width: keyButton.toggled ? form.width : 0
                    visible: width > 0.5
                    enabled: keyButton.toggled
                    clip: width < form.width
                    Behavior on width { SSpring { response: 0.35 } }
                    Row {
                        id: form
                        height: parent.height
                        spacing: 6
                        rightPadding: 6
                        STextField {
                            id: keyInput
                            width: 400
                            anchors.verticalCenter: parent.verticalCenter
                            borderShape: "capsule"
                            title: Translation.tr("Paste the JSON key of the service account here")
                            inputMethodHints: Qt.ImhSensitiveData
                            echoMode: TextInput.Password
                            onTextChanged: error = ""
                            onSubmitted: submitKey()
                            function submitKey(): void {
                                if (GoogleCloud.setKeyJson(text)) {
                                    text = "";
                                    keyButton.toggled = false;
                                } else {
                                    error = Translation.tr("This text is not a JSON key");
                                    shake.start();
                                }
                            }
                            SShake { id: shake; target: keyInput }
                        }
                        SButton {
                            id: submitButton
                            anchors.verticalCenter: parent.verticalCenter
                            buttonStyle: "borderedProminent"
                            borderShape: "circle"
                            icon: "check"
                            label: Translation.tr("Confirm")
                            enabled: keyInput.text.length > 0
                            onTriggered: keyInput.submitKey()
                            SHelpTag { text: submitButton.label }
                        }
                    }
                }
            }
        }
    }

    component StatusCard: SGlass {
        id: card
        required property ScreenTextOverlay overlay
        readonly property bool working: overlay?.phase === ScreenTextOverlay.Phase.Loading
        readonly property bool failed: overlay?.phase === ScreenTextOverlay.Phase.Error
        implicitWidth: working ? Math.max(180, progress.implicitWidth + 48) : 420
        implicitHeight: working ? progress.implicitHeight + 48 : message.implicitHeight + 16
        radius: Theme.radius.sheet
        backdrop: scene

        SProgressView {
            id: progress
            anchors.centerIn: parent
            visible: card.working
            progressViewStyle: "circular"
            label: card.overlay?.statusText ?? ""
        }
        SContentUnavailable {
            id: message
            anchors.fill: parent
            visible: !card.working
            icon: card.failed ? "error" : "text_fields"
            title: card.failed ? Translation.tr("Screen translator") : Translation.tr("No text found")
            description: card.failed ? card.overlay?.errorMessage ?? "" : ""

            Row { // The view counts hidden actions too, a row does not
                spacing: 8
                SButton {
                    visible: card.failed
                    controlSize: "large"
                    text: Translation.tr("Show the instructions")
                    onTriggered: {
                        Qt.openUrlExternally(card.overlay.wikiLink);
                        root.dismiss();
                    }
                }
                SButton {
                    controlSize: "large"
                    isDefault: true
                    text: Translation.tr("Try again")
                    onTriggered: card.overlay.start()
                }
            }
        }
    }
}
