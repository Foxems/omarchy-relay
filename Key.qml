import QtQuick
import QtQuick.Controls
import qs.Commons
import qs.Commons as C
import qs.Ui

AbstractButton {
  id: key
  property bool selected: false
  property bool bordered: false
  property bool glyph: false
  property bool leftAlign: false
  property string iconText
  property string tip
  readonly property string symbol: glyph ? text : iconText
  readonly property color ink: C.Color.popups.text
  readonly property color accent: C.Color.accent
  readonly property bool hot: hovered || visualFocus
  readonly property color tone: selected || hot ? accent : ink
  readonly property int inset: Style.space(10)
  readonly property int lead: iconText ? Style.space(22) : 0
  hoverEnabled: true
  implicitHeight: Style.space(30)
  implicitWidth: glyph || !text ? implicitHeight : label.implicitWidth + lead + 2 * inset
  opacity: enabled ? 1 : .45
  focusPolicy: Qt.StrongFocus
  Accessible.name: tip || text
  Keys.onReturnPressed: click()
  background: Rectangle {
    radius: Style.cornerRadius
    color: key.selected || key.down ? Qt.alpha(key.accent, .16) : key.hot ? Qt.alpha(key.ink, .09) : "transparent"
    border.width: key.visualFocus || (key.bordered && !key.selected) ? 1 : 0
    border.color: key.visualFocus ? key.accent : Qt.alpha(key.ink, .22)
    Behavior on color {
      ColorAnimation {
        duration: Style.duration(100)
        easing.type: Easing.OutCubic
      }
    }
  }
  contentItem: Item {
    Row {
      x: key.leftAlign ? key.inset : Math.round((parent.width - width) / 2)
      height: parent.height
      spacing: Style.space(6)
      OpticalGlyph {
        visible: !!key.symbol
        text: key.symbol
        color: key.tone
        width: Style.space(16)
        height: parent.height
        paintedSize: Style.space(key.symbol === "󰅖" ? 11 : 14)
        fontSize: Style.font.iconLarge
      }
      Ink {
        id: label
        visible: !key.glyph && !!key.text
        text: key.text
        color: key.tone
        height: parent.height
        width: Math.max(0, Math.min(implicitWidth, key.width - key.lead - 2 * (key.leftAlign ? key.inset : Style.space(4))))
      }
    }
  }
  HoverHandler {
    cursorShape: Qt.PointingHandCursor
  }
  Loader {
    active: key.hovered && !!key.tip
    anchors.fill: parent
    sourceComponent: PanelToolTip { visible: true; text: key.tip }
  }
}
