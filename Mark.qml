import QtQuick
import qs.Commons as C

// Three channels, the same faders as the cover.
Item {
  id: mark
  property color ink: C.Color.accent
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
        y: mark.height * parent.modelData - height / 2
      }
    }
  }
}
