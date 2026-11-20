pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.SystemTray
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.kit

Item {
    id: root
    property color colTint: ColorUtils.transparentize(Appearance.colors.colOnLayer0, 0.9)
    property color colIcon: Appearance.colors.colOnLayer2
    implicitWidth: gridLayout.implicitWidth
    implicitHeight: gridLayout.implicitHeight
    property bool vertical: false
    property bool invertSide: false
    property bool trayOverflowOpen: false
    property bool showSeparator: true
    property bool showOverflowMenu: true

    property list<var> pinnedItems: TrayService.pinnedItems
    property list<var> unpinnedItems: TrayService.unpinnedItems
    onUnpinnedItemsChanged: if (unpinnedItems.length === 0) trayOverflowOpen = false
    onVisibleChanged: if (!visible) trayOverflowOpen = false

    onTrayOverflowOpenChanged: if (trayOverflowOpen) GlobalStates.closePopups("")
    Connections {
        target: GlobalStates
        function onPopupOpenChanged() { if (GlobalStates.popupOpen) root.trayOverflowOpen = false; }
    }
    Connections {
        target: GlobalFocusGrab
        enabled: root.trayOverflowOpen
        function onDismissed() { root.trayOverflowOpen = false; }
    }

    GridLayout {
        id: gridLayout
        columns: root.vertical ? 1 : -1
        anchors.fill: parent
        rowSpacing: 8
        columnSpacing: 15

        BarButton {
            id: trayOverflowButton
            visible: root.showOverflowMenu && root.unpinnedItems.length > 0
            toggled: root.trayOverflowOpen
            ink: root.colIcon
            label: Translation.tr("More apps")
            Layout.alignment: Qt.AlignCenter
            implicitWidth: 24
            horizontalPadding: 0
            onPressed: root.trayOverflowOpen = !root.trayOverflowOpen

            SIcon {
                anchors.fill: parent
                size: Appearance.font.pixelSize.larger
                name: "expand_more"
                color: root.colIcon
                rotation: (root.trayOverflowOpen ? 180 : 0) - (90 * root.vertical) + (180 * root.invertSide)
                Behavior on rotation { SSpring { dampingFraction: 0.8 } }
            }

            StyledPopup {
                hoverTarget: trayOverflowButton
                wanted: root.trayOverflowOpen && root.unpinnedItems.length > 0
                dismissable: true

                GridLayout {
                    anchors.centerIn: parent
                    columns: Math.ceil(Math.sqrt(root.unpinnedItems.length))
                    columnSpacing: 10
                    rowSpacing: 10

                    Repeater {
                        model: root.unpinnedItems

                        delegate: SysTrayItem {
                            required property SystemTrayItem modelData
                            item: modelData
                        }
                    }
                }
            }
        }

        Repeater {
            model: ScriptModel {
                values: root.pinnedItems
            }

            delegate: SysTrayItem {
                required property SystemTrayItem modelData
                item: modelData
                tint: root.colTint
                Layout.alignment: Qt.AlignCenter
            }
        }

        SText {
            Layout.alignment: Qt.AlignVCenter | Qt.AlignHCenter
            level: "secondary"
            style: "title2"
            text: "•"
            visible: root.showSeparator && SystemTray.items.values.length > 0
        }
    }
}
