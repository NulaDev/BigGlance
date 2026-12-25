import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasma5support as P5Support
import "palettes.js" as Palettes
import "sun.js" as Sun

PlasmoidItem {
    id: root

    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    readonly property var cfg: Plasmoid.configuration
    signal chimeRequested()

    // ═════════════ time ═════════════
    property var now: new Date()

    Timer {
        id: tick
        interval: 10
        running: true
        repeat: false
        onTriggered: {
            root.now = new Date()
            interval = Math.max(20, 1005 - root.now.getMilliseconds())
            restart()
        }
    }

    readonly property bool use24h: cfg.hourFormat === 1 ? true
                                 : cfg.hourFormat === 2 ? false
                                 : !/a/i.test(Qt.locale().timeFormat(Locale.ShortFormat))

    function pad2(n) { return n < 10 ? "0" + n : String(n) }

    readonly property int hh: now.getHours()
    readonly property int ss: now.getSeconds()
    readonly property real hourF: hh + now.getMinutes() / 60
    readonly property string hourStr: {
        const v = use24h ? hh : (hh % 12 || 12)
        return (use24h || cfg.leadingZero) ? pad2(v) : String(v)
    }
    readonly property string minStr: pad2(now.getMinutes())
    readonly property string secStr: pad2(ss)
    readonly property string ampm: hh < 12 ? (Qt.locale().amText || "AM") : (Qt.locale().pmText || "PM")

    function fmtTime(when) {
        const d = new Date(when)
        const h = d.getHours()
        return use24h ? pad2(h) + ":" + pad2(d.getMinutes())
                      : (h % 12 || 12) + ":" + pad2(d.getMinutes()) + " " + (h < 12 ? "AM" : "PM")
    }

    function isoWeek(d) {
        const t = new Date(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()))
        const day = t.getUTCDay() || 7
        t.setUTCDate(t.getUTCDate() + 4 - day)
        const y0 = new Date(Date.UTC(t.getUTCFullYear(), 0, 1))
        return Math.ceil(((t - y0) / 86400000 + 1) / 7)
    }

    function inRange(h, a, b) { return a <= b ? (h >= a && h < b) : (h >= a || h < b) }

    // smooth seconds line
    property real barProgress: 0
    NumberAnimation { id: barAnim; target: root; property: "barProgress"; easing.type: Easing.Linear }
    onNowChanged: {
        barAnim.stop()
        if (ss === 0) barProgress = 0
        barAnim.to = (ss + 1) / 60
        barAnim.duration = Math.max(50, 1000 - now.getMilliseconds())
        barAnim.start()
        if (cfg.hourChime && now.getMinutes() === 0 && ss === 0 && !swActive) chimeRequested()
    }

    readonly property real dayProgress: {
        const a = cfg.dayStart
        let b = cfg.dayEnd
        if (b <= a) b += 24
        let h = hourF + ss / 3600
        if (h < a) h += 24
        return Math.max(0, Math.min(1, (h - a) / (b - a)))
    }

    // ═════════════ stopwatch ═════════════
    property bool swActive: false
    property bool swRunning: false
    property real swStart: 0
    property real swAccum: 0
    property real swNow: 0
    Timer { interval: 41; repeat: true; running: root.swRunning; onTriggered: root.swNow = Date.now() }
    readonly property real swElapsed: swAccum + (swRunning ? Math.max(0, swNow - swStart) : 0)
    readonly property bool swLong: swElapsed >= 3600000

    function swEnter() { swAccum = 0; swStart = Date.now(); swNow = swStart; swRunning = true; swActive = true }
    function swExit() { swActive = false; swRunning = false; swAccum = 0 }
    function swToggle() {
        if (swRunning) { swAccum += Date.now() - swStart; swRunning = false }
        else { swStart = Date.now(); swNow = swStart; swRunning = true }
    }

    readonly property string dispA: !swActive ? hourStr
        : swLong ? pad2(Math.floor(swElapsed / 3600000) % 100) : pad2(Math.floor(swElapsed / 60000) % 60)
    readonly property string dispB: !swActive ? minStr
        : swLong ? pad2(Math.floor(swElapsed / 60000) % 60) : pad2(Math.floor(swElapsed / 1000) % 60)
    readonly property string dispSmall: !swActive ? secStr
        : swLong ? pad2(Math.floor(swElapsed / 1000) % 60) : pad2(Math.floor(swElapsed / 10) % 100)

    // ═════════════ shell helper (file reads, commands) ═════════════
    P5Support.DataSource {
        id: exec
        engine: "executable"
        connectedSources: []
        onNewData: (sourceName, data) => {
            disconnectSource(sourceName)
            const out = data["stdout"] || ""
            if (sourceName.indexOf("#glance-wall") >= 0) root.wallpaperPath = out.trim()
        }
    }
    function run(cmd, tag) { exec.connectSource(cmd + " #" + tag + " " + Date.now()) }
    function shPath(p) { return '"' + String(p || "").replace(/^~/, "$HOME").replace(/"/g, "") + '"' }
    function parseJson(text) {
        try { return text.trim().length ? JSON.parse(text) : ({}) } catch (e) { return ({}) }
    }
    function runCommand(cmd) { run("(" + cmd + ") >/dev/null 2>&1 &", "glance-cmd") }

    // ═════════════ weather ═════════════
    property var weather: null
    property var geo: null

    function getJson(url, cb) {
        const x = new XMLHttpRequest()
        x.onreadystatechange = () => {
            if (x.readyState !== XMLHttpRequest.DONE) return
            if (x.status === 200) { try { cb(JSON.parse(x.responseText)) } catch (e) {} }
        }
        x.open("GET", url)
        x.send()
    }

    function wmoIcon(c, day) {
        if (c === 0) return day ? "weather-clear" : "weather-clear-night"
        if (c <= 2) return day ? "weather-few-clouds" : "weather-few-clouds-night"
        if (c === 3) return "weather-overcast"
        if (c === 45 || c === 48) return "weather-fog"
        if (c >= 51 && c <= 57) return "weather-showers-scattered"
        if (c >= 61 && c <= 67) return "weather-showers"
        if (c >= 71 && c <= 77) return "weather-snow"
        if (c >= 80 && c <= 82) return "weather-showers"
        if (c >= 85 && c <= 86) return "weather-snow-scattered"
        if (c >= 95) return "weather-storm"
        return "weather-few-clouds"
    }
    function wmoText(c) {
        if (c === 0) return i18n("Clear")
        if (c <= 2) return i18n("Partly cloudy")
        if (c === 3) return i18n("Overcast")
        if (c === 45 || c === 48) return i18n("Fog")
        if (c >= 51 && c <= 57) return i18n("Drizzle")
        if (c >= 61 && c <= 67) return i18n("Rain")
        if (c >= 71 && c <= 77) return i18n("Snow")
        if (c >= 80 && c <= 82) return i18n("Showers")
        if (c >= 85 && c <= 86) return i18n("Snow showers")
        if (c >= 95) return i18n("Thunderstorm")
        return ""
    }

    function refreshWeather() {
        if (!cfg.showWeather) { weather = null; return }
        const city = String(cfg.weatherCity || "").trim()
        if (!city) { weather = null; return }
        if (geo && geo.city === city) { fetchForecast(); return }
        getJson("https://geocoding-api.open-meteo.com/v1/search?count=1&name=" + encodeURIComponent(city), r => {
            if (r && r.results && r.results.length) {
                const g = r.results[0]
                geo = { city: city, lat: g.latitude, lon: g.longitude, name: g.name }
                fetchForecast()
            }
        })
    }

    function fetchForecast() {
        if (!geo) return
        const f = cfg.weatherUnit === 1
        getJson("https://api.open-meteo.com/v1/forecast?latitude=" + geo.lat + "&longitude=" + geo.lon
                + "&current=temperature_2m,weather_code,is_day&daily=temperature_2m_max,temperature_2m_min"
                + "&forecast_days=1&timezone=auto" + (f ? "&temperature_unit=fahrenheit" : ""), r => {
            if (!r || !r.current) return
            const c = r.current
            weather = {
                temp: Math.round(c.temperature_2m),
                unit: f ? "°F" : "°C",
                icon: wmoIcon(c.weather_code, c.is_day === 1),
                text: wmoText(c.weather_code),
                hi: r.daily ? Math.round(r.daily.temperature_2m_max[0]) : null,
                lo: r.daily ? Math.round(r.daily.temperature_2m_min[0]) : null,
                place: geo.name
            }
        })
    }

    Timer {
        interval: 15 * 60000
        repeat: true
        running: root.cfg.showWeather
        triggeredOnStart: true
        onTriggered: root.refreshWeather()
    }

    // ═════════════ second time zone (Plasma time engine) ═════════════
    P5Support.DataSource {
        id: tzSource
        engine: "time"
        interval: 60000
        connectedSources: root.cfg.secondTimezone ? [root.cfg.secondTimezone] : []
    }
    readonly property string tzText: {
        const tz = cfg.secondTimezone
        const d = tz ? tzSource.data[tz] : null
        if (!d || d["Offset"] === undefined) return ""
        const shifted = new Date(now.getTime() + d["Offset"] * 1000 + now.getTimezoneOffset() * 60000)
        const city = d["Timezone City"] || tz
        return city + "  " + fmtTime(shifted)
    }

    // ═════════════ wallpaper accent ═════════════
    property string wallpaperPath: ""
    Timer {
        interval: 120000
        repeat: true
        running: root.cfg.accentSource === 2
        triggeredOnStart: true
        onTriggered: root.run(`f=$(grep -m1 '^Image=' "$HOME/.config/plasma-org.kde.plasma.desktop-appletsrc" | cut -d= -f2- | sed 's|^file://||'); if [ -d "$f" ]; then f=$(find "$f" -type f \\( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \\) | sort | tail -n 1); fi; printf '%s' "$f"`, "glance-wall")
    }
    Kirigami.ImageColors {
        id: wallColors
        source: root.wallpaperPath ? "file://" + root.wallpaperPath : ""
    }
    onWallpaperPathChanged: if (wallpaperPath) wallColors.update()

    // ═════════════ optional helpers (loaded only when enabled) ═════════════
    Loader {
        id: busyLoader
        active: root.cfg.busyMode > 0
        source: "WindowWatcher.qml"
        onLoaded: {
            item.mode = Qt.binding(() => root.cfg.busyMode)
            item.screenGeometry = Qt.binding(() => Plasmoid.containment ? Plasmoid.containment.screenGeometry : Qt.rect(0, 0, 0, 0))
        }
    }
    readonly property bool windowsBusy: cfg.busyMode > 0 && busyLoader.item ? busyLoader.item.busy : false

    Loader {
        id: npLoader
        active: root.cfg.showNowPlaying
        source: "NowPlaying.qml"
    }
    readonly property bool npPlaying: npLoader.item ? npLoader.item.playing : false
    readonly property string npText: {
        if (!npLoader.item) return ""
        const t = npLoader.item.title, a = npLoader.item.artist
        return a && t ? t + "  —  " + a : (t || a)
    }

    // night: either fixed hours, or from sunset (+ offset) until sunrise, calculated locally
    readonly property var sunToday: cfg.nightSchedule === 1 ? Sun.times(now, Number(cfg.nightLat), Number(cfg.nightLon)) : null
    readonly property bool nightAdaptive: cfg.nightSchedule === 1 && !!sunToday
    readonly property real nightStartMs: nightAdaptive ? sunToday.set.getTime() + cfg.nightOffset * 60000 : 0
    readonly property bool nightActive: cfg.nightMode && (nightAdaptive
        ? (now.getTime() >= nightStartMs || now.getTime() < sunToday.rise.getTime())
        : inRange(hourF, cfg.nightStart, cfg.nightEnd))

    // ═════════════ colours ═════════════
    function vivid(c) {
        const h = c.hslHue < 0 ? 0.6 : c.hslHue
        return Qt.hsla(h, Math.max(0.55, c.hslSaturation), Math.min(0.75, Math.max(0.55, c.hslLightness)), 1)
    }
    function shifted(c, dh, dl) {
        const h = c.hslHue < 0 ? 0.6 : c.hslHue
        return Qt.hsla((h + dh + 1) % 1, Math.max(0.5, c.hslSaturation),
                       Math.min(0.82, Math.max(0.5, c.hslLightness + (dl || 0))), 1)
    }
    function hexc(h) {
        return Qt.rgba(parseInt(h.substr(1, 2), 16) / 255, parseInt(h.substr(3, 2), 16) / 255,
                       parseInt(h.substr(5, 2), 16) / 255, 1)
    }
    function mix(a, b, t) { return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, 1) }

    readonly property color accent: cfg.accentSource === 1 ? cfg.customAccent
                                  : (cfg.accentSource === 2 && wallpaperPath) ? vivid(wallColors.dominant)
                                  : Kirigami.Theme.highlightColor
    readonly property color textColor: Kirigami.Theme.textColor
    // colour for the date, weather and song line
    readonly property color infoColor: cfg.infoColorMode === 1 ? (gradientMode ? gradB : solidInk)
                                     : cfg.infoColorMode === 2 ? "white"
                                     : cfg.infoColorMode === 3 ? cfg.infoCustom
                                     : textColor

    // night → dawn → morning → midday → sunset → dusk → night
    readonly property var todKeys: [
        [0,  ["#2b2d7c", "#4b3fb3", "#7a5af5"]],
        [5,  ["#ff7e5f", "#feb47b", "#ffd194"]],
        [9,  ["#ffd86f", "#fca94a", "#ff7b54"]],
        [13, ["#36d1dc", "#5b86e5", "#7aa2f7"]],
        [17, ["#ff9966", "#ff5e62", "#f857a6"]],
        [20, ["#a18cd1", "#8e6ad8", "#5f4bb6"]],
        [24, ["#2b2d7c", "#4b3fb3", "#7a5af5"]]
    ]
    readonly property var todNow: {
        const h = hourF
        for (let i = 0; i < todKeys.length - 1; ++i) {
            const a = todKeys[i], b = todKeys[i + 1]
            if (h >= a[0] && h < b[0]) {
                const t = (h - a[0]) / (b[0] - a[0])
                return [0, 1, 2].map(k => mix(hexc(a[1][k]), hexc(b[1][k]), t))
            }
        }
        return todKeys[0][1].map(hexc)
    }

    property real phase: 0
    NumberAnimation on phase {
        from: 0; to: 1
        duration: 30000
        loops: Animation.Infinite
        running: root.cfg.colorMode === 3
    }

    readonly property var paletteNow: Palettes.colors(cfg.paletteIndex).map(hexc)

    readonly property color gradA: cfg.colorMode === 3 ? Qt.hsla(phase, 0.85, 0.68, 1)
                                 : cfg.colorMode === 4 ? todNow[0]
                                 : cfg.colorMode === 5 ? paletteNow[0]
                                 : cfg.colorMode === 6 ? cfg.customA : accent
    readonly property color gradB: cfg.colorMode === 3 ? Qt.hsla((phase + 0.17) % 1, 0.85, 0.70, 1)
                                 : cfg.colorMode === 4 ? todNow[1]
                                 : cfg.colorMode === 5 ? paletteNow[1]
                                 : cfg.colorMode === 6 ? cfg.customB : shifted(accent, 0.09, 0.08)
    readonly property color gradC: cfg.colorMode === 3 ? Qt.hsla((phase + 0.34) % 1, 0.85, 0.68, 1)
                                 : cfg.colorMode === 4 ? todNow[2]
                                 : cfg.colorMode === 5 ? paletteNow[2]
                                 : cfg.colorMode === 6 ? cfg.customC : shifted(accent, 0.18, 0.0)

    readonly property bool glass: cfg.digitStyle === 2
    readonly property bool outlineStyle: cfg.digitStyle === 1
    readonly property bool gradientMode: cfg.colorMode >= 2 || glass
    readonly property color solidInk: cfg.colorMode === 1 ? accent : textColor
    readonly property color inkColor: gradientMode ? "white" : solidInk
    readonly property color glowColor: cfg.colorMode >= 3 ? gradB : accent
    readonly property real glowFactor: nightActive ? 0.35 : 1.0

    readonly property var weights: [100, 200, 300, 400, 500, 700, 900]
    readonly property string family: cfg.fontFamily || Kirigami.Theme.defaultFont.family
    readonly property int weight: weights[Math.max(0, Math.min(weights.length - 1, cfg.fontWeightIndex))]

    // react to settings that need a refresh
    Connections {
        target: root.cfg
        function onWeatherCityChanged() { root.geo = null; Qt.callLater(root.refreshWeather) }
        function onWeatherUnitChanged() { Qt.callLater(root.refreshWeather) }
        function onShowWeatherChanged() { Qt.callLater(root.refreshWeather) }
        function onHourChimeChanged() { if (root.cfg.hourChime) root.chimeRequested() }
    }

    // ═════════════ view ═════════════
    fullRepresentation: Item {
        id: stage

        Layout.preferredWidth: Kirigami.Units.gridUnit * 36
        Layout.preferredHeight: Kirigami.Units.gridUnit * 14
        Layout.minimumWidth: Kirigami.Units.gridUnit * 6
        Layout.minimumHeight: Kirigami.Units.gridUnit * 3

        // main digit size in px; refit() scales it to fill the widget
        property real digitSize: 120

        function refit() {
            if (width <= 0 || height <= 0 || content.implicitWidth <= 0 || content.implicitHeight <= 0) return
            const k = Math.min(width / content.implicitWidth, height / content.implicitHeight) * 0.94
            let ns = Math.max(14, Math.min(2400, digitSize * k))
            if (root.cfg.maxSize > 0) ns = Math.min(ns, root.cfg.maxSize)
            if (Math.abs(ns - digitSize) > 0.5) digitSize = ns
        }
        onWidthChanged: Qt.callLater(refit)
        onHeightChanged: Qt.callLater(refit)
        Connections {
            target: root.cfg
            function onMaxSizeChanged() { Qt.callLater(stage.refit) }
        }

        readonly property font bigFont: Qt.font({ family: root.family, weight: root.weight, pixelSize: Math.round(digitSize) })
        readonly property font secFont: Qt.font({ family: root.family, weight: Math.min(900, root.weight + 100), pixelSize: Math.max(8, Math.round(digitSize * 0.34)) })
        readonly property real infoSize: Math.max(9, Math.round(digitSize * 0.11))

        // dim when windows cover the desktop / at night; wake on hover
        opacity: hover.hovered ? 1
               : Math.min(root.windowsBusy ? root.cfg.busyOpacity / 100 : 1,
                          root.nightActive ? root.cfg.nightOpacity / 100 : 1)
        Behavior on opacity { NumberAnimation { duration: 700; easing.type: Easing.InOutQuad } }

        HoverHandler { id: hover }

        TapHandler {
            acceptedButtons: Qt.LeftButton
            onSingleTapped: {
                if (root.swActive) root.swToggle()
                else if (root.cfg.clickAction === 1 && root.cfg.clickCommand) root.runCommand(root.cfg.clickCommand)
            }
            onDoubleTapped: {
                if (!root.cfg.stopwatch) return
                if (root.swActive) root.swExit()
                else root.swEnter()
            }
        }

        Connections {
            target: root
            function onChimeRequested() { shimmerAnim.restart() }
        }

        Column {
            id: content
            anchors.horizontalCenter: parent.horizontalCenter
            y: root.cfg.verticalAlign === 0 ? Kirigami.Units.smallSpacing
             : root.cfg.verticalAlign === 2 ? stage.height - height - Kirigami.Units.smallSpacing
             : (stage.height - height) / 2
            spacing: stage.digitSize * 0.07

            // dark drop shadow under everything for depth
            layer.enabled: root.cfg.shadow
            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowColor: "black"
                shadowOpacity: root.cfg.shadowStrength / 100
                shadowBlur: 0.55
                blurMax: Math.max(12, Math.min(48, Math.round(stage.digitSize * 0.12)))
                shadowHorizontalOffset: Math.max(2, stage.digitSize * 0.02)
                shadowVerticalOffset: Math.max(3, stage.digitSize * 0.035)
                autoPaddingEnabled: true
            }

            onImplicitWidthChanged: Qt.callLater(stage.refit)
            onImplicitHeightChanged: Qt.callLater(stage.refit)

            // ── the time ──
            Item {
                id: timeBlock
                anchors.horizontalCenter: parent.horizontalCenter
                width: timeRow.width
                height: timeRow.height

                layer.enabled: root.cfg.glow
                layer.effect: MultiEffect {
                    shadowEnabled: true
                    shadowColor: root.glowColor
                    shadowOpacity: root.cfg.glowStrength / 100 * root.glowFactor
                    shadowBlur: 1.0
                    blurMax: Math.max(16, Math.min(64, Math.round(stage.digitSize * 0.3)))
                    shadowScale: 1.0
                    shadowHorizontalOffset: 0
                    shadowVerticalOffset: 0
                    autoPaddingEnabled: true
                }

                Row {
                    id: timeRow
                    spacing: stage.digitSize * 0.015
                    visible: !root.gradientMode
                    layer.enabled: true   // used as a mask for gradients and the hour shimmer

                    Digit {
                        visible: root.dispA.length === 2
                        value: root.dispA.length === 2 ? root.dispA[0] : ""
                        digitFont: stage.bigFont; color: root.inkColor; outline: root.outlineStyle
                        animStyle: root.cfg.animStyle; duration: root.cfg.animDuration
                    }
                    Digit {
                        value: root.dispA[root.dispA.length - 1]
                        digitFont: stage.bigFont; color: root.inkColor; outline: root.outlineStyle
                        animStyle: root.cfg.animStyle; duration: root.cfg.animDuration
                    }
                    Digit {
                        value: ":"
                        widthSample: ":"
                        widthFactor: 1.15
                        digitFont: stage.bigFont; color: root.inkColor; outline: root.outlineStyle
                        animStyle: 2
                        opacity: root.swActive || root.cfg.colonStyle === 0 || root.ss % 2 === 0 ? 1
                               : root.cfg.colonStyle === 1 ? 0.4 : 0.0
                        Behavior on opacity {
                            enabled: root.cfg.colonStyle === 1
                            NumberAnimation { duration: 900; easing.type: Easing.InOutSine }
                        }
                    }
                    Digit {
                        value: root.dispB[0]
                        digitFont: stage.bigFont; color: root.inkColor; outline: root.outlineStyle
                        animStyle: root.cfg.animStyle; duration: root.cfg.animDuration
                    }
                    Digit {
                        id: lastMinute
                        value: root.dispB[1]
                        digitFont: stage.bigFont; color: root.inkColor; outline: root.outlineStyle
                        animStyle: root.cfg.animStyle; duration: root.cfg.animDuration
                    }

                    // seconds (or stopwatch hundredths) + AM/PM
                    Item {
                        visible: root.cfg.showSeconds || root.swActive || !root.use24h
                        width: secCol.width + stage.digitSize * 0.07
                        height: lastMinute.height

                        Column {
                            id: secCol
                            x: stage.digitSize * 0.07
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: lastMinute.pad
                            spacing: stage.digitSize * 0.03

                            Text {
                                visible: !root.use24h && !root.swActive
                                text: root.ampm
                                font.family: root.family
                                font.weight: Font.DemiBold
                                font.pixelSize: Math.max(8, Math.round(stage.digitSize * 0.15))
                                font.letterSpacing: stage.digitSize * 0.01
                                color: root.outlineStyle ? "transparent" : root.inkColor
                                style: root.outlineStyle ? Text.Outline : Text.Normal
                                styleColor: root.inkColor
                                renderType: Text.QtRendering
                            }
                            Row {
                                visible: root.cfg.showSeconds || root.swActive
                                opacity: 0.8
                                Digit {
                                    value: root.dispSmall[0]
                                    digitFont: stage.secFont; color: root.inkColor; outline: root.outlineStyle
                                    animStyle: root.swActive && !root.swLong ? 2 : root.cfg.animStyle
                                    duration: Math.min(root.cfg.animDuration, 400)
                                }
                                Digit {
                                    value: root.dispSmall[1]
                                    digitFont: stage.secFont; color: root.inkColor; outline: root.outlineStyle
                                    animStyle: root.swActive && !root.swLong ? 2 : root.cfg.animStyle
                                    duration: Math.min(root.cfg.animDuration, 400)
                                }
                            }
                        }
                    }
                }

                // gradient / aurora / time-of-day / glass fill, cut out by the digits
                Rectangle {
                    anchors.fill: timeRow
                    visible: root.gradientMode
                    gradient: Gradient {
                        orientation: root.glass ? Gradient.Vertical : Gradient.Horizontal
                        GradientStop { position: 0.0; color: root.glass ? Qt.rgba(1, 1, 1, 0.85) : root.gradA }
                        GradientStop { position: 0.5; color: root.glass ? Qt.rgba(root.gradB.r, root.gradB.g, root.gradB.b, 0.5) : root.gradB }
                        GradientStop { position: 1.0; color: root.glass ? Qt.rgba(root.gradC.r, root.gradC.g, root.gradC.b, 0.25) : root.gradC }
                    }
                    layer.enabled: visible
                    layer.effect: MultiEffect {
                        maskEnabled: true
                        maskSource: timeRow
                        maskThresholdMin: 0.5
                        maskSpreadAtMin: 1.0
                    }
                }

                // full-hour shimmer sweep
                Item {
                    anchors.fill: timeRow
                    visible: shimmerAnim.running
                    layer.enabled: visible
                    layer.effect: MultiEffect {
                        maskEnabled: true
                        maskSource: timeRow
                        maskThresholdMin: 0.5
                        maskSpreadAtMin: 1.0
                    }
                    Item {
                        anchors.fill: parent
                        clip: true
                        Rectangle {
                            id: band
                            width: timeRow.width * 0.3
                            height: timeRow.height * 2
                            y: -timeRow.height / 2
                            rotation: 18
                            gradient: Gradient {
                                orientation: Gradient.Horizontal
                                GradientStop { position: 0.0; color: "transparent" }
                                GradientStop { position: 0.5; color: Qt.rgba(1, 1, 1, 0.95) }
                                GradientStop { position: 1.0; color: "transparent" }
                            }
                        }
                    }
                    SequentialAnimation {
                        id: shimmerAnim
                        NumberAnimation { target: band; property: "x"; from: -band.width * 1.5; to: timeRow.width + band.width * 0.5; duration: 1300; easing.type: Easing.InOutQuad }
                        PauseAnimation { duration: 150 }
                        NumberAnimation { target: band; property: "x"; from: -band.width * 1.5; to: timeRow.width + band.width * 0.5; duration: 1100; easing.type: Easing.InOutQuad }
                    }
                }
            }

            // ── seconds line ──
            Item {
                visible: root.cfg.showSecondsBar
                opacity: root.swActive ? 0 : 1
                anchors.horizontalCenter: parent.horizontalCenter
                width: timeBlock.width * 0.96
                height: Math.max(2, Math.round(stage.digitSize * 0.022))

                Rectangle {
                    anchors.fill: parent
                    radius: height / 2
                    color: Qt.rgba(root.textColor.r, root.textColor.g, root.textColor.b, 0.12)
                }
                Rectangle {
                    height: parent.height
                    width: Math.max(height, parent.width * root.barProgress)
                    radius: height / 2
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: root.gradientMode ? root.gradA : root.accent }
                        GradientStop { position: 1.0; color: root.gradientMode ? root.gradC : root.accent }
                    }
                }
            }

            // ── day / shift progress line ──
            Item {
                visible: root.cfg.showDayProgress
                anchors.horizontalCenter: parent.horizontalCenter
                width: timeBlock.width * 0.96
                height: Math.max(2, Math.round(stage.digitSize * 0.014))

                Rectangle {
                    anchors.fill: parent
                    radius: height / 2
                    color: Qt.rgba(root.textColor.r, root.textColor.g, root.textColor.b, 0.1)
                }
                Rectangle {
                    height: parent.height
                    width: Math.max(height, parent.width * root.dayProgress)
                    radius: height / 2
                    color: Qt.rgba(root.textColor.r, root.textColor.g, root.textColor.b, 0.55)
                }
            }

            // ── date + weather (optional dark backdrop for busy wallpapers) ──
            Item {
                id: dateLine
                visible: root.cfg.showDate || root.cfg.showWeather || root.swActive
                anchors.horizontalCenter: parent.horizontalCenter
                readonly property real padX: root.cfg.infoBackdrop ? stage.digitSize * 0.12 : 0
                readonly property real padY: root.cfg.infoBackdrop ? stage.digitSize * 0.035 : 0
                width: dateRow.width + padX * 2
                height: dateRow.height + padY * 2

                Rectangle {
                    anchors.fill: parent
                    visible: root.cfg.infoBackdrop
                    radius: height / 2
                    color: Qt.rgba(0, 0, 0, 0.4)
                    border.width: 1
                    border.color: Qt.rgba(1, 1, 1, 0.08)
                }

            Row {
                id: dateRow
                anchors.centerIn: parent
                spacing: stage.digitSize * 0.08

                Text {
                    visible: root.cfg.showDate || root.swActive
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.swActive ? (root.swRunning ? i18n("STOPWATCH") : i18n("STOPWATCH · PAUSED"))
                                        : root.now.toLocaleDateString(Qt.locale(), root.cfg.dateFormat).toUpperCase()
                    font.family: root.family
                    font.weight: Font.DemiBold
                    font.pixelSize: Math.max(8, Math.round(stage.digitSize * 0.13))
                    font.letterSpacing: stage.digitSize * 0.025
                    color: root.infoColor
                    renderType: Text.QtRendering
                }
                Row {
                    visible: root.cfg.showWeather && !!root.weather
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: stage.digitSize * 0.03
                    Kirigami.Icon {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.round(stage.digitSize * 0.17); height: width
                        source: root.weather ? root.weather.icon : ""
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.weather ? root.weather.temp + root.weather.unit : ""
                        font.family: root.family
                        font.weight: Font.Medium
                        font.pixelSize: Math.max(8, Math.round(stage.digitSize * 0.13))
                        color: root.infoColor
                        renderType: Text.QtRendering
                    }
                }
            }
            }

            // ── now playing (space is kept so the clock doesn't jump) ──
            Text {
                visible: root.cfg.showNowPlaying
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.min(implicitWidth, timeBlock.width)
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                textFormat: Text.PlainText
                text: "♪  " + (root.npText || " ")
                opacity: root.npPlaying && root.npText ? 0.8 : 0
                Behavior on opacity { NumberAnimation { duration: 500 } }
                font.family: root.family
                font.pixelSize: stage.infoSize
                font.italic: true
                color: root.infoColor
                renderType: Text.QtRendering
            }


        }

        // ── hover card (sits below the clock, doesn't resize it) ──
        Rectangle {
            id: card
            visible: opacity > 0
            opacity: root.cfg.hoverCard && hover.hovered ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 250 } }
            anchors.horizontalCenter: parent.horizontalCenter
            y: root.cfg.verticalAlign === 2 ? content.y - height - Kirigami.Units.largeSpacing
                                            : content.y + content.height + Kirigami.Units.largeSpacing
            width: Math.max(cardCol.implicitWidth + Kirigami.Units.gridUnit * 1.5, Kirigami.Units.gridUnit * 12)
            height: cardCol.implicitHeight + Kirigami.Units.gridUnit
            radius: Kirigami.Units.gridUnit * 0.7
            color: Qt.rgba(0, 0, 0, 0.55)
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.12)

            Column {
                id: cardCol
                readonly property int fs: Math.max(11, Math.round(stage.infoSize * 0.9))
                anchors.centerIn: parent
                spacing: Kirigami.Units.smallSpacing

                Text {
                    color: "white"; font.family: root.family; font.pixelSize: cardCol.fs; renderType: Text.QtRendering
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.now.toLocaleDateString(Qt.locale(), "dddd, d MMMM yyyy") + "  ·  " + i18n("Week %1", root.isoWeek(root.now))
                    font.weight: Font.DemiBold
                }
                Text {
                    color: "white"; font.family: root.family; font.pixelSize: cardCol.fs; renderType: Text.QtRendering
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: root.cfg.showDayProgress
                    text: i18n("Day %1% done", Math.round(root.dayProgress * 100))
                    opacity: 0.8
                }
                Text {
                    color: "white"; font.family: root.family; font.pixelSize: cardCol.fs; renderType: Text.QtRendering
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: root.cfg.nightMode && root.nightAdaptive
                    text: root.nightAdaptive
                          ? i18n("🌙  Dims at %1  ·  ☀ sunrise %2", root.fmtTime(root.nightStartMs), root.fmtTime(root.sunToday.rise))
                          : ""
                    opacity: 0.8
                }
                Text {
                    color: "white"; font.family: root.family; font.pixelSize: cardCol.fs; renderType: Text.QtRendering
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: root.tzText.length > 0
                    text: "🌐  " + root.tzText
                    opacity: 0.9
                }
                Text {
                    color: "white"; font.family: root.family; font.pixelSize: cardCol.fs; renderType: Text.QtRendering
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: root.cfg.showWeather && !!root.weather
                    textFormat: Text.PlainText
                    text: root.weather
                          ? (root.weather.text ? root.weather.text + " · " : "") + root.weather.temp + root.weather.unit
                            + (root.weather.hi !== null && root.weather.lo !== null ? "  (↑" + root.weather.hi + "° ↓" + root.weather.lo + "°)" : "")
                            + (root.weather.place ? " · " + root.weather.place : "")
                          : ""
                    opacity: 0.9
                }
                Text {
                    color: "white"; font.family: root.family; renderType: Text.QtRendering
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: root.cfg.stopwatch
                    text: root.swActive ? i18n("Click: pause / resume  ·  Double-click: close stopwatch")
                                        : i18n("Double-click: stopwatch")
                    opacity: 0.55
                    font.pixelSize: Math.max(10, Math.round(stage.infoSize * 0.75))
                }
            }
        }

        Component.onCompleted: Qt.callLater(refit)
    }
}
