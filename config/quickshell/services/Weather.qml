// Open-Meteo weather (no API key). Off until a location is configured in Settings
// (city name, resolved with Open-Meteo's geocoder, or latitude/longitude).
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    readonly property bool enabled: Settings.data.weather.enabled
    property bool ready: false
    property real temp: 0
    property real feelsLike: 0
    property int humidity: 0
    property real wind: 0
    property int code: 0
    property bool isDay: true
    property var daily: []      // [{ date, code, max, min }]
    property string place: ""
    readonly property string unit: Settings.data.weather.fahrenheit ? "°F" : "°C"

    // WMO weather codes -> Material Symbols glyph + description
    function glyph(c, day) {
        if (c === 0) return day ? "clear_day" : "clear_night";
        if (c <= 2) return day ? "partly_cloudy_day" : "partly_cloudy_night";
        if (c === 3) return "cloud";
        if (c <= 48) return "foggy";
        if (c <= 57) return "rainy_light";
        if (c <= 67) return "rainy";
        if (c <= 77) return "weather_snowy";
        if (c <= 82) return "rainy_heavy";
        if (c <= 86) return "snowing_heavy";
        return "thunderstorm";
    }
    function describe(c) {
        const d = { 0: "Clear", 1: "Mostly clear", 2: "Partly cloudy", 3: "Overcast", 45: "Fog", 48: "Rime fog",
                    51: "Light drizzle", 53: "Drizzle", 55: "Heavy drizzle", 61: "Light rain", 63: "Rain", 65: "Heavy rain",
                    66: "Freezing rain", 67: "Freezing rain", 71: "Light snow", 73: "Snow", 75: "Heavy snow", 77: "Snow grains",
                    80: "Showers", 81: "Showers", 82: "Violent showers", 85: "Snow showers", 86: "Snow showers",
                    95: "Thunderstorm", 96: "Thunderstorm, hail", 99: "Thunderstorm, hail" };
        return d[c] ?? "—";
    }

    function refresh() {
        if (!enabled) return;
        const w = Settings.data.weather;
        if (w.city && (!w.latitude && !w.longitude)) {
            geo.command = ["curl", "-sf", "--max-time", "10", "https://geocoding-api.open-meteo.com/v1/search?count=1&name=" + encodeURIComponent(w.city)];
            geo.running = true;
            return;
        }
        if (!w.latitude && !w.longitude) return;
        const units = w.fahrenheit ? "&temperature_unit=fahrenheit&wind_speed_unit=mph" : "";
        fetch.command = ["curl", "-sf", "--max-time", "10",
            `https://api.open-meteo.com/v1/forecast?latitude=${w.latitude}&longitude=${w.longitude}` +
            "&current=temperature_2m,apparent_temperature,relative_humidity_2m,wind_speed_10m,weather_code,is_day" +
            "&daily=weather_code,temperature_2m_max,temperature_2m_min&forecast_days=5&timezone=auto" + units];
        fetch.running = true;
    }

    Timer { running: root.enabled; repeat: true; triggeredOnStart: true; interval: 30 * 60 * 1000; onTriggered: root.refresh() }
    Connections {
        target: Settings.data.weather
        function onCityChanged() { Settings.data.weather.latitude = 0; Settings.data.weather.longitude = 0; root.refresh(); }
        function onEnabledChanged() { root.refresh(); }
        function onFahrenheitChanged() { root.refresh(); }
    }

    Process {
        id: geo
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const r = JSON.parse(text).results?.[0];
                    if (!r) return;
                    root.place = r.name;
                    Settings.data.weather.latitude = r.latitude;
                    Settings.data.weather.longitude = r.longitude;
                    root.refresh();
                } catch (e) {}
            }
        }
    }
    Process {
        id: fetch
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(text);
                    const c = d.current;
                    root.temp = c.temperature_2m; root.feelsLike = c.apparent_temperature;
                    root.humidity = c.relative_humidity_2m; root.wind = c.wind_speed_10m;
                    root.code = c.weather_code; root.isDay = c.is_day === 1;
                    root.daily = d.daily.time.map((t, i) => ({ date: t, code: d.daily.weather_code[i],
                        max: d.daily.temperature_2m_max[i], min: d.daily.temperature_2m_min[i] }));
                    if (!root.place) root.place = Settings.data.weather.city || d.timezone?.split("/").pop()?.replace("_", " ") || "";
                    root.ready = true;
                } catch (e) { console.warn("weather:", e); }
            }
        }
    }
}
