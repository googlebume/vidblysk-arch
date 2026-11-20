pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.ii.bar
import qs.services
import qs.kit

BarButton { // Hover: the weather, right click: ask for it again
    id: root
    property color colText: Appearance.colors.colOnLayer1
    label: `${Translation.tr("Weather")}: ${Weather.data?.temp ?? "--°"}`

    onRightClicked: {
        Weather.getData();
        Quickshell.execDetached(["notify-send",
            Translation.tr("Weather"),
            Translation.tr("Updating the weather"),
            "-a", Translation.tr("Shell")
        ]);
    }

    Row {
        height: parent.height
        spacing: 4
        SIcon {
            anchors.verticalCenter: parent.verticalCenter
            name: Icons.getWeatherIcon(Weather.data.wCode) ?? "cloud"
            size: Appearance.font.pixelSize.large
            color: root.colText
        }
        SText {
            anchors.verticalCenter: parent.verticalCenter
            style: "body"
            font.pixelSize: Appearance.font.pixelSize.small
            color: root.colText
            text: Weather.data?.temp ?? "--°"
        }
    }

    WeatherPopup {
        hoverTarget: root
    }
}
