import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Commons as C
import qs.Ui

// A quiet caption with a rule. Anything declared inside sits after the rule.
RowLayout {
  id: section
  property string title
  property string note
  width: parent?.width ?? 0
  height: Math.max(implicitHeight, Style.space(26))
  spacing: Style.space(10)
  Ink {
    text: section.title
    color: Qt.alpha(C.Color.popups.text, .71)
    font.pixelSize: Style.font.bodySmall
    font.capitalization: Font.AllUppercase
    font.letterSpacing: Style.space(1)
  }
  Ink {
    visible: !!section.note
    text: section.note
    color: C.Color.accent
    font.pixelSize: Style.font.bodySmall
  }
  PanelSeparator { Layout.fillWidth: true }
}
