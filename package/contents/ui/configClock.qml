import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    property alias cfg_hourFormat: hourFormat.currentIndex
    property alias cfg_leadingZero: leadingZero.checked
    property alias cfg_showSeconds: showSeconds.checked
    property alias cfg_colonStyle: colonStyle.currentIndex
    property alias cfg_showDate: showDate.checked
    property alias cfg_dateFormat: dateFormat.text

    Kirigami.FormLayout {
        Kirigami.Separator { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Time") }

        QQC2.ComboBox {
            id: hourFormat
            Kirigami.FormData.label: i18n("Hour format:")
            model: [i18n("Follow system"), i18n("24-hour"), i18n("12-hour")]
        }
        QQC2.CheckBox {
            id: leadingZero
            text: i18n("Leading zero in 12-hour mode (09:41)")
        }
        QQC2.CheckBox {
            id: showSeconds
            Kirigami.FormData.label: i18n("Seconds:")
            text: i18n("Show small seconds")
        }
        QQC2.ComboBox {
            id: colonStyle
            Kirigami.FormData.label: i18n("Colon:")
            model: [i18n("Steady"), i18n("Soft pulse"), i18n("Blink")]
        }

        Kirigami.Separator { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Date") }

        QQC2.CheckBox {
            id: showDate
            Kirigami.FormData.label: i18n("Date:")
            text: i18n("Show under the clock")
        }
        QQC2.TextField {
            id: dateFormat
            Kirigami.FormData.label: i18n("Format:")
            enabled: showDate.checked
            placeholderText: "dddd · d MMMM"
        }
        QQC2.Label {
            text: i18n("dddd = weekday, d = day, MMMM = month, yyyy = year")
            opacity: 0.7
            font: Kirigami.Theme.smallFont
        }
    }
}
