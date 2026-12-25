import QtQuick
import org.kde.plasma.configuration

ConfigModel {
    ConfigCategory { name: i18n("Clock");      icon: "clock";                      source: "configClock.qml" }
    ConfigCategory { name: i18n("Layout");     icon: "transform-move";             source: "configLayout.qml" }
    ConfigCategory { name: i18n("Appearance"); icon: "preferences-desktop-color";  source: "configAppearance.qml" }
    ConfigCategory { name: i18n("Animation");  icon: "media-playback-start";       source: "configAnimation.qml" }
    ConfigCategory { name: i18n("Info");       icon: "documentinfo";               source: "configInfo.qml" }
    ConfigCategory { name: i18n("Behaviour");  icon: "preferences-desktop-mouse";  source: "configBehaviour.qml" }
}
