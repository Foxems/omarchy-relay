import QtQuick
import QtQuick.Controls
import qs.Commons
import qs.Commons as C

Slider {
  id: slider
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
    height: Style.space(6)
    radius: height / 2
    color: Qt.alpha(C.Color.popups.text, .12)
    Rectangle {
      width: slider.position * parent.width
      height: parent.height
      radius: parent.radius
      color: C.Color.accent
    }
  }
  handle: Rectangle {
    x: slider.leftPadding + slider.visualPosition * (slider.availableWidth - width)
    y: (slider.height - height) / 2
    width: Style.space(slider.pressed || slider.visualFocus ? 18 : 14)
    height: width
    radius: width / 2
    color: C.Color.popups.text
  }
}
