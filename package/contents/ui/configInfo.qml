import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    property alias cfg_showWeather: showWeather.checked
    property alias cfg_weatherCity: weatherCity.text
    property alias cfg_weatherUnit: weatherUnit.currentIndex
    property alias cfg_showNowPlaying: showNowPlaying.checked
    property alias cfg_hoverCard: hoverCard.checked
    property alias cfg_secondTimezone: secondTimezone.text

    Kirigami.FormLayout {
        Kirigami.Separator { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Weather") }

        QQC2.CheckBox {
            id: showWeather
            Kirigami.FormData.label: i18n("Weather:")
            text: i18n("Show icon and temperature next to the date (Open-Meteo)")
        }
        QQC2.TextField {
            id: weatherCity
            Kirigami.FormData.label: i18n("City:")
            enabled: showWeather.checked
            placeholderText: i18n("e.g. Niš")
        }
        QQC2.ComboBox {
            id: weatherUnit
            Kirigami.FormData.label: i18n("Units:")
            enabled: showWeather.checked
            model: ["°C", "°F"]
        }

        Kirigami.Separator { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Music") }

        QQC2.CheckBox {
            id: showNowPlaying
            Kirigami.FormData.label: i18n("Now playing:")
            text: i18n("Show the current song while music plays")
        }

        Kirigami.Separator { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Hover card") }

        QQC2.CheckBox {
            id: hoverCard
            Kirigami.FormData.label: i18n("On hover:")
            text: i18n("Show week number, weather and second time zone")
        }
        QQC2.TextField {
            id: secondTimezone
            Kirigami.FormData.label: i18n("Second time zone:")
            enabled: hoverCard.checked
            placeholderText: i18n("e.g. America/New_York (empty = off)")
            Layout.minimumWidth: Kirigami.Units.gridUnit * 14
        }
    }
}
