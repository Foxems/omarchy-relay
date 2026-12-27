import QtQuick
import qs.Commons
import qs.Commons as C

Ink {
  width: parent?.width ?? 0
  color: Qt.alpha(C.Color.popups.text, .71)
  font.pixelSize: Style.font.bodySmall
}
