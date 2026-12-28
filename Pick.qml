import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.Commons
import qs.Commons as C

// A search result: a name, and quieter where it is.
AbstractButton {
  id: pick
  property string name
  property string note
  property string trailing
  property bool current: false
  readonly property bool hot: hovered || visualFocus || current
  width: parent?.width ?? 0
  implicitHeight: Style.space(32)
  hoverEnabled: true
  focusPolicy: Qt.StrongFocus
  Accessible.name: name + " " + note
  Keys.onReturnPressed: click()
  background: Rectangle {
    radius: Style.cornerRadius
    color: pick.current ? Qt.alpha(C.Color.accent, .14) : pick.hot ? Qt.alpha(C.Color.popups.text, .07) : "transparent"
    border.width: pick.visualFocus ? 1 : 0
    border.color: C.Color.accent
    Behavior on color { ColorAnimation { duration: Style.duration(100); easing.type: Easing.OutCubic } }
  }
  contentItem: RowLayout {
    spacing: Style.space(10)
    Ink { Layout.leftMargin: Style.space(9); Layout.maximumWidth: pick.width * .5; text: pick.name; color: pick.current ? C.Color.accent : C.Color.popups.text }
    Ink { Layout.fillWidth: true; text: pick.note; color: Qt.alpha(C.Color.popups.text, .71); font.pixelSize: Style.font.bodySmall }
    Ink { Layout.rightMargin: Style.space(9); text: pick.trailing; color: Qt.alpha(C.Color.popups.text, .71); font.pixelSize: Style.font.bodySmall }
  }
  HoverHandler { cursorShape: Qt.PointingHandCursor }
}
