import QtQuick
import qs.services
import qs.kit

/**
 * Asks for a password in an alert while `asked` is true. Takes no room in the row it belongs to.
 */
Item {
    id: root
    property bool asked: false
    property string name // Of what the password is for
    property string message
    property Item source: null // Button the alert grows from
    signal accepted(string password)
    signal cancelled()

    onAskedChanged: if (asked) loader.active = true; else loader.item?.dismiss()
    Loader {
        id: loader
        active: root.asked
        sourceComponent: SAlert {
            id: alert
            source: root.source
            title: Translation.tr("Password for “%1”").arg(root.name)
            message: root.message
            dialogIcon: "key"
            fieldPrompt: Translation.tr("Password")
            fieldSecure: true
            actions: [
                { text: Translation.tr("Cancel"), role: "cancel", action: () => root.cancelled() },
                { text: Translation.tr("Connect"), enabled: fieldText.length > 0, action: () => root.accepted(fieldText) }
            ]
            Component.onCompleted: present()
            onClosed: loader.active = Qt.binding(() => root.asked) // Forgets the password
        }
    }
}
