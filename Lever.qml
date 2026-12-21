import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Ui

ToggleSwitch {
  property string label
  Layout.rightMargin: -cursorPad
  trackHeight: Style.space(18)
  opacity: enabled ? 1 : .45
  activeFocusOnTab: true
  hasCursor: activeFocus
  Accessible.role: Accessible.CheckBox
  Accessible.name: label
  Accessible.checked: checked
  Accessible.onPressAction: toggled()
  Keys.onSpacePressed: toggled()
  Keys.onReturnPressed: toggled()
}
