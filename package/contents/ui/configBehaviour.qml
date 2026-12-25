import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import "sun.js" as Sun

KCM.SimpleKCM {
    id: page
    property alias cfg_clickAction: clickAction.currentIndex
    property alias cfg_clickCommand: clickCommand.text
    property alias cfg_stopwatch: stopwatch.checked
    property alias cfg_busyMode: busyMode.currentIndex
    property alias cfg_busyOpacity: busyOpacity.value
    property alias cfg_nightMode: nightMode.checked
    property alias cfg_nightStart: nightStart.value
    property alias cfg_nightEnd: nightEnd.value
    property alias cfg_nightOpacity: nightOpacity.value
    property alias cfg_nightSchedule: nightSchedule.currentIndex
    property alias cfg_nightCity: nightCity.text
    property alias cfg_nightOffset: nightOffset.value
    property real cfg_nightLat
    property real cfg_nightLon

    property string findStatus: ""

    readonly property var preview: Sun.times(new Date(), cfg_nightLat, cfg_nightLon)
    function hm(d) { return Qt.formatTime(d, Qt.locale().timeFormat(Locale.ShortFormat)) }

    function findCity() {
        const city = nightCity.text.trim()
        if (!city) return
        findStatus = i18n("Searching…")
        const x = new XMLHttpRequest()
        x.onreadystatechange = () => {
            if (x.readyState !== XMLHttpRequest.DONE) return
            try {
                const r = JSON.parse(x.responseText)
                if (r.results && r.results.length) {
                    const g = r.results[0]
                    cfg_nightLat = Math.round(g.latitude * 1000) / 1000
                    cfg_nightLon = Math.round(g.longitude * 1000) / 1000
                    findStatus = i18n("Found %1, %2", g.name, g.country || "")
                    return
                }
            } catch (e) {}
            findStatus = i18n("City not found (you can type the coordinates instead)")
        }
        x.open("GET", "https://geocoding-api.open-meteo.com/v1/search?count=1&name=" + encodeURIComponent(city))
        x.send()
    }

    Kirigami.FormLayout {
        Kirigami.Separator { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Mouse") }

        QQC2.ComboBox {
            id: clickAction
            Kirigami.FormData.label: i18n("Single click:")
            model: [i18n("Do nothing"), i18n("Run a command")]
        }
        QQC2.TextField {
            id: clickCommand
            Kirigami.FormData.label: i18n("Command:")
            enabled: clickAction.currentIndex === 1
            Layout.minimumWidth: Kirigami.Units.gridUnit * 18
        }
        QQC2.CheckBox {
            id: stopwatch
            Kirigami.FormData.label: i18n("Double click:")
            text: i18n("Stopwatch (click pauses, double-click closes)")
        }

        Kirigami.Separator { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Fade when busy") }

        QQC2.ComboBox {
            id: busyMode
            Kirigami.FormData.label: i18n("Dim the clock when:")
            model: [i18n("Never"), i18n("Any window is open"), i18n("A window is maximised or fullscreen")]
        }
        RowLayout {
            Kirigami.FormData.label: i18n("Dimmed to:")
            enabled: busyMode.currentIndex !== 0
            QQC2.Slider { id: busyOpacity; from: 0; to: 90; stepSize: 5; Layout.minimumWidth: Kirigami.Units.gridUnit * 10 }
            QQC2.Label { text: Math.round(busyOpacity.value) + "%" }
        }

        Kirigami.Separator { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Night mode") }

        QQC2.CheckBox {
            id: nightMode
            Kirigami.FormData.label: i18n("Night mode:")
            text: i18n("Dim the clock and soften the glow at night")
        }
        QQC2.ComboBox {
            id: nightSchedule
            Kirigami.FormData.label: i18n("Night is:")
            enabled: nightMode.checked
            model: [i18n("Fixed hours"), i18n("Sunset to sunrise (changes with the seasons)")]
        }

        RowLayout {
            Kirigami.FormData.label: nightSchedule.currentIndex === 0 ? i18n("From:") : i18n("Fallback hours:")
            visible: nightSchedule.currentIndex === 0 || !page.preview
            enabled: nightMode.checked
            QQC2.SpinBox { id: nightStart; from: 0; to: 23; textFromValue: (v) => v + ":00" }
            QQC2.Label { text: i18n("to") }
            QQC2.SpinBox { id: nightEnd; from: 0; to: 23; textFromValue: (v) => v + ":00" }
        }

        RowLayout {
            Kirigami.FormData.label: i18n("Your city:")
            visible: nightSchedule.currentIndex === 1
            enabled: nightMode.checked
            QQC2.TextField {
                id: nightCity
                placeholderText: i18n("e.g. Niš")
                onAccepted: page.findCity()
            }
            QQC2.Button {
                text: i18n("Find")
                icon.name: "find-location"
                onClicked: page.findCity()
            }
        }
        QQC2.Label {
            visible: nightSchedule.currentIndex === 1 && page.findStatus.length > 0
            text: page.findStatus
            opacity: 0.7
            font: Kirigami.Theme.smallFont
        }
        RowLayout {
            Kirigami.FormData.label: i18n("Coordinates:")
            visible: nightSchedule.currentIndex === 1
            enabled: nightMode.checked
            QQC2.TextField {
                text: page.cfg_nightLat.toFixed(3)
                placeholderText: i18n("latitude")
                Layout.preferredWidth: Kirigami.Units.gridUnit * 6
                onEditingFinished: { const v = parseFloat(text.replace(",", ".")); if (!isNaN(v)) page.cfg_nightLat = v }
            }
            QQC2.TextField {
                text: page.cfg_nightLon.toFixed(3)
                placeholderText: i18n("longitude")
                Layout.preferredWidth: Kirigami.Units.gridUnit * 6
                onEditingFinished: { const v = parseFloat(text.replace(",", ".")); if (!isNaN(v)) page.cfg_nightLon = v }
            }
        }
        QQC2.SpinBox {
            id: nightOffset
            Kirigami.FormData.label: i18n("Start dimming:")
            visible: nightSchedule.currentIndex === 1
            enabled: nightMode.checked
            from: -120; to: 240; stepSize: 15
            textFromValue: (v) => v === 0 ? i18n("at sunset")
                                : v > 0 ? i18n("%1 min after sunset", v)
                                : i18n("%1 min before sunset", -v)
            valueFromText: (t) => parseInt(t) || 0
        }
        QQC2.Label {
            visible: nightSchedule.currentIndex === 1
            text: page.preview
                  ? i18n("Today: dims at %1, back to full brightness at sunrise %2.",
                         page.hm(new Date(page.preview.set.getTime() + nightOffset.value * 60000)), page.hm(page.preview.rise))
                  : i18n("Set your city (or coordinates). Until then the fallback hours are used.")
            opacity: 0.7
            font: Kirigami.Theme.smallFont
            wrapMode: Text.WordWrap
            Layout.maximumWidth: Kirigami.Units.gridUnit * 22
        }

        RowLayout {
            Kirigami.FormData.label: i18n("Brightness:")
            enabled: nightMode.checked
            QQC2.Slider { id: nightOpacity; from: 10; to: 100; stepSize: 5; Layout.minimumWidth: Kirigami.Units.gridUnit * 10 }
            QQC2.Label { text: Math.round(nightOpacity.value) + "%" }
        }
        QQC2.Label {
            Kirigami.FormData.isSection: true
            text: i18n("Hovering over the clock always brings it back to full brightness.")
            opacity: 0.7
            font: Kirigami.Theme.smallFont
        }
    }
}
