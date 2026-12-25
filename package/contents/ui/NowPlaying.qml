import QtQuick
import org.kde.plasma.private.mpris as Mpris

// Current MPRIS player (same source Plasma's media controls use)
Item {
    Mpris.Mpris2Model { id: mpris }

    readonly property var player: mpris.currentPlayer
    readonly property bool playing: !!player && player.playbackStatus === Mpris.PlaybackStatus.Playing
    readonly property string title: player ? (player.track || "") : ""
    readonly property string artist: player ? (player.artist || "") : ""
}
