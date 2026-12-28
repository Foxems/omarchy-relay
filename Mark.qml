import QtQuick
import qs.Commons
import qs.Commons as C

// Three channels, the same faders as the cover.
Item {
  id: mark
  property color ink: C.Color.accent
  // The faders move to another mix while Relay is open.
  property bool lively: false
  width: 20
  height: 20
  Repeater {
    model: [0.32, 0.72, 0.42]
    Rectangle {
      required property int index
      required property real modelData
      width: mark.width * .11
      height: mark.height
      radius: width / 2
      color: mark.ink
      x: mark.width * (.15 + .35 * index) - width / 2
      Rectangle {
        width: mark.width * .29
        height: mark.height * .25
        radius: mark.width * .07
        color: mark.ink
        anchors.horizontalCenter: parent.horizontalCenter
        y: mark.height * (mark.lively ? [.68, .3, .74][parent.index] : parent.modelData) - height / 2
        Behavior on y { NumberAnimation { duration: Style.duration(260); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut } }
      }
    }
  }
}
