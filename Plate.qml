import QtQuick
import QtQuick.Controls
import qs.Commons
import qs.Commons as C

// A whole area that acts as one button. What goes inside brings its own layout.
AbstractButton {
  id: plate
  property bool selected: false
  property bool filled: false
  property string tip
  readonly property bool hot: enabled && (hovered || visualFocus)
  padding: Style.space(8)
  hoverEnabled: true
  focusPolicy: Qt.StrongFocus
  Accessible.name: tip || text
  Keys.onReturnPressed: click()
  // Gives a little when pressed. Its own buttons keep their own press.
  scale: down ? .985 : 1
  Behavior on scale { NumberAnimation { duration: Style.duration(120); easing.type: Easing.OutCubic } }
  background: Rectangle {
    radius: Style.cornerRadius
    color: plate.selected ? Qt.alpha(C.Color.accent, plate.hot ? .24 : .16)
      : plate.hot ? Qt.alpha(C.Color.popups.text, .09) : plate.filled ? Qt.alpha(C.Color.popups.text, .045) : "transparent"
    border.width: plate.visualFocus ? 1 : 0
    border.color: C.Color.accent
    Behavior on color { ColorAnimation { duration: Style.duration(120); easing.type: Easing.OutCubic } }
  }
  HoverHandler { enabled: plate.enabled; cursorShape: Qt.PointingHandCursor }
}
