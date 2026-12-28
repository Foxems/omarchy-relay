import QtQuick
import QtQuick.Controls
import qs.Commons
import qs.Commons as C

TextField {
  id: field
  width: parent.width
  font.family: Style.font.family
  font.pixelSize: Style.font.body
  padding: Style.space(9)
  color: C.Color.popups.text
  placeholderTextColor: Qt.alpha(color, .65)
  selectByMouse: true
  background: Rectangle {
    color: Qt.alpha(field.color, .04)
    border.color: field.activeFocus ? C.Color.accent : Qt.alpha(field.color, .2)
    radius: Style.cornerRadius
    Behavior on border.color { ColorAnimation { duration: Style.duration(120); easing.type: Easing.OutCubic } }
    // An underline that opens from the middle once the field listens.
    Rectangle {
      anchors.horizontalCenter: parent.horizontalCenter
      anchors.bottom: parent.bottom
      width: field.activeFocus ? parent.width : 0
      height: Style.space(2)
      color: C.Color.accent
      Behavior on width { NumberAnimation { duration: Style.duration(200); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut } }
    }
  }
}
