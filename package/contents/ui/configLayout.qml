import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    property alias cfg_verticalAlign: verticalAlign.currentIndex
    property alias cfg_maxSize: maxSize.value

    Kirigami.FormLayout {
        QQC2.ComboBox {
            id: verticalAlign
            Kirigami.FormData.label: i18n("Clock sits at:")
            model: [i18n("Top of widget"), i18n("Centre of widget"), i18n("Bottom of widget")]
        }
        QQC2.SpinBox {
            id: maxSize
            Kirigami.FormData.label: i18n("Maximum digit size:")
            from: 0; to: 2000; stepSize: 10
            editable: true
            textFromValue: (v) => v === 0 ? i18n("Fill widget") : v + " px"
            valueFromText: (t) => { const n = parseInt(t); return isNaN(n) ? 0 : n }
        }
        QQC2.Label {
            Kirigami.FormData.isSection: true
            text: i18n("Top-centre clock: stretch the widget across the top of the screen,\nchoose \"Top of widget\" and set a maximum size.\nThe clock always stays centred left to right.")
            opacity: 0.7
            font: Kirigami.Theme.smallFont
        }
    }
}
