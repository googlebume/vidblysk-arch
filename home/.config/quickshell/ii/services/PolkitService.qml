pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Services.Polkit

Singleton {
    id: root
    readonly property PolkitAgent agent: place.item
    readonly property bool active: agent?.isActive ?? false
    readonly property var flow: agent?.flow ?? null
    property bool interactionAvailable: false
    property string cleanMessage: {
        if (!root.flow) return "";
        return root.flow.message.endsWith(".")
            ? root.flow.message.slice(0, -1)
            : root.flow.message
    }
    property string cleanPrompt: {
        const inputPrompt = PolkitService.flow?.inputPrompt.trim() ?? "";
        const cleanedInputPrompt = inputPrompt.endsWith(":") ? inputPrompt.slice(0, -1) : inputPrompt;
        const usePasswordChars = !PolkitService.flow?.responseVisible ?? true
        return cleanedInputPrompt || (usePasswordChars ? Translation.tr("Password") : Translation.tr("Input"))
    }

    function cancel() {
        root.flow.cancelAuthenticationRequest()
    }

    function submit(string) {
        root.flow.submit(string)
        root.interactionAvailable = false
    }

    Connections {
        target: root.flow
        function onAuthenticationFailed() {
            root.interactionAvailable = true;
        }
    }

    // There can be one agent in a session, and it asks for its place only once, when it is made. After a crash the old process may still hold the place:
    // without another try nothing could ask for a password until the next login
    LazyLoader {
        id: place
        active: true
        component: PolkitAgent {
            onAuthenticationRequestStarted: root.interactionAvailable = true
        }
    }
    Timer {
        property int tries: 0
        running: !(root.agent?.isRegistered ?? false)
        repeat: true
        interval: !place.active ? 100 : Math.min(60000, 2000 * Math.pow(2, tries)) // Another agent may have the place for good
        onTriggered: {
            if (place.active) tries++;
            place.active = !place.active;
        }
        onRunningChanged: if (!running) tries = 0
    }
}
