import QtQuick

/** AsyncImage(url:) { phase in … }. phase: empty, success, failure. `retry()` asks again. Own views: `placeholder`, `failure`. */
Item {
    id: root
    property url url
    property string contentMode: "fill"
    property real radius: Theme.radius.control
    property string label
    property bool waiting: false // The address is not known yet
    property bool failed: false // The owner knows that it is in vain: no network, no access
    property int attempts: 1
    signal retried
    readonly property string phase: failed ? "failure" : waiting || String(url) === "" || picture.status === Image.Loading ? "empty" : picture.status === Image.Error ? "failure" : picture.status === Image.Ready ? "success" : "empty"
    property Component placeholder: Item { SSpinner { anchors.centerIn: parent; size: 18; running: root.phase === "empty" } }
    property Component failure: Item {
        Column {
            anchors.centerIn: parent
            spacing: 6
            SIcon { name: "broken_image"; size: 26; color: Theme.label3; anchors.horizontalCenter: parent.horizontalCenter }
            SButton { text: Theme.tr("Повторити"); controlSize: "small"; anchors.horizontalCenter: parent.horizontalCenter; onTriggered: root.retry() }
        }
    }
    function retry(): void { attempts++; failed = false; picture.off = true; picture.off = false; retried(); }
    implicitWidth: 160; implicitHeight: 110
    Accessible.role: Accessible.Graphic
    Accessible.name: label
    Accessible.description: phase === "empty" ? Theme.tr("Завантажується") : phase === "failure" ? Theme.tr("Не вдалося завантажити") : ""
    Rectangle { anchors.fill: parent; radius: root.radius; color: Theme.fill2; visible: picture.opacity < 1 }
    SMask {
        anchors.fill: parent
        mask: Component { SRoundedRectangle { cornerRadius: root.radius; fill: "white" } }
        SImage {
            id: picture
            property bool off: false
            anchors.fill: parent
            source: off || root.waiting || root.failed ? "" : root.url
            asynchronous: true
            contentMode: root.contentMode
            opacity: root.phase === "success" ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.duration(220) } }
        }
    }
    Loader { anchors.fill: parent; active: root.phase !== "success"; sourceComponent: root.phase === "failure" ? root.failure : root.placeholder }
}
