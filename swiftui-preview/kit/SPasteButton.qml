import QtQuick

/** PasteButton(payloadType: String.self). Disabled while there is no text to paste. labelStyle: titleAndIcon, titleOnly, iconOnly */
SButton {
    id: root
    property string labelStyle: "titleAndIcon"
    signal pasted(string text)
    text: labelStyle === "iconOnly" ? "" : Theme.tr("Вставити")
    icon: labelStyle === "titleOnly" ? "" : "content_paste"
    label: Theme.tr("Вставити")
    buttonStyle: "borderedProminent"
    enabled: clipboard.hasText
    onTriggered: { const t = clipboard.text(); if (t !== "") pasted(t); }
    SMenuClipboard { id: clipboard }
}
