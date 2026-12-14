import QtQuick
import QtQuick.Controls
import qs.Commons
import qs.Commons as C

AbstractButton {
  id: key
  property bool selected: false
  property bool bordered: false
  property bool glyph: false
  property bool leftAlign: false
  readonly property color ink: C.Color.popups.text
  readonly property color accent: C.Color.accent
  readonly property bool hot: hovered || visualFocus
  hoverEnabled: true
  implicitHeight: Style.space(30)
  implicitWidth: Math.max(implicitHeight, label.implicitWidth + Style.space(glyph ? 10 : 18))
  opacity: enabled ? 1 : .45
  focusPolicy: Qt.StrongFocus
  Keys.onReturnPressed: click()
  background: Rectangle {
    radius: Style.cornerRadius
    color: key.selected || key.down ? Qt.alpha(key.accent, .16) : key.hot ? Qt.alpha(key.ink, .09) : "transparent"
    border.width: key.visualFocus || key.bordered ? 1 : 0
    border.color: key.hot || key.selected ? key.accent : Qt.alpha(key.ink, .22)
    Behavior on color {
      ColorAnimation {
        duration: Style.duration(100)
        easing.type: Easing.OutCubic
      }
    }
  }
  contentItem: Ink {
    id: label
    text: key.text
    font.pixelSize: key.glyph ? Style.font.iconLarge : Style.font.body
    font.bold: key.selected
    color: key.selected || key.hot ? key.accent : key.ink
    horizontalAlignment: key.leftAlign ? Text.AlignLeft : Text.AlignHCenter
    leftPadding: key.leftAlign ? Style.space(8) : 0
  }
  HoverHandler {
    cursorShape: Qt.PointingHandCursor
  }
}
