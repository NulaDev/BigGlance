import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import QtQuick.Dialogs
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.kquickcontrols as KQuickControls
import "palettes.js" as Palettes

KCM.SimpleKCM {
    id: page

    // becomes true after the saved values are loaded, so loading doesn't switch modes
    property bool ready: false
    Component.onCompleted: Qt.callLater(() => page.ready = true)

    property string cfg_fontFamily
    property alias cfg_fontWeightIndex: fontWeight.currentIndex
    property alias cfg_digitStyle: digitStyle.currentIndex
    property alias cfg_colorMode: colorMode.currentIndex
    property int cfg_paletteIndex
    property alias cfg_customA: customA.color
    property alias cfg_customB: customB.color
    property alias cfg_customC: customC.color
    property alias cfg_accentSource: accentSource.currentIndex
    property alias cfg_customAccent: accentButton.color
    property alias cfg_infoColorMode: infoColorMode.currentIndex
    property alias cfg_infoCustom: infoCustom.color
    property alias cfg_infoBackdrop: infoBackdrop.checked
    property alias cfg_glow: glow.checked
    property alias cfg_glowStrength: glowStrength.value
    property alias cfg_shadow: shadow.checked
    property alias cfg_shadowStrength: shadowStrength.value

    // Clock-friendly fonts; only the installed ones are shown, so this stays fast.
    readonly property var curated: [
        "Orbitron", "Michroma", "Rajdhani", "Oxanium", "Bebas Neue", "Audiowide",
        "Space Grotesk", "Share Tech Mono", "Inter", "Inter Display", "JetBrains Mono",
        "IBM Plex Sans", "IBM Plex Mono", "Roboto", "Fira Code", "Noto Sans"
    ]
    readonly property var available: {
        const all = Qt.fontFamilies()
        return curated.filter(f => all.indexOf(f) >= 0)
    }

    function pick(list) {
        const all = Qt.fontFamilies()
        for (const f of list) if (all.indexOf(f) >= 0) return f
        return ""
    }

    // one-click looks (only touch settings on this page)
    function applyPreset(name) {
        const p = {
            system:  { font: "", w: 1, style: 0, color: 0, acc: 0, glow: true, gs: 40, sh: true, ss: 60, info: 0 },
            neon:    { font: pick(["Orbitron", "Audiowide", "Michroma"]), w: 3, style: 0, color: 3, acc: 0, glow: true,  gs: 85, sh: true, ss: 45 },
            minimal: { font: pick(["Inter Display", "Inter", "IBM Plex Sans"]), w: 0, style: 0, color: 0, acc: 0, glow: false, gs: 30, sh: true, ss: 35 },
            retro:   { font: pick(["Share Tech Mono", "JetBrains Mono", "IBM Plex Mono", "Fira Code"]), w: 3, style: 0, color: 1, acc: 1, glow: true, gs: 70, sh: true, ss: 40, custom: "#7cff8a" },
            glass:   { font: pick(["Inter", "IBM Plex Sans", "Rajdhani"]), w: 2, style: 2, color: 2, acc: 2, glow: true, gs: 35, sh: true, ss: 65 },
            sunrise: { font: pick(["Michroma", "Rajdhani", "Oxanium", "Inter"]), w: 1, style: 0, color: 4, acc: 0, glow: true, gs: 60, sh: true, ss: 50 },
            outline: { font: pick(["Bebas Neue", "Oxanium", "Orbitron", "Inter"]), w: 5, style: 1, color: 2, acc: 0, glow: true, gs: 70, sh: false, ss: 40 },
            cyber:   { font: pick(["Orbitron", "Oxanium", "Audiowide"]), w: 4, style: 0, color: 5, pal: 2, acc: 0, glow: true, gs: 90, sh: true, ss: 50 },
            ocean:   { font: pick(["Rajdhani", "Inter", "IBM Plex Sans"]), w: 2, style: 0, color: 5, pal: 0, acc: 0, glow: true, gs: 60, sh: true, ss: 55 },
            gold:    { font: pick(["Bebas Neue", "Michroma", "Inter"]), w: 3, style: 0, color: 5, pal: 7, acc: 0, glow: true, gs: 45, sh: true, ss: 65 }
        }[name]
        if (!p) return
        cfg_fontFamily = p.font
        cfg_fontWeightIndex = p.w
        cfg_digitStyle = p.style
        cfg_colorMode = p.color
        cfg_accentSource = p.acc
        if (p.pal !== undefined) cfg_paletteIndex = p.pal
        if (p.info !== undefined) cfg_infoColorMode = p.info
        if (p.custom) cfg_customAccent = p.custom
        cfg_glow = p.glow
        cfg_glowStrength = p.gs
        cfg_shadow = p.sh
        cfg_shadowStrength = p.ss
    }

    FontDialog {
        id: fontDialog
        title: i18n("Choose clock font")
        onAccepted: page.cfg_fontFamily = selectedFont.family
    }

    Kirigami.FormLayout {
        Kirigami.Separator { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Presets") }

        Flow {
            Kirigami.FormData.label: i18n("Quick looks:")
            Layout.maximumWidth: Kirigami.Units.gridUnit * 26
            Layout.fillWidth: true
            spacing: Kirigami.Units.smallSpacing
            Repeater {
                model: [
                    { key: "system", label: i18n("System theme"), icon: "edit-undo" },
                    { key: "neon", label: i18n("Neon"), icon: "flashlight-on" },
                    { key: "minimal", label: i18n("Minimal"), icon: "draw-line" },
                    { key: "retro", label: i18n("Retro LCD"), icon: "computer" },
                    { key: "glass", label: i18n("Glass"), icon: "view-preview" },
                    { key: "sunrise", label: i18n("Sunrise"), icon: "weather-clear" },
                    { key: "outline", label: i18n("Outline"), icon: "draw-rectangle" },
                    { key: "cyber", label: i18n("Cyberpunk"), icon: "applications-games" },
                    { key: "ocean", label: i18n("Ocean"), icon: "weather-showers" },
                    { key: "gold", label: i18n("Gold"), icon: "rating" }
                ]
                delegate: QQC2.Button {
                    required property var modelData
                    text: modelData.label
                    icon.name: modelData.icon
                    onClicked: page.applyPreset(modelData.key)
                }
            }
        }
        QQC2.Label {
            text: i18n("\"System theme\" goes back to your Plasma font and colours. Animations are on the Animation page.")
            opacity: 0.7
            font: Kirigami.Theme.smallFont
        }

        Kirigami.Separator { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Font") }

        RowLayout {
            Kirigami.FormData.label: i18n("Font:")
            QQC2.Button {
                text: page.cfg_fontFamily || i18n("System default")
                font.family: page.cfg_fontFamily || Kirigami.Theme.defaultFont.family
                icon.name: "preferences-desktop-font"
                onClicked: {
                    fontDialog.selectedFont = Qt.font({ family: page.cfg_fontFamily || Kirigami.Theme.defaultFont.family, pointSize: 24 })
                    fontDialog.open()
                }
            }
            QQC2.ToolButton {
                icon.name: "edit-undo"
                visible: page.cfg_fontFamily !== ""
                onClicked: page.cfg_fontFamily = ""
                QQC2.ToolTip.text: i18n("Back to system font")
                QQC2.ToolTip.visible: hovered
            }
        }

        Flow {
            Kirigami.FormData.label: i18n("Quick picks:")
            Layout.maximumWidth: Kirigami.Units.gridUnit * 26
            Layout.fillWidth: true
            spacing: Kirigami.Units.smallSpacing
            visible: page.available.length > 0

            Repeater {
                model: page.available
                delegate: QQC2.Button {
                    required property string modelData
                    checkable: true
                    checked: page.cfg_fontFamily === modelData
                    onClicked: page.cfg_fontFamily = modelData
                    implicitWidth: Kirigami.Units.gridUnit * 6
                    implicitHeight: Kirigami.Units.gridUnit * 3.2
                    contentItem: ColumnLayout {
                        spacing: 0
                        QQC2.Label {
                            Layout.alignment: Qt.AlignHCenter
                            text: "12:45"
                            font.family: modelData
                            font.pixelSize: Kirigami.Units.gridUnit * 1.3
                        }
                        QQC2.Label {
                            Layout.alignment: Qt.AlignHCenter
                            Layout.maximumWidth: Kirigami.Units.gridUnit * 5.5
                            text: modelData
                            elide: Text.ElideRight
                            font: Kirigami.Theme.smallFont
                            opacity: 0.75
                        }
                    }
                }
            }
        }

        QQC2.ComboBox {
            id: fontWeight
            Kirigami.FormData.label: i18n("Weight:")
            model: [i18n("Thin"), i18n("Extra light"), i18n("Light"), i18n("Regular"),
                    i18n("Medium"), i18n("Bold"), i18n("Black")]
        }
        QQC2.Label {
            text: i18n("Some fonts only come in a few weights; the closest one is used.")
            opacity: 0.7
            font: Kirigami.Theme.smallFont
        }

        Kirigami.Separator { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Colour") }

        QQC2.ComboBox {
            id: digitStyle
            Kirigami.FormData.label: i18n("Digit style:")
            model: [i18n("Solid"), i18n("Outline (hollow)"), i18n("Glass (frosted look)")]
        }
        QQC2.ComboBox {
            id: colorMode
            Kirigami.FormData.label: i18n("Digit colour:")
            model: [i18n("Theme text (system)"), i18n("Accent"), i18n("Accent gradient"),
                    i18n("Aurora (slowly shifting)"), i18n("Time of day (dawn → night)"),
                    i18n("Palette"), i18n("Custom gradient")]
        }

        Flow {
            Kirigami.FormData.label: i18n("Palettes:")
            Layout.maximumWidth: Kirigami.Units.gridUnit * 26
            Layout.fillWidth: true
            spacing: Kirigami.Units.smallSpacing

            Repeater {
                model: Palettes.list
                delegate: Rectangle {
                    required property var modelData
                    required property int index
                    readonly property bool selected: colorMode.currentIndex === 5 && page.cfg_paletteIndex === index
                    width: Kirigami.Units.gridUnit * 5
                    height: Kirigami.Units.gridUnit * 2
                    radius: Kirigami.Units.smallSpacing * 2
                    border.width: selected ? 3 : 1
                    border.color: selected ? Kirigami.Theme.highlightColor : Qt.rgba(1, 1, 1, 0.2)
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: modelData[1][0] }
                        GradientStop { position: 0.5; color: modelData[1][1] }
                        GradientStop { position: 1.0; color: modelData[1][2] }
                    }
                    QQC2.Label {
                        anchors.centerIn: parent
                        text: modelData[0]
                        color: "white"
                        font.weight: Font.Bold
                        style: Text.Outline
                        styleColor: Qt.rgba(0, 0, 0, 0.6)
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            page.cfg_paletteIndex = index
                            page.cfg_colorMode = 5
                        }
                    }
                }
            }
        }

        RowLayout {
            Kirigami.FormData.label: i18n("Custom gradient:")
            KQuickControls.ColorButton { id: customA; onColorChanged: if (page.ready) page.cfg_colorMode = 6 }
            QQC2.Label { text: "→" }
            KQuickControls.ColorButton { id: customB; onColorChanged: if (page.ready) page.cfg_colorMode = 6 }
            QQC2.Label { text: "→" }
            KQuickControls.ColorButton { id: customC; onColorChanged: if (page.ready) page.cfg_colorMode = 6 }
        }
        QQC2.ComboBox {
            id: accentSource
            Kirigami.FormData.label: i18n("Accent from:")
            model: [i18n("Plasma theme"), i18n("Custom colour"), i18n("Wallpaper")]
        }
        KQuickControls.ColorButton {
            id: accentButton
            Kirigami.FormData.label: i18n("Custom accent:")
            enabled: accentSource.currentIndex === 1
        }

        Kirigami.Separator { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Date & info text") }

        QQC2.ComboBox {
            id: infoColorMode
            Kirigami.FormData.label: i18n("Text colour:")
            model: [i18n("System theme"), i18n("Match the digits"), i18n("White"), i18n("Custom")]
        }
        KQuickControls.ColorButton {
            id: infoCustom
            Kirigami.FormData.label: i18n("Custom colour:")
            enabled: infoColorMode.currentIndex === 3
        }
        QQC2.CheckBox {
            id: infoBackdrop
            Kirigami.FormData.label: i18n("Readability:")
            text: i18n("Dark backdrop behind the date")
        }

        Kirigami.Separator { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Effects") }

        QQC2.CheckBox {
            id: glow
            Kirigami.FormData.label: i18n("Effects:")
            text: i18n("Neon glow")
        }
        RowLayout {
            Kirigami.FormData.label: i18n("Glow strength:")
            enabled: glow.checked
            QQC2.Slider {
                id: glowStrength
                from: 10; to: 100; stepSize: 5
                Layout.minimumWidth: Kirigami.Units.gridUnit * 10
            }
            QQC2.Label { text: Math.round(glowStrength.value) + "%" }
        }
        QQC2.CheckBox {
            id: shadow
            Kirigami.FormData.label: i18n("Shadow:")
            text: i18n("Drop shadow")
        }
        RowLayout {
            Kirigami.FormData.label: i18n("Shadow strength:")
            enabled: shadow.checked
            QQC2.Slider {
                id: shadowStrength
                from: 10; to: 100; stepSize: 5
                Layout.minimumWidth: Kirigami.Units.gridUnit * 10
            }
            QQC2.Label { text: Math.round(shadowStrength.value) + "%" }
        }
    }
}
