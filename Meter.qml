import QtQuick
import qs.Commons
import qs.Commons as C

Rectangle {
  id: meter
  property real fraction
  property color tone: C.Color.accent
  implicitWidth: Style.space(60)
  implicitHeight: Style.space(4)
  color: Qt.alpha(C.Color.popups.text, .12)
  radius: Style.cornerRadius
  Rectangle {
    width: parent.width * Math.max(0, Math.min(1, meter.fraction))
    height: parent.height
    radius: parent.radius
    color: meter.tone
    Behavior on width { NumberAnimation { duration: Style.duration(180); easing.type: Easing.OutCubic } }
  }
}
