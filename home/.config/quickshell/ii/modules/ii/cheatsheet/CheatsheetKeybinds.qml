pragma ComponentBehavior: Bound

import qs.kit
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import Quickshell

Item {
    id: root
    property real padding: 4
    implicitWidth: (QsWindow.window?.screen?.width ?? 0) * 0.7
    implicitHeight: (QsWindow.window?.screen?.height ?? 0) * 0.7

    function scroll(by: real): void { slide.to = Math.max(0, Math.min(flickable.contentWidth - flickable.width, (slide.running ? slide.to : flickable.contentX) + by)); slide.restart(); }
    NumberAnimation { id: slide; target: flickable; property: "contentX"; duration: Theme.duration(200); easing.type: Easing.OutCubic }

    StyledFlickable {
        id: flickable
        clip: true
        anchors.fill: parent
        anchors.margins: Theme.radius.small
        contentHeight: height
        contentWidth: flow.implicitWidth
        Flow {
            id: flow
            height: flickable.height
            flow: Flow.TopToBottom
            spacing: 10
            Repeater {
                model: [...HyprlandKeybinds.keybindCategories, ""]
                delegate: CheatsheetKeybindsCategory {
                    required property var modelData
                    categoryName: modelData
                }
            }
        }
    }

    ScrollEdgeFade {
        target: flickable
        vertical: false
        color: Appearance.colors.colLayer0Base
        transparency: Appearance.glass.cheatsheet.transparency
    }
}
