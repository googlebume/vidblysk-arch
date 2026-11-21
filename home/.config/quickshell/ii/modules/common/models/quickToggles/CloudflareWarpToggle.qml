import QtQuick
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import Quickshell
import Quickshell.Io

QuickToggleModel {
    id: root
    name: Translation.tr("Cloudflare WARP")

    available: false // Until warp-cli answers
    toggled: false // Only what warp-cli says
    icon: "cloud_lock"
    statusText: connecting ? Translation.tr("Connecting…") : ""

    property bool connecting: false
    property bool registered: true
    property int checksLeft: 0 // "warp-cli connect" returns before there is a connection

    mainAction: () => {
        if (toggled || connecting) {
            root.checksLeft = 0;
            disconnectProc.running = true;
        } else if (registered) {
            connectProc.running = true;
        } else {
            registrationProc.running = true;
        }
    }

    function connectionFailed(): void {
        Quickshell.execDetached(["notify-send", 
            Translation.tr("Cloudflare WARP"), 
            Translation.tr("Cannot connect. Examine the connection with the <tt>warp-cli</tt> command.")
            , "-a", Translation.tr("Shell")
        ])
    }

    Connections { // It can be switched outside of the shell
        target: GlobalStates
        function onSidebarRightOpenChanged() {
            if (GlobalStates.sidebarRightOpen) fetchActiveState.running = true;
        }
    }

    Process {
        id: disconnectProc
        command: ["warp-cli", "disconnect"]
        onExited: fetchActiveState.running = true
    }

    Process {
        id: connectProc
        command: ["warp-cli", "connect"]
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0) root.connectionFailed();
            else root.checksLeft = 10;
            fetchActiveState.running = true;
        }
    }

    Timer {
        id: checkTimer
        interval: 1000
        onTriggered: fetchActiveState.running = true
    }

    Process {
        id: registrationProc
        command: ["warp-cli", "registration", "new"]
        onExited: (exitCode, exitStatus) => {
            console.log("Warp registration exited with code and status:", exitCode, exitStatus)
            if (exitCode === 0) {
                connectProc.running = true
            } else {
                Quickshell.execDetached(["notify-send", 
                    Translation.tr("Cloudflare WARP"), 
                    Translation.tr("Cannot register. Examine the registration with the <tt>warp-cli</tt> command."),
                    "-a", Translation.tr("Shell")
                ])
            }
        }
    }

    Process {
        id: fetchActiveState
        running: true
        command: ["bash", "-c", "warp-cli status"]
        stdout: StdioCollector {
            id: warpStatusCollector
            onStreamFinished: {
                if (warpStatusCollector.text.length > 0) {
                    root.available = true
                }
                const text = warpStatusCollector.text;
                root.registered = !text.includes("Registration Missing");
                root.toggled = text.includes("Connected"); // Not in "Disconnected"
                root.connecting = !root.toggled && (text.includes("Connecting") || root.checksLeft > 0);
                if (root.toggled || root.checksLeft === 0) {
                    root.checksLeft = 0;
                } else if (--root.checksLeft > 0) {
                    checkTimer.restart();
                } else {
                    root.connecting = false;
                    root.connectionFailed();
                }
            }
        }
    }
    tooltipText: Translation.tr("Cloudflare WARP (1.1.1.1)")
}
