import QtQuick

/** .confirmationDialog(_:isPresented:titleVisibility:actions:message:). Choices about an action just made. Grows from `source`, adds Cancel itself. */
SAlert {
    id: root
    property string titleVisibility: "automatic" // automatic, visible, hidden
    property var choices: [] // As SAlert.actions
    property string cancelTitle: Theme.tr("Скасувати")
    actions: choices.some(c => c.role === "cancel") ? choices : choices.concat([{ text: cancelTitle, role: "cancel" }])
    stacked: choices.length > 1
    titleVisible: titleVisibility !== "hidden"
    showsIcon: dialogIcon !== "" || severity === "critical"
    closesOnOutsidePress: true
}
