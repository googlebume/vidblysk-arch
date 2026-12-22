import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import qs.modules.common
import qs.modules.common.widgets

TextField {
    id: filterField

    property alias colBackground: background.color
    property bool search: false // SearchField of the Apple mode: a magnifier and a clear button
    property bool focusRing: true // Only in the Apple mode. Turn off for a field that is always focused

    Layout.fillHeight: true
    implicitWidth: 200
    padding: 10

    placeholderTextColor: Appearance.colors.colSubtext
    color: Appearance.colors.colOnLayer1
    font {
        family: Appearance.font.family.main
        pixelSize: Appearance.font.pixelSize.small
        hintingPreference: Font.PreferFullHinting
        variableAxes: Appearance.font.variableAxes.main
    }
    renderType: Text.NativeRendering
    selectedTextColor: Appearance.colors.colOnSecondaryContainer
    selectionColor: Appearance.apple ? Appearance.colors.colPrimaryContainer : Appearance.colors.colSecondaryContainer

    states: State {
        when: Appearance.apple && filterField.search
        PropertyChanges {
            filterField.leftPadding: 34
            filterField.rightPadding: 32
        }
    }
    Loader {
        active: Appearance.apple && filterField.search
        anchors.fill: parent
        sourceComponent: Item {
            MaterialSymbol {
                x: 11
                anchors.verticalCenter: parent.verticalCenter
                text: "search"
                iconSize: Appearance.font.pixelSize.larger
                color: Appearance.colors.colSubtext
            }
            MaterialSymbol {
                visible: filterField.length > 0
                anchors.right: parent.right
                anchors.rightMargin: 9
                anchors.verticalCenter: parent.verticalCenter
                text: "cancel"
                fill: 1
                iconSize: Appearance.font.pixelSize.large
                color: Appearance.colors.colSubtext
                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -6
                    cursorShape: Qt.ArrowCursor
                    onClicked: {
                        filterField.clear();
                        filterField.forceActiveFocus();
                    }
                }
            }
        }
    }

    background: Rectangle {
        id: background
        color: Appearance.apple ? Appearance.colors.colFill : Appearance.colors.colLayer1
        radius: Appearance.rounding.full
        border.width: (Appearance.apple && filterField.focusRing && filterField.activeFocus) ? 2 : 0
        border.color: Appearance.colors.colPrimary
        GlassRim {
            strength: Appearance.m3colors.darkmode ? 0.3 : 0.45
        }
    }
    onPressed: event => Liquid.press(filterField, event.x, event.y)
    onReleased: Liquid.release(filterField)
}
