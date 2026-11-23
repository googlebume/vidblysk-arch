pragma Singleton
pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Io
import QtQuick
import QtPositioning

import qs.modules.common

Singleton {
    id: root
    // 10 minute
    readonly property int fetchInterval: Config.options.bar.weather.fetchInterval * 60 * 1000
    readonly property string city: Config.options.bar.weather.city
    readonly property bool useUSCS: Config.options.bar.weather.useUSCS
    readonly property bool gpsActive: Config.options.bar.weather.enableGPS
    readonly property bool located: gpsActive && location.valid // Until then, and without GPS, the city is used

    onUseUSCSChanged: {
        root.getData();
    }
    onCityChanged: {
        root.getData();
    }
    onGpsActiveChanged: root.followPosition()

    property var location: ({
        valid: false,
        lat: 0,
        long: 0
    })

    property var data: blank
    readonly property var blank: ({
        uv: 0,
        humidity: 0,
        sunrise: 0,
        sunset: 0,
        windDir: 0,
        wCode: 0,
        city: 0,
        wind: 0,
        precip: 0,
        visib: 0,
        press: 0,
        temp: 0,
        tempFeelsLike: 0,
        lastRefresh: 0,
    })
    // Of the same answer, for the widgets of the desktop. Degrees are numbers in the chosen units
    property var forecast: noForecast
    property real updatedAt: 0 // ms, 0: nothing has come yet
    property bool failed: false // The last request
    readonly property var noForecast: ({ now: 0, feels: 0, low: 0, high: 0, tomorrow: null, hours: [] }) // tomorrow: { low, high, wCode }, hours: { at: ms, temp, feels, wCode }, every 3 hours of today and tomorrow
    function hoursAfter(hours: var, from: date, count: int): var {
        return hours.filter(hour => hour.at > from.getTime()).slice(0, count);
    }

    // Other cities, of widgets that have their own. A user of one calls hold(city) and later drop(city), and reads sourceOf(city): it has
    // `data`, `forecast`, `updatedAt` and `failed`, as this singleton. Several with the same city share one request
    property var others: ({}) // By keyOf(city): { source, users }
    readonly property string ownKey: gpsActive ? "" : keyOf(city)
    function keyOf(city: string): string { return city.trim().replace(/\s+/g, " ").toLowerCase(); }
    function sourceOf(city: string): var {
        const key = keyOf(city);
        return key === "" || key === ownKey ? root : others[key]?.source ?? null;
    }
    function hold(city: string): void {
        const key = keyOf(city);
        if (key === "") return;
        const old = others[key];
        others = Object.assign({}, others, { [key]: { source: old?.source ?? otherCity.createObject(root, { key, city }), users: (old?.users ?? 0) + 1 } });
    }
    function drop(city: string): void {
        const key = keyOf(city), left = Object.assign({}, others), old = left[key];
        if (!old) return;
        if (old.users > 1) left[key] = { source: old.source, users: old.users - 1 };
        else delete left[key];
        others = left;
        if (old.users <= 1) old.source.destroy();
    }
    Component {
        id: otherCity
        Scope {
            id: other
            required property string key
            required property string city
            property var data: root.blank
            property var forecast: root.noForecast
            property real updatedAt: 0
            property bool failed: false
            readonly property bool units: root.useUSCS
            onUnitsChanged: wait.restart()
            Process {
                id: request
                stdout: StdioCollector {
                    onStreamFinished: root.accept(other, text)
                }
            }
            Timer { // The city may still be being typed
                id: wait
                interval: 600
                running: true
                onTriggered: if (other.key !== root.ownKey) request.exec(root.commandFor(root.formatCityName(other.city)))
            }
            Timer {
                running: other.key !== root.ownKey
                repeat: true
                interval: other.failed ? 60000 : root.fetchInterval
                onTriggered: request.exec(root.commandFor(root.formatCityName(other.city)))
            }
            readonly property bool own: key === root.ownKey
            onOwnChanged: if (!own) wait.restart()
        }
    }

    function accept(target: var, text: string): void {
        try {
            const answer = JSON.parse(text || "null");
            target.failed = !answer?.current;
            if (target.failed) return;
            target.data = refineData(answer);
            target.forecast = forecastOf(answer);
            target.updatedAt = Date.now();
        } catch (e) {
            target.failed = true;
            console.error(`[WeatherService] ${e.message}`);
        }
    }
    function forecastOf(answer: var): var {
        const unit = root.useUSCS ? "F" : "C", hours = [], [today, tomorrow] = answer.days ?? [];
        for (const day of answer.days ?? []) {
            const [year, month, date] = day.date.split("-").map(Number);
            for (const hour of day.hourly) // time: "0", "300" … "2100"
                hours.push({ at: new Date(year, month - 1, date, Number(hour.time) / 100).getTime(), temp: Number(hour[`temp${unit}`]), feels: Number(hour[`FeelsLike${unit}`]), wCode: hour.weatherCode });
        }
        return {
            now: Number(answer.current[`temp_${unit}`]),
            feels: Number(answer.current[`FeelsLike${unit}`]),
            low: Number(today?.[`mintemp${unit}`] ?? 0),
            high: Number(today?.[`maxtemp${unit}`] ?? 0),
            tomorrow: tomorrow ? { low: Number(tomorrow[`mintemp${unit}`]), high: Number(tomorrow[`maxtemp${unit}`]), wCode: tomorrow.hourly[4]?.weatherCode } : null, // At noon
            hours
        };
    }

    function refineData(data) {
        let temp = {};
        temp.uv = data?.current?.uvIndex || 0;
        temp.humidity = (data?.current?.humidity || 0) + "%";
        temp.sunrise = data?.astronomy?.sunrise || "0.0";
        temp.sunset = data?.astronomy?.sunset || "0.0";
        temp.windDir = data?.current?.winddir16Point || "N";
        temp.wCode = data?.current?.weatherCode || "113";
        temp.city = data?.location?.areaName[0]?.value || "City";
        temp.temp = "";
        temp.tempFeelsLike = "";
        if (root.useUSCS) {
            temp.wind = (data?.current?.windspeedMiles || 0) + " mph";
            temp.precip = (data?.current?.precipInches || 0) + " in";
            temp.visib = (data?.current?.visibilityMiles || 0) + " m";
            temp.press = (data?.current?.pressureInches || 0) + " psi";
            temp.temp += (data?.current?.temp_F || 0);
            temp.tempFeelsLike += (data?.current?.FeelsLikeF || 0);
            temp.temp += "°F";
            temp.tempFeelsLike += "°F";
        } else {
            temp.wind = (data?.current?.windspeedKmph || 0) + " km/h";
            temp.precip = (data?.current?.precipMM || 0) + " mm";
            temp.visib = (data?.current?.visibility || 0) + " km";
            temp.press = (data?.current?.pressure || 0) + " hPa";
            temp.temp += (data?.current?.temp_C || 0);
            temp.tempFeelsLike += (data?.current?.FeelsLikeC || 0);
            temp.temp += "°C";
            temp.tempFeelsLike += "°C";
        }
        temp.lastRefresh = DateTime.time + " • " + DateTime.date;
        return temp;
    }

    function getData() {
        const place = root.gpsActive && root.location.valid ? `${root.location.lat},${root.location.long}` : formatCityName(root.city);
        fetcher.exec(commandFor(place)); // Anew: the place may have changed while it was running
    }
    function commandFor(place: string): var {
        // The place is an argument and never a part of the script: a name of a city must not run anything
        return ["bash", "-c", `curl -s --max-time 30 "wttr.in/$1?format=j1" | jq -c '{current: .current_condition[0], location: .nearest_area[0], astronomy: .weather[0].astronomy[0],
            days: [.weather[0:2][] | {date, maxtempC, maxtempF, mintempC, mintempF, hourly: [.hourly[] | {time, tempC, tempF, FeelsLikeC, FeelsLikeF, weatherCode}]}]}'`, "weather", place];
    }

    function formatCityName(cityName) {
        return cityName.trim().split(/\s+/).map(encodeURIComponent).join('+');
    }

    Component.onCompleted: root.followPosition()
    function followPosition(): void {
        if (!root.gpsActive) {
            if (positionSource.active) positionSource.stop();
            return;
        }
        if (root.location.valid) root.getData();
        console.info("[WeatherService] Starting the GPS service.");
        positionSource.start();
    }

    Process {
        id: fetcher
        stdout: StdioCollector {
            onStreamFinished: root.accept(root, text)
        }
    }

    PositionSource {
        id: positionSource
        updateInterval: root.fetchInterval

        onPositionChanged: {
            // update the location if the given location is valid
            // if it fails getting the location, use the last valid location
            if (position.latitudeValid && position.longitudeValid) {
                root.location = { valid: true, lat: position.coordinate.latitude, long: position.coordinate.longitude };
                // console.info(`📍 Location: ${position.coordinate.latitude}, ${position.coordinate.longitude}`);
                root.getData();
            } else {
                console.error("[WeatherService] Failed to get the GPS location.");
            }
        }

        onValidityChanged: {
            if (!positionSource.valid) {
                positionSource.stop();
                root.location = { valid: false, lat: 0, long: 0 };
                Quickshell.execDetached(["notify-send", Translation.tr("Weather Service"), Translation.tr("Cannot find a GPS service. Using the fallback method instead."), "-a", "Shell"]);
                console.error("[WeatherService] Could not aquire a valid backend plugin.");
            }
        }
    }

    Timer {
        running: !root.located
        repeat: true
        interval: root.fetchInterval
        triggeredOnStart: true
        onTriggered: root.getData()
    }
    Timer { // At login the network comes later than the shell
        running: root.failed
        repeat: true
        interval: 60000
        onTriggered: root.getData()
    }
}
