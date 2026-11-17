import QtQuick

/** Copies `value`. The check mark says that it is done; the size stays the same. */
SButton {
    id: root
    property string value
    property bool done: false
    signal copied(string value)
    icon: done ? "check" : "content_copy"
    label: done ? Theme.tr("Скопійовано") : text || Theme.tr("Копіювати")
    enabled: value !== ""
    onTriggered: { clipboard.copy(value); done = true; back.restart(); copied(value); }
    Timer { id: back; interval: 1500; onTriggered: root.done = false }
    SMenuClipboard { id: clipboard }
}
