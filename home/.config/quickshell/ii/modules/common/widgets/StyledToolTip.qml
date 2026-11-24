import QtQuick
import QtQuick.Controls
import qs.kit
import "../../../kit/SHelpTag.js" as Shared

/**
 * .help("…") that may leave the shape of its window's content: a Qt popup with the look and the timing of SHelpTag.
 * There is one in almost every button, so its content is made when the pointer comes.
 */
ToolTip {
    id: root
    property bool extraVisibleCondition: true
    property bool alternativeVisibleCondition: false
    readonly property bool internalVisibleCondition: (extraVisibleCondition && (parent?.hovered ?? true)) || alternativeVisibleCondition

    // A dragged slider asks for it at once. After one was shown, that of a neighbour comes without a pause
    onInternalVisibleConditionChanged: {
        delay = parent?.hovered === undefined && !alternativeVisibleCondition || Date.now() - Shared.hiddenAt < 400 ? 0 : 900;
        visible = internalVisibleCondition && text !== "";
    }
    Component.onCompleted: if (internalVisibleCondition) visible = true
    onClosed: Shared.hiddenAt = Date.now()
    delay: 0
    padding: 0
    background: null
    contentItem: Loader {
        active: root.internalVisibleCondition || root.visible
        sourceComponent: StyledToolTipContent { text: root.text; shown: true }
    }
    enter: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.duration(90) } }
    exit: Transition { NumberAnimation { property: "opacity"; to: 0; duration: Theme.duration(140) } }
}
