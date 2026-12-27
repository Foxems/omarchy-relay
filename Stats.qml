import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Commons as C

// A row of equal columns, each a caption over its value.
Line {
  id: stats
  property var labels: []
  property var values: []
  property var tones: []
  Repeater {
    model: stats.labels.length
    Column {
      required property int index
      Layout.fillWidth: true
      Layout.preferredWidth: 1
      Caption { text: stats.labels[index] ?? ""; width: parent.width; height: Style.space(20) }
      Ink {
        text: stats.values[index] ?? ""
        width: parent.width
        color: stats.tones[index] || C.Color.popups.text
        font.pixelSize: Style.font.title
        font.bold: true
      }
    }
  }
}
