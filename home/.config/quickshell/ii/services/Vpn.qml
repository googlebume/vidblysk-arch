pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io

/**
 * VPN and WireGuard connections of NetworkManager.
 */
Singleton {
    id: root
    property list<var> connections: [] // { name, uuid, type, state, active, asksPassword }
    property string busyUuid: ""
    property string errorUuid: ""
    property string error: ""

    function refresh(): void {
        listProc.running = true;
    }
    function connect(uuid: string, password: string): void {
        root.start(uuid, password.length > 0
            ? ["bash", "-c", 'printf "vpn.secrets.password:%s\\n" "$PASSWORD" | nmcli -w 45 connection up uuid "$1" passwd-file /dev/stdin', "_", uuid]
            : ["nmcli", "-w", "45", "connection", "up", "uuid", uuid], password);
    }
    function disconnect(uuid: string): void {
        root.start(uuid, ["nmcli", "connection", "down", "uuid", uuid], "");
    }
    function importFile(path: string): void {
        const type = path.toLowerCase().endsWith(".conf") ? "wireguard" : "openvpn";
        // NetworkManager would connect a new WireGuard profile at once; a VPN should wait for its switch
        root.start("import", ["bash", "-c", `out=$(nmcli connection import type "$1" file "$2") || exit
            uuid=$(grep -oE '[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}' <<< "$out" | tail -1)
            nmcli connection modify uuid "$uuid" connection.autoconnect no
            nmcli connection down uuid "$uuid" >/dev/null 2>&1
            true`, "_", type, path], "");
    }
    function start(uuid: string, command: var, password: string): void {
        if (actionProc.running) return;
        root.error = "";
        root.errorUuid = "";
        root.busyUuid = uuid;
        actionProc.exec({ command: command, environment: { PASSWORD: password, LANG: "C", LC_ALL: "C" } });
    }

    Process {
        id: listProc
        running: true
        environment: ({ LANG: "C", LC_ALL: "C" })
        // password-flags 2: the password is never saved, so it has to be asked for
        command: ["bash", "-c", `nmcli -t -e no -f UUID,TYPE,STATE,NAME connection | while IFS=: read -r uuid type state name; do
            case $type in vpn|wireguard) ;; *) continue ;; esac
            ask=no; [ $type = vpn ] && nmcli -g vpn.data connection show uuid "$uuid" | grep -qE '(^|[ ,])password-flags *= *2' && ask=yes
            printf '%s\\t%s\\t%s\\t%s\\t%s\\n' "$uuid" "$type" "$state" "$ask" "$name"
        done`]
        stdout: StdioCollector {
            onStreamFinished: root.connections = text.split("\n").filter(line => line).map(line => {
                const [uuid, type, state, ask, ...name] = line.split("\t");
                return { uuid: uuid, type: type, state: state, active: state === "activated", asksPassword: ask === "yes", name: name.join("\t") };
            }).sort((a, b) => a.name.localeCompare(b.name))
        }
    }
    Process {
        id: actionProc
        stderr: StdioCollector { id: errors }
        onExited: exitCode => {
            if (exitCode !== 0) {
                root.errorUuid = root.busyUuid;
                root.error = errors.text.trim().split("\n")[0].replace(/^Error: /, "");
            }
            root.busyUuid = "";
            root.refresh();
        }
    }
    Process {
        running: true
        command: ["nmcli", "monitor"]
        stdout: SplitParser {
            onRead: refreshTimer.restart()
        }
    }
    Timer {
        id: refreshTimer
        interval: 250
        onTriggered: root.refresh()
    }
}
