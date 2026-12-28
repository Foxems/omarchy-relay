import QtQuick
import qs.Commons
import qs.Commons as C

// The track's artwork, or a record with the player's icon while there is none.
Rectangle {
  id: cover
  property var player: null
  readonly property string art: /^(file|https?|data):/.test(player?.trackArtUrl || "") ? player.trackArtUrl : ""
  // Width over height of what is shown, so a video's still can have its width.
  readonly property real ratio: front.shown && front.shape > 0 ? front.shape : 1
  readonly property bool pictured: front.shown
  implicitWidth: Style.space(48)
  implicitHeight: implicitWidth
  color: Qt.alpha(C.Color.accent, .1)
  radius: Style.cornerRadius
  clip: true
  readonly property real disc: Math.min(width, height)
  Repeater {
    model: 4
    Rectangle {
      required property int index
      anchors.centerIn: parent
      width: Math.round(cover.disc * (.87 - index * .105))
      height: width
      radius: width / 2
      color: index === 3 ? C.Color.accent : C.Color.popups.background
      border.color: Qt.alpha(C.Color.popups.text, .22)
    }
  }
  AppIcon {
    anchors.centerIn: parent
    width: Math.round(cover.disc * .3)
    height: width
    visible: !!cover.player
    candidates: [cover.player?.desktopEntry, cover.player?.identity]
    fallback: ""
  }
  Rectangle {
    anchors.centerIn: parent
    visible: !cover.player
    width: Math.round(cover.disc * .1)
    height: width
    radius: width / 2
    color: C.Color.popups.background
  }

  // Two frames take turns: the next artwork loads behind the one on show and
  // fades in over it, so a new track never flashes empty.
  component Frame: Image {
    id: frame
    readonly property bool shown: cover.front === frame && status === Image.Ready
    readonly property real shape: status === Image.Ready && implicitHeight > 0 ? implicitWidth / implicitHeight : 0
    readonly property bool vector: /\.svgz?([?#].*)?$|^data:image\/svg/i.test(String(source))
    // Decoded once, bounded by the cover's height. Its width may animate, and
    // following that would read the file again for every step.
    readonly property int bound: vector ? 0 : Math.ceil(cover.height * 2 * Screen.devicePixelRatio)
    sourceSize: Qt.size(bound, bound)
    readonly property real fit: implicitWidth > 0 && implicitHeight > 0 ? Math.max(cover.width / implicitWidth, cover.height / implicitHeight) : 0
    anchors.centerIn: parent
    width: implicitWidth * fit
    height: implicitHeight * fit
    z: cover.front === frame ? 1 : 0
    asynchronous: true
    cache: false
    // The one being replaced stays underneath until it is covered.
    opacity: shown || gone.running && status === Image.Ready ? 1 : 0
    scale: shown || gone.running ? 1 : 1.05
    Behavior on opacity { NumberAnimation { duration: Style.duration(240); easing.type: Easing.OutCubic } }
    Behavior on scale { NumberAnimation { duration: Style.duration(280); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut } }
    onStatusChanged: {
      if (cover.front === frame || String(source) !== cover.art || status !== Image.Ready) return;
      late.stop();
      cover.front = frame;
      gone.restart();
    }
  }
  Frame { id: one }
  Frame { id: two }
  property Item front: one
  function load() {
    const back = front === one ? two : one;
    gone.stop();
    late.stop();
    if (!art) {
      one.source = two.source = "";
    } else if (String(front.source) === art) {
      back.source = "";
    } else if (front.status !== Image.Ready) {
      back.source = "";
      front.source = art;
    } else {
      back.source = art;
      late.restart();
    }
  }
  onArtChanged: load()
  Component.onCompleted: load()
  Timer { id: gone; interval: 320; onTriggered: (cover.front === one ? two : one).source = "" }
  // Artwork that is slow or can't be read must not keep the last track's up.
  Timer { id: late; interval: 1500; onTriggered: cover.front.source = "" }
}
