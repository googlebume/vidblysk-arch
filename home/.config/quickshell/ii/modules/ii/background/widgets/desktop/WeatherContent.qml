pragma ComponentBehavior: Bound
import qs.services
import qs.kit
import qs.modules.common
import QtQuick
import Quickshell

/** The temperature between the lowest and the highest of today; medium: also the next hours; large: also tomorrow, wind and so on. */
WidgetContent {
    id: root
    readonly property string city: options.city ?? ""
    readonly property var source: Weather.sourceOf(city)
    readonly property bool empty: !(source?.updatedAt > 0)
    readonly property bool lost: empty && (source?.failed ?? false)
    readonly property bool old: !empty && DateTime.clock.date.getTime() - source.updatedAt > Weather.fetchInterval * 2 + 60000
    readonly property var forecast: source?.forecast ?? Weather.noForecast
    readonly property var details: source?.data ?? Weather.blank
    readonly property bool small: size === "small"
    readonly property bool feelsLike: options.feelsLike ?? false
    readonly property real temperature: feelsLike ? forecast.feels : forecast.now
    // The nearest weather station has a name nobody knows, so the chosen name goes first
    readonly property string title: empty ? "Weather" : city.trim() || (Weather.gpsActive ? "" : Weather.city.trim()) || details.city
    readonly property real iconSize: Math.round(20 * Math.max(1, Theme.textScale)) // One size: each other one is another copy of the big font in memory
    function degrees(value: real): string { return `${Math.round(value)}°`.replace("-", "\u2212"); }
    function clock(time: var): string { // "07:57 AM"
        const parts = /^(\d+):(\d+) ([AP])M$/.exec(time);
        return parts ? Qt.locale().toString(new Date(2000, 0, 1, parts[1] % 12 + (parts[3] === "P" ? 12 : 0), parts[2]), Config.options.time.format) : String(time);
    }

    // Weather.qml asks for a city as long as somebody holds it
    property string held
    function hold(): void {
        const old = held;
        held = city;
        Weather.hold(held);
        Weather.drop(old);
    }
    onCityChanged: if (city !== held) hold()
    Component.onCompleted: if (city !== held) hold()
    Component.onDestruction: Weather.drop(held)

    loading: empty && !lost
    clickable: lost
    onClicked: Quickshell.execDetached([`${Directories.scriptPath}/settings.sh`, "widgets"])
    summary: lost ? Translation.tr("No weather data") : loading ? "" : `${title}, ${degrees(temperature)}, ${degrees(forecast.low)} – ${degrees(forecast.high)}`

    Column { // Neither a network nor a place
        visible: root.lost
        anchors.centerIn: parent
        width: parent.width
        spacing: Math.round(6 * Theme.textScale)
        SIcon { anchors.horizontalCenter: parent.horizontalCenter; name: "cloud_off"; size: root.iconSize; filled: true; renderType: Text.NativeRendering; color: root.secondary }
        SText { width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; text: Translation.tr("No weather data"); emphasized: true }
        SText { width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; text: Translation.tr("Check the city and the network"); font.pixelSize: root.smallText; color: root.secondary }
    }
    Item {
        id: head
        visible: !root.lost
        width: parent.width
        height: root.small ? parent.height : Math.round(62 * Theme.textScale)
        SText {
            id: name
            width: parent.width - icon.width - 6
            text: root.title
            style: "title3"
            emphasized: true
            elide: Text.ElideRight
        }
        SIcon {
            id: icon
            anchors { right: parent.right; verticalCenter: name.verticalCenter }
            name: Icons.getWeatherIcon(root.details.wCode) ?? "cloud"
            size: root.iconSize
            filled: true
            renderType: Text.NativeRendering
        }
        SText {
            id: now
            anchors { left: parent.left; top: name.bottom; topMargin: root.small ? Math.round(4 * Theme.textScale) : 0 }
            text: root.empty ? "00°" : root.degrees(root.temperature)
            font.pixelSize: Math.round((root.small ? 48 : 38) * Theme.textScale)
            font.letterSpacing: -1
            weight: 500
        }
        Column { // Under the number, or next to it
            anchors {
                left: root.small ? parent.left : now.right
                leftMargin: root.small ? 0 : root.margin * 2
                right: parent.right
                bottom: root.small ? parent.bottom : now.bottom
                bottomMargin: root.small ? 0 : (now.height - height) / 2
            }
            spacing: Math.round(3 * Theme.textScale)
            SText {
                visible: root.old || root.feelsLike
                width: parent.width
                text: root.old ? Translation.tr("Updated at %1").arg(Qt.locale().toString(new Date(root.source?.updatedAt ?? 0), Config.options.time.format)) : Translation.tr("Feels like, really %1").arg(root.degrees(root.forecast.now))
                font.pixelSize: root.smallText
                color: root.secondary
                elide: Text.ElideRight
            }
            Item { // SGauge has all its styles inside, too heavy for one line
                id: range
                readonly property real from: Math.min(root.forecast.low, root.forecast.now) // The forecast is sometimes wrong
                readonly property real to: Math.max(root.forecast.high, root.forecast.now, from + 1)
                visible: !root.old // The numbers of another day would only confuse
                width: parent.width
                height: low.height
                SText { id: low; text: root.degrees(range.from); font.pixelSize: root.smallText; color: root.secondary }
                SText { id: high; anchors.right: parent.right; text: root.degrees(range.to); font.pixelSize: root.smallText; color: root.secondary }
                Rectangle {
                    id: rail
                    anchors { left: low.right; leftMargin: 7; right: high.left; rightMargin: 7; verticalCenter: parent.verticalCenter }
                    height: 8
                    radius: height / 2
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0; color: Theme.cyan }
                        GradientStop { position: 0.33; color: Theme.green }
                        GradientStop { position: 0.67; color: Theme.yellow }
                        GradientStop { position: 1; color: Theme.orange }
                    }
                    Rectangle { // Now
                        x: (root.forecast.now - range.from) / (range.to - range.from) * (rail.width - rail.height) + (rail.height - width) / 2
                        anchors.verticalCenter: parent.verticalCenter
                        width: rail.height + 6
                        height: width
                        radius: width / 2
                        color: Theme.label
                        border { width: 3; color: Theme.groupedBg }
                    }
                }
            }
        }
    }
    Loader {
        id: hours
        active: !root.small
        visible: !root.lost
        anchors { left: parent.left; right: parent.right; top: head.bottom; topMargin: Math.round(8 * Theme.textScale) }
        sourceComponent: Row {
            id: row
            readonly property var next: Weather.hoursAfter(root.forecast.hours, DateTime.clock.date, 6)
            Repeater {
                model: 6
                Column {
                    id: hour
                    required property int index
                    readonly property var at: row.next[index] ?? null
                    visible: at !== null || root.empty
                    width: root.width / 6
                    spacing: Math.round(2 * Theme.textScale)
                    SText { anchors.horizontalCenter: parent.horizontalCenter; text: hour.at ? Qt.locale().toString(new Date(hour.at.at), "HH:mm") : "00:00"; font.pixelSize: root.smallText; color: root.secondary }
                    SIcon { anchors.horizontalCenter: parent.horizontalCenter; name: Icons.getWeatherIcon(hour.at?.wCode) ?? "cloud"; size: root.iconSize; filled: true; renderType: Text.NativeRendering }
                    SText { anchors.horizontalCenter: parent.horizontalCenter; text: hour.at ? root.degrees(root.feelsLike ? hour.at.feels : hour.at.temp) : "00°"; emphasized: true }
                }
            }
        }
    }
    Loader {
        active: root.size === "large"
        visible: !root.lost
        anchors { left: parent.left; right: parent.right; top: hours.bottom; topMargin: Math.round(12 * Theme.textScale); bottom: parent.bottom }
        sourceComponent: Item {
            Rectangle { width: parent.width; height: 1; color: Theme.separator }
            Item {
                id: tomorrow
                y: Math.round(10 * Theme.textScale)
                width: parent.width
                height: root.iconSize
                SText { anchors.verticalCenter: parent.verticalCenter; text: Translation.tr("Tomorrow"); emphasized: true }
                SIcon { id: later; anchors { right: ends.left; rightMargin: 8; verticalCenter: parent.verticalCenter } name: Icons.getWeatherIcon(root.forecast.tomorrow?.wCode) ?? "cloud"; size: root.iconSize; filled: true; renderType: Text.NativeRendering }
                SText { id: ends; anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: `${root.degrees(root.forecast.tomorrow?.low ?? 0)} – ${root.degrees(root.forecast.tomorrow?.high ?? 0)}`; emphasized: true }
            }
            Grid {
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                columns: 2
                rowSpacing: Math.round(8 * Theme.textScale)
                Repeater {
                    model: [
                        [Translation.tr("Wind"), root.details.wind], [Translation.tr("Humidity"), root.details.humidity],
                        [Translation.tr("Precipitation"), root.details.precip], [Translation.tr("Pressure"), root.details.press],
                        [Translation.tr("Sunrise"), root.clock(root.details.sunrise)], [Translation.tr("Sunset"), root.clock(root.details.sunset)]
                    ]
                    Column {
                        required property var modelData
                        width: root.width / 2
                        SText { width: parent.width; text: parent.modelData[0]; font.pixelSize: root.smallText; color: root.secondary; elide: Text.ElideRight }
                        SText { width: parent.width; text: root.empty ? "0000" : parent.modelData[1]; emphasized: true; elide: Text.ElideRight }
                    }
                }
            }
        }
    }
}
