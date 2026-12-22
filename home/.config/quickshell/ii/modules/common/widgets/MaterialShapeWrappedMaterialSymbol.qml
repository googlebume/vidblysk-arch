pragma ComponentBehavior: Bound
import QtQuick
import qs.modules.common
import qs.modules.common.widgets

Item {
    id: root
    property alias text: symbol.text
    property alias iconSize: symbol.iconSize
    property alias font: symbol.font
    property alias colSymbol: symbol.color
    property real padding: 6

    property color color: Appearance.colors.colSecondaryContainer
    colSymbol: Appearance.colors.colOnSecondaryContainer
    property var shape: MaterialShape.Shape.Clover4Leaf // The Apple mode always has a circle
    property double implicitSize: Math.max(symbol.implicitWidth, symbol.implicitHeight) + padding * 2
    implicitWidth: implicitSize
    implicitHeight: implicitSize

    Loader {
        anchors.fill: parent
        sourceComponent: Appearance.apple ? circle : materialShape
    }
    Component {
        id: circle
        Rectangle {
            radius: Math.min(width, height) / 2
            color: root.color
        }
    }
    Component {
        id: materialShape
        MaterialShape {
            shape: root.shape
            implicitSize: root.implicitSize
            color: root.color
        }
    }

    MaterialSymbol {
        id: symbol
        anchors.centerIn: parent
        color: root.colSymbol
    }
}
