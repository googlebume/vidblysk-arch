import QtQuick
import qs.kit

/**
 * Shows and hides its single child by the width, or by the height if `vertical`.
 */
Item {
    id: root
    property bool reveal
    property bool vertical: false
    clip: true

    implicitWidth: (reveal || vertical) ? childrenRect.width : 0
    implicitHeight: (reveal || !vertical) ? childrenRect.height : 0
    visible: reveal || (implicitWidth > 0 && !vertical) || (implicitHeight > 0 && vertical)

    Behavior on implicitWidth {
        enabled: !vertical
        SSpring {}
    }
    Behavior on implicitHeight {
        enabled: vertical
        SSpring {}
    }
}
