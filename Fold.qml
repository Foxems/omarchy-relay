import QtQuick
import qs.Commons

// Something that unfolds in place. It fades in while a Stack makes the room,
// and leaves at once, so nothing is drawn over what moves up.
Column {
  property bool open: false
  width: parent?.width ?? 0
  visible: open
  opacity: open ? 1 : 0
  Behavior on opacity { NumberAnimation { duration: Style.duration(200); easing.type: Easing.OutCubic } }
}
