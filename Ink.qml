import QtQuick
import qs.Commons
import qs.Commons as C

Text {
  textFormat: Text.PlainText
  property int px: 14
  property bool mono: false
  font.family: mono ? Style.font.family : "Adwaita Sans"
  font.pixelSize: Style.space(px)
  color: C.Color.popups.text
  elide: Text.ElideRight
  verticalAlignment: Text.AlignVCenter
}
