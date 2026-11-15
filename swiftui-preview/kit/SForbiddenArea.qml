import QtQuick

/** Put into a part of the kit that is no SControl and fills it: while the part is disabled the cursor over it is "not allowed" */
Item {
    readonly property bool refuses: !enabled
    readonly property Item host: refuses ? Window.contentItem ?? null : null
    onHostChanged: if (host) SForbidden.watch(host)
    onRefusesChanged: if (!refuses) SForbidden.free(Window.contentItem ?? null)
    anchors.fill: parent
}
