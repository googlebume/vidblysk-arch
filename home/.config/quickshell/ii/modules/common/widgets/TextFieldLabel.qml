import QtQuick
import qs.modules.common

/**
 * SwiftUI's LabeledContent for a text field of the Apple mode: the field keeps its name on the left when filled.
 * "Font family (e.g., Inter)" is split into the label and a prompt inside the field.
 */
StyledText {
    id: root
    required property Item field
    property bool column: false // Same width in every field, so that the ones in a form line up
    readonly property var example: field.placeholderText.match(/^(.+?)[\s,(]+(?:e\.g\.|напр\.|наприклад),?\s*(.+?)\)?$/i)
    readonly property string prompt: field.showLabel ? example?.[2] ?? "" : field.placeholderText

    readonly property real boxHeight: Math.max(Appearance.sizes.controlHeight, field.contentHeight + 10)
    // Room the field leaves around its box
    readonly property real boxX: text === "" ? 0 : width + 10
    readonly property real boxInset: Math.max(0, (implicitHeight - boxHeight) / 2)

    y: Math.min(field.topPadding, field.height - implicitHeight)
    width: column ? field.width * 0.38 : Math.min(implicitWidth, field.width * 0.38)
    wrapMode: Text.WordWrap
    text: !field.showLabel ? "" : example?.[1] ?? field.placeholderText
    color: Appearance.colors.colOnSecondaryContainer
    opacity: field.enabled ? 1 : 0.4

    Loader {
        active: root.prompt !== "" && root.field.length === 0
        x: root.field.leftPadding
        y: root.field.topPadding - root.y
        sourceComponent: StyledText {
            width: root.field.width - root.field.leftPadding - root.field.rightPadding
            elide: Text.ElideRight
            text: root.prompt
            color: Appearance.colors.colSubtext
        }
    }
}
