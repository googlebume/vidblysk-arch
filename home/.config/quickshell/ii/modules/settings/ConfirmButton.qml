import QtQuick
import qs.services
import qs.kit

/**
 * A button that asks before it does something that can't be undone.
 */
SButton {
    id: root
    property string question
    property string details
    property string confirmText: text
    signal confirmed()
    intent: "destructive"
    onTriggered: loader.active = true

    Loader {
        id: loader
        active: false
        sourceComponent: SAlert {
            source: root
            title: root.question
            message: root.details
            showsIcon: false
            actions: [
                { text: Translation.tr("Cancel"), role: "cancel" },
                { text: root.confirmText, role: "destructive", action: () => root.confirmed() }
            ]
            Component.onCompleted: present()
            onClosed: loader.active = false
        }
    }
}
