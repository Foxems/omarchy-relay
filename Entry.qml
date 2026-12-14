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
  }
}
