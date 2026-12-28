import QtQuick
import qs.Commons

// A page's column. When something above unfolds or goes, the rest glides to
// its new place alongside the card, which grows at the same pace.
Column {
  id: stack
  required property var page
  move: Transition {
    enabled: !stack.page.turning
    NumberAnimation { property: "y"; duration: Style.duration(200); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut }
  }
}
