import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Commons
import qs.Commons as C

PanelWindow {
  id: badge
  required property var modelData
  property var displays: []
  readonly property int number: Array.from(displays).findIndex(d => d.name === modelData.name) + 1
  screen: modelData
  visible: number > 0
  color: "transparent"
  implicitWidth: card.width
  implicitHeight: card.height
  exclusionMode: ExclusionMode.Ignore
  mask: Region {}
  WlrLayershell.namespace: "relay-identify"
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
  Rectangle {
    id: card
    width: Math.max(Style.space(190), column.implicitWidth + Style.space(48))
    height: column.implicitHeight + Style.space(36)
    color: C.Color.popups.background
    border.color: C.Color.accent
    border.width: 2
    radius: Style.cornerRadius
    Column {
      id: column
      anchors.centerIn: parent
      spacing: Style.space(4)
      Ink {
        anchors.horizontalCenter: parent.horizontalCenter
        text: C.I18n.formatNumber(badge.number)
        color: C.Color.accent
        font.pixelSize: Style.space(76)
      }
      Ink { anchors.horizontalCenter: parent.horizontalCenter; text: badge.displays[badge.number - 1]?.title || "" }
      Ink {
        anchors.horizontalCenter: parent.horizontalCenter
        text: badge.modelData.name
        opacity: .71
        font.pixelSize: Style.font.bodySmall
      }
    }
  }
}
