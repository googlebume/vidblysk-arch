import QtQuick

/** EditButton: switches editMode of a list. The wider title sets the width, so nothing moves. */
SButton {
    id: root
    property bool isEditing: false
    signal toggledEditing(bool isEditing)
    text: isEditing ? Theme.tr("Готово") : Theme.tr("Редагувати")
    buttonStyle: "bordered"
    toggled: isEditing
    implicitWidth: wide.font.pixelSize && Math.ceil(Math.max(wide.advanceWidth(Theme.tr("Готово")), wide.advanceWidth(Theme.tr("Редагувати")))) + m.padding * 2 + 4
    onTriggered: { const next = !isEditing; toggledEditing(next); if (isEditing !== next) isEditing = next; }
    FontMetrics { id: wide; font.family: Theme.fontFamily; font.pixelSize: root.m.font; font.weight: 600 }
}
