import QtQuick
import qs.Commons
import qs.Commons as C
import qs.Ui

// The track's artwork, or a record with the player's icon while there is none.
Rectangle {
  id: cover
  property var player: null
  implicitWidth: Style.space(48)
  implicitHeight: implicitWidth
  color: Qt.alpha(C.Color.accent, .1)
  radius: Style.cornerRadius
  Repeater {
    model: 4
    Rectangle {
      required property int index
      anchors.centerIn: parent
      width: Math.round(cover.width * (.87 - index * .105))
      height: width
      radius: width / 2
      color: index === 3 ? C.Color.accent : C.Color.popups.background
      border.color: Qt.alpha(C.Color.popups.text, .22)
    }
  }
  AppIcon {
    anchors.centerIn: parent
    width: Math.round(cover.width * .3)
    height: width
    visible: !!cover.player
    candidates: [cover.player?.desktopEntry, cover.player?.identity]
    fallback: ""
  }
  Rectangle {
    anchors.centerIn: parent
    visible: !cover.player
    width: Math.round(cover.width * .1)
    height: width
    radius: width / 2
    color: C.Color.popups.background
  }
  SizedImage {
    anchors.fill: parent
    url: /^(file|https?|data):/.test(cover.player?.trackArtUrl || "") ? cover.player.trackArtUrl : ""
    opacity: status === Image.Ready ? 1 : 0
    crop: true
    cache: false
    Behavior on opacity { NumberAnimation { duration: Style.duration(180); easing.type: Easing.OutCubic } }
  }
}
