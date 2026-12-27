import QtQuick
import qs.Commons
import qs.Commons as C

// The small spaced capitals above a value or a group.
Ink {
  color: Qt.alpha(C.Color.popups.text, .71)
  font.pixelSize: Style.font.bodySmall
  font.capitalization: Font.AllUppercase
  font.letterSpacing: Style.space(1)
}
