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
  // Filled, for the one main action of a panel.
  property bool primary: false
  // Steps back until its row or the button itself is pointed at.
  property bool quiet: false
  property string iconText
  property string tip
  readonly property string symbol: glyph ? text : iconText
  readonly property color ink: C.Color.popups.text
  readonly property color accent: C.Color.accent
  readonly property bool hot: hovered || visualFocus
  readonly property color tone: primary ? C.Color.popups.background : selected || hot ? accent : quiet ? Qt.alpha(ink, .6) : ink
  // Small gestures a glyph makes under the pointer: degrees to turn, and
  // pixels to lean toward where it leads.
  property real twist: 0
  property real lean: 0
  // Goes round once when clicked, for reading something again.
  property bool whirls: false
  property real whirl: 0
  onClicked: if (whirls) once.restart()
  NumberAnimation { id: once; target: key; property: "whirl"; from: 0; to: 360; duration: Style.duration(280); easing.type: Easing.OutCubic; onFinished: key.whirl = 0 }
  property bool settled: false
  Component.onCompleted: settled = true
  // One icon replacing another, like pause for play, arrives rather than blinks.
  onSymbolChanged: if (settled) swap.restart()
  property real arrival: 1
  NumberAnimation { id: swap; target: key; property: "arrival"; from: 0; to: 1; duration: Style.duration(180); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut }
  property int glyphSize: symbol === "󰅖" ? 11 : 14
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
    color: key.primary ? (key.hot ? Qt.lighter(key.accent, 1.12) : key.accent) : key.selected || key.down ? Qt.alpha(key.accent, .16) : key.hot ? Qt.alpha(key.ink, .09) : "transparent"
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
    scale: key.down ? .95 : 1
    Behavior on scale { NumberAnimation { duration: Style.duration(120); easing.type: Easing.OutCubic } }
    Row {
      x: key.leftAlign ? key.inset : Math.round((parent.width - width) / 2)
      height: parent.height
      spacing: Style.space(6)
      OpticalGlyph {
        visible: !!key.symbol
        text: key.symbol
        color: key.tone
        width: Style.space(Math.max(16, key.glyphSize))
        height: parent.height
        paintedSize: Style.space(key.glyphSize)
        fontSize: Math.max(Style.font.iconLarge, Style.space(key.glyphSize + 4))
        opacity: .2 + .8 * key.arrival
        scale: .8 + .2 * key.arrival
        rotation: (key.hot ? key.twist : 0) + key.whirl
        transform: Translate {
          x: key.hot ? key.lean : 0
          Behavior on x { NumberAnimation { duration: Style.duration(160); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut } }
        }
        Behavior on rotation { enabled: !once.running; NumberAnimation { duration: Style.duration(240); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut } }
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
