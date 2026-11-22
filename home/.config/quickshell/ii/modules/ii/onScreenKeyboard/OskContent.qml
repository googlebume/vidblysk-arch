import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.kit
import "layouts.js" as Layouts

Item {
    id: root
    property real keyRadius: Theme.radius.control
    property var layouts: Layouts.byName
    // The setting is written only when the layout changes, so with several of them the current one is asked for
    readonly property string wantedLayoutName: HyprlandXkb.layoutCodes.length > 1 ? HyprlandXkb.currentLayoutName.split(" (")[0] : Config.options?.osk.layout ?? ""
    property var activeLayoutName: layouts.hasOwnProperty(wantedLayoutName) ? wantedLayoutName : Layouts.defaultLayout
    property var currentLayout: layouts[activeLayoutName]

    implicitWidth: keyRows.implicitWidth
    implicitHeight: keyRows.implicitHeight

    ColumnLayout {
        id: keyRows
        anchors.fill: parent
        spacing: 5

        Repeater {
            model: root.currentLayout.keys

            delegate: RowLayout {
                id: keyRow
                required property var modelData
                spacing: 5

                Repeater {
                    model: keyRow.modelData
                    // A normal key looks like this: {label: "a", labelShift: "A", shape: "normal", keycode: 30, type: "normal"}
                    delegate: OskKey {
                        required property var modelData
                        keyData: modelData
                        radius: root.keyRadius
                    }
                }
            }
        }
    }
}
