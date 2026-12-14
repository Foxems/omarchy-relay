import QtQuick
import QtQuick.Controls
import qs.Commons
import qs.Commons as C

Slider {
  id: slider
  property color tone: C.Color.accent
  from: 0
  to: 100
  stepSize: 1
  implicitHeight: Style.space(24)
  leftPadding: Style.space(8)
  rightPadding: leftPadding
  background: Rectangle {
    x: slider.leftPadding
    y: (slider.height - height) / 2
    width: slider.availableWidth
    height: Style.space(4)
    radius: Style.cornerRadius
    color: Qt.alpha(C.Color.popups.text, .12)
    Rectangle {
      width: slider.position * parent.width
      height: parent.height
      radius: parent.radius
      color: slider.tone
    }
  }
  handle: Rectangle {
    x: slider.leftPadding + slider.visualPosition * (slider.availableWidth - width)
    y: (slider.height - height) / 2
    width: Style.space(slider.pressed || slider.visualFocus ? 10 : 7)
    height: Style.space(14)
    radius: Style.cornerRadius
    color: C.Color.popups.text
  }
}
