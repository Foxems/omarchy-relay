import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.Commons
import qs.Commons as C

// One choice out of a few, in a single frame. The model is a count, so a
// refreshed list of the same labels keeps keyboard focus.
Rectangle {
  id: strip
  property var labels: []
  property int current: -1
  signal picked(int index)
  implicitHeight: Style.space(30)
  implicitWidth: cells.implicitWidth + 2
  color: "transparent"
  radius: Style.cornerRadius
  border.color: Qt.alpha(C.Color.popups.text, .18)
  opacity: enabled ? 1 : .45
  // The mark slides to a choice that was clicked, and is simply there otherwise.
  property bool sliding: false
  property Item target: null
  Rectangle {
    visible: !!strip.target?.selected
    x: cells.x + (strip.target?.x ?? 0)
    y: cells.y
    width: strip.target?.width ?? 0
    height: cells.height
    radius: Math.max(0, Style.cornerRadius - 1)
    color: Qt.alpha(C.Color.accent, .16)
    Behavior on x {
      enabled: strip.sliding
      NumberAnimation { duration: Style.duration(180); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut; onRunningChanged: if (!running) strip.sliding = false }
    }
  }
  RowLayout {
    id: cells
    anchors.fill: parent
    anchors.margins: 1
    spacing: 0
    uniformCellSizes: strip.Layout.fillWidth || strip.width > implicitWidth + 2
    Repeater {
      model: strip.labels.length
      AbstractButton {
        id: cell
        required property int index
        readonly property bool selected: index === strip.current
        readonly property bool hot: hovered || visualFocus
        onSelectedChanged: if (selected) strip.target = cell
        Component.onCompleted: if (selected) strip.target = cell
        Layout.fillWidth: true
        Layout.fillHeight: true
        implicitWidth: caption.implicitWidth + Style.space(18)
        text: strip.labels[index] ?? ""
        focusPolicy: Qt.StrongFocus
        hoverEnabled: true
        Accessible.role: Accessible.RadioButton
        Accessible.checked: selected
        Keys.onReturnPressed: click()
        onClicked: if (!selected) {
          strip.sliding = Style.duration(1) > 0;
          strip.picked(index);
        }
        background: Rectangle {
          radius: Math.max(0, Style.cornerRadius - 1)
          color: !cell.selected && cell.hot ? Qt.alpha(C.Color.popups.text, .07) : "transparent"
          border.width: cell.visualFocus ? 1 : 0
          border.color: C.Color.accent
          Behavior on color { ColorAnimation { duration: Style.duration(100); easing.type: Easing.OutCubic } }
        }
        contentItem: Ink {
          id: caption
          text: cell.text
          horizontalAlignment: Text.AlignHCenter
          color: cell.selected || cell.hot ? C.Color.accent : C.Color.popups.text
        }
        HoverHandler { cursorShape: Qt.PointingHandCursor }
      }
    }
  }
}
