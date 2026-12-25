import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    property alias cfg_animStyle: animStyle.currentIndex
    property alias cfg_animDuration: animDuration.value
    property alias cfg_hourChime: hourChime.checked
    property alias cfg_showSecondsBar: showSecondsBar.checked
    property alias cfg_showDayProgress: showDayProgress.checked
    property alias cfg_dayStart: dayStart.value
    property alias cfg_dayEnd: dayEnd.value

    Kirigami.FormLayout {
        Kirigami.Separator { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Digits") }

        QQC2.ComboBox {
            id: animStyle
            Kirigami.FormData.label: i18n("Digit change:")
            model: [i18n("Roll"), i18n("Fade and zoom"), i18n("None"),
                    i18n("Split-flap (airport board)"), i18n("Blur morph"), i18n("Slot machine")]
        }
        QQC2.SpinBox {
            id: animDuration
            Kirigami.FormData.label: i18n("Speed (ms):")
            from: 100; to: 2000; stepSize: 50
            enabled: animStyle.currentIndex !== 2
        }
        QQC2.CheckBox {
            id: hourChime
            Kirigami.FormData.label: i18n("Full hour:")
            text: i18n("Shimmer across the digits (plays once when turned on)")
        }

        Kirigami.Separator { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Progress lines") }

        QQC2.CheckBox {
            id: showSecondsBar
            Kirigami.FormData.label: i18n("Seconds:")
            text: i18n("Line that fills every minute")
        }
        QQC2.CheckBox {
            id: showDayProgress
            Kirigami.FormData.label: i18n("Day:")
            text: i18n("Line showing how much of the day / shift is done")
        }
        RowLayout {
            Kirigami.FormData.label: i18n("Day runs from:")
            enabled: showDayProgress.checked
            QQC2.SpinBox { id: dayStart; from: 0; to: 23; textFromValue: (v) => v + ":00" }
            QQC2.Label { text: i18n("to") }
            QQC2.SpinBox { id: dayEnd; from: 1; to: 24; textFromValue: (v) => v + ":00" }
        }
        QQC2.Label {
            text: i18n("Example: 6:00 to 14:00 for a morning shift. Overnight ranges work too.")
            opacity: 0.7
            font: Kirigami.Theme.smallFont
        }
    }
}
