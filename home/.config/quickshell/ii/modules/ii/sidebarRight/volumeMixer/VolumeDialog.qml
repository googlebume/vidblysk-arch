import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.ii.sidebarRight
import QtQuick

WindowDialog {
    id: root
    property bool isSink: true
    backgroundHeight: 600

    DialogHeader {
        text: root.isSink ? Translation.tr("Sound output") : Translation.tr("Sound input")
    }
    VolumeDialogContent {
        isSink: root.isSink
    }
    DialogButtons {
        text: Translation.tr("Details")
        onDetails: {
            Launch.shell(`${Config.options.apps.volumeMixer}`);
            GlobalStates.sidebarRightOpen = false;
        }
        onDone: root.dismiss()
    }
}
