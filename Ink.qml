import QtQuick
import qs.Commons
import qs.Commons as C

Text {
  textFormat: Text.PlainText
  font.family: Style.font.family
  font.pixelSize: Style.font.body
  color: C.Color.popups.text
  elide: Text.ElideRight
  verticalAlignment: Text.AlignVCenter
}
