import QtQuick
import Quickshell
import qs.services
import qs.modules.ii.overlay
import qs.kit

OverlayBackground {
    id: root

    property real padding: 16
    implicitWidth: 260
    implicitHeight: content.implicitHeight + padding * 2

    function applyLimit(): void {
        if (!/^\d+$/.test(fpsField.text.trim())) {
            fpsField.error = Translation.tr("Enter a number");
            shake.start();
            return;
        }
        const limit = parseInt(fpsField.text);
        const path = "~/.config/MangoHud/MangoHud.conf";
        Quickshell.execDetached(["bash", "-c", `if grep -q '^fps_limit=' ${path}; `
            + `then sed -i 's/^fps_limit=.*/fps_limit=${limit}/' ${path}; `
            + `else echo 'fps_limit=${limit}' >> ${path}; fi; pkill -SIGUSR2 mangohud`]);
        fpsField.text = "";
        done.restart();
    }

    Timer { id: done; interval: 1000 }
    SShake { id: shake; target: fpsField }

    Row {
        id: content
        anchors {
            left: parent.left
            right: parent.right
            margins: root.padding
            verticalCenter: parent.verticalCenter
        }
        spacing: 8

        STextField {
            id: fpsField
            width: content.width - applyButton.width - content.spacing
            controlSize: "large"
            borderShape: "capsule"
            title: Translation.tr("FPS limit")
            inputMethodHints: Qt.ImhDigitsOnly
            focus: true
            reservesMessage: true
            valid: done.running
            showsStatus: true
            onTextChanged: if (text !== "") error = ""
            onSubmitted: root.applyLimit()
        }
        SButton {
            id: applyButton
            controlSize: "large"
            borderShape: "circle"
            buttonStyle: "borderedProminent"
            icon: "check"
            label: Translation.tr("Apply")
            enabled: fpsField.text.length > 0
            onTriggered: root.applyLimit()
            SHelpTag { text: applyButton.label }
        }
    }
}
