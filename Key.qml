import QtQuick
import QtQuick.Controls
import qs.Commons
import qs.Commons as C

AbstractButton {
  id: key
  property bool selected: false
  property bool prominent: false
  property bool glyph: false
  property color ink: C.Color.popups.text
  property color accent: C.Color.accent
  hoverEnabled: true
  implicitHeight: Style.space(34)
  implicitWidth: Math.max(implicitHeight, label.implicitWidth + Style.space(glyph ? 12 : 24))
  opacity: enabled ? 1 : 0.4
  focusPolicy: Qt.StrongFocus
  Keys.onReturnPressed: click()
  background: Rectangle {
    radius: Style.space(9)
    color: key.prominent ? key.accent : Qt.alpha(key.selected ? key.accent : key.ink, (key.down ? .23 : key.hovered ? .14 : .065) + (key.selected ? .1 : 0))
    border.width: key.visualFocus ? 2 : 0
    border.color: key.ink
    Behavior on color {
      ColorAnimation {
        duration: Style.duration(110)
      }
    }
  }
  contentItem: Ink {
    id: label
    text: key.text
    px: key.glyph ? 18 : 13
    mono: key.glyph
    font.weight: Font.DemiBold
    color: key.prominent ? C.Color.popups.background : key.selected ? key.accent : key.ink
    horizontalAlignment: Text.AlignHCenter
  }
  HoverHandler {
    cursorShape: Qt.PointingHandCursor
  }
}
