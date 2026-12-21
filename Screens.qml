import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Ui

Column {
  id: screens
  required property var page
  readonly property var api: page.api
  readonly property var relay: page.relay
  readonly property var current: api.current
  readonly property var hardware: api.displays.find(d => d.name === current?.name)
  readonly property var logical: api.shownRects.find(d => d.name === current?.name)
  readonly property var trial: relay.trial
  readonly property bool locked: !!api.actionBusy || !!trial || !!relay.restoring
  spacing: Style.space(10)
  function pretty(mode) {
    const [size, rate] = mode.split("@");
    return size.replace("x", "×") + (rate ? "  ·  " + page.num(Math.round(rate)) + " Hz" : "");
  }
  function tryMode(mode) {
    relay.tryMode(current.name, mode, current.current + "@" + Number(current.refreshRate).toFixed(2), hardware?.scale, api.shownRects);
    api.setResolution(current.name, mode);
  }
  Component.onCompleted: {
    api.selectedName = "";
    api.refresh();
  }
  Connections {
    target: screens.relay
    // Unlike refresh(), this also repeats a read that began too early.
    function onRestored() { api.runNextAction(); }
  }
  Timer {
    interval: screens.trial ? 1500 : 5000
    repeat: true
    running: true
    onTriggered: api.refresh()
  }
  component Fact: RowLayout {
    property string label
    property string value
    width: parent?.width ?? 0
    Ink { text: parent.label; color: page.dim }
    Ink { text: parent.value; Layout.fillWidth: true; horizontalAlignment: Text.AlignRight }
  }
  Rectangle {
    visible: !!screens.trial
    width: parent.width
    height: Style.space(46)
    radius: Style.cornerRadius
    color: Qt.alpha(page.warning, .1)
    border.color: Qt.alpha(page.warning, .5)
    RowLayout {
      anchors.fill: parent
      anchors.leftMargin: Style.space(10)
      anchors.rightMargin: Style.space(8)
      spacing: Style.space(6)
      Column {
        Layout.fillWidth: true
        Ink { width: parent.width; text: (screens.trial?.name || "") + "  ·  " + screens.pretty(screens.trial?.mode || "") }
        Ink {
          width: parent.width
          text: page.t("reverting").arg(page.num(relay.trialLeft))
          color: page.warning
          font.pixelSize: Style.font.bodySmall
        }
      }
      Key { text: page.t("revert"); enabled: !api.actionBusy; onClicked: relay.endTrial(false) }
      Key { text: page.t("keep"); bordered: true; onClicked: relay.endTrial(true) }
    }
  }
  Ink {
    visible: !screens.current
    text: page.t("noMonitor")
    color: page.dim
  }
  Column {
    visible: !page.details
    width: parent.width
    spacing: Style.space(2)
    Repeater {
      model: api.segments.length
      Rectangle {
        id: row
        required property int index
        readonly property var display: api.segments[index] || ({})
        readonly property bool chosen: screens.current?.name === display.name
        readonly property bool many: api.segments.length > 1
        width: parent.width
        height: Style.space(46)
        radius: Style.cornerRadius
        color: many && chosen ? Qt.alpha(page.accent, .12) : many && (hover.hovered || activeFocus) ? Qt.alpha(page.ink, .07) : "transparent"
        border.width: activeFocus ? 1 : 0
        border.color: page.accent
        activeFocusOnTab: many
        Accessible.role: Accessible.RadioButton
        Accessible.name: display.title || ""
        Accessible.checked: chosen
        Accessible.onPressAction: api.selectDisplay(display.name)
        Keys.onReturnPressed: api.selectDisplay(display.name)
        Keys.onSpacePressed: api.selectDisplay(display.name)
        HoverHandler { id: hover; enabled: row.many; cursorShape: Qt.PointingHandCursor }
        TapHandler { enabled: row.many; onTapped: api.selectDisplay(row.display.name) }
        RowLayout {
          anchors.fill: parent
          anchors.leftMargin: row.many ? Style.space(9) : 0
          anchors.rightMargin: anchors.leftMargin
          spacing: Style.space(11)
          Rectangle {
            Layout.preferredWidth: Style.space(32)
            Layout.preferredHeight: Style.space(22)
            radius: Style.cornerRadius
            border.color: row.chosen ? page.accent : Qt.alpha(page.ink, .4)
            color: "transparent"
            Ink { anchors.centerIn: parent; text: page.num(row.index + 1); color: row.chosen ? page.accent : page.ink }
          }
          Column {
            Layout.fillWidth: true
            Ink { width: parent.width; text: row.display.title || "" }
            Ink {
              width: parent.width
              text: row.display.name + "  ·  " + row.display.specs
              color: page.dim
              font.pixelSize: Style.font.bodySmall
            }
          }
          Ink {
            visible: row.many && !!row.display.focused
            text: page.t("focused")
            color: page.dim
            font.pixelSize: Style.font.bodySmall
          }
        }
      }
    }
  }
  Section {
    visible: !page.details && api.currentBrightness >= 0
    title: page.t("brightness")
    Ink { text: page.num(brightness.value) + "%" }
  }
  Rail {
    id: brightness
    visible: !page.details && api.currentBrightness >= 0
    tone: page.warning
    width: parent.width
    from: 1
    value: api.currentBrightness
    onMoved: if (screens.current) api.setDisplayBrightness(screens.current.name, value)
  }
  Segments {
    readonly property var levels: [20, 45, 70, 100]
    visible: brightness.visible
    width: parent.width
    labels: levels.map(n => page.num(n) + "%")
    current: levels.indexOf(api.currentBrightness)
    onPicked: i => api.setDisplayBrightness(screens.current.name, levels[i])
  }
  Section { visible: resolution.visible; title: page.t("resolution") }
  Segments {
    id: resolution
    readonly property var modes: screens.current?.resolutions || []
    visible: !page.details && modes.length > 0
    width: parent.width
    enabled: !screens.locked
    labels: Array.from(modes, m => m.replace("x", "×"))
    current: modes.indexOf(screens.current?.current)
    onPicked: i => screens.tryMode(modes[i])
  }
  Section { visible: rates.visible; title: page.t("refreshRate"); note: "Hz" }
  Segments {
    id: rates
    readonly property var modes: screens.current?.refreshes || []
    visible: !page.details && modes.length > 0
    width: parent.width
    enabled: !screens.locked
    labels: Array.from(modes, m => page.num(Math.round(m.rate)))
    current: Array.from(modes).findIndex(m => Math.round(m.rate) === Math.round(screens.current?.refreshRate))
    onPicked: i => screens.tryMode(screens.current.current + "@" + modes[i].rate)
  }
  Section { visible: scales.visible; title: page.t("scale") }
  Segments {
    id: scales
    readonly property var steps: screens.current?.scales || []
    visible: !page.details && steps.length > 0
    width: parent.width
    enabled: !screens.locked
    labels: Array.from(steps, n => page.pct(Number(n)))
    current: screens.current?.scaleIndex ?? -1
    onPicked: i => api.setScale(screens.current.name, steps[i])
  }
  Section { visible: !page.details; title: page.t("textSize"); note: page.t("global") }
  RowLayout {
    visible: !page.details
    width: parent.width
    Ink { Layout.fillWidth: true; text: page.num(api.displayedTextPx()) + " px" }
    Key { text: "−"; tip: page.t("smaller"); onClicked: api.adjustTextSize(-1) }
    Key { text: "+"; tip: page.t("larger"); onClicked: api.adjustTextSize(1) }
  }

  Loader {
    active: page.details && api.shownRects.length > 0
    visible: active
    width: parent.width
    sourceComponent: Arrange { page: screens.page; locked: screens.locked }
  }
  Section { visible: page.details && !!screens.current; title: page.t("rotation"); note: screens.current?.name || "" }
  Segments {
    visible: page.details && !!screens.current
    width: parent.width
    enabled: !screens.locked
    labels: [0, 1, 2, 3].map(n => page.num(n * 90) + "°")
    current: Number(screens.hardware?.transform || 0) % 4
    onPicked: i => api.setRotation(screens.current.name, i * 90)
  }
  Section { visible: page.details && !!screens.current; title: page.t("details"); note: screens.current?.name || "" }
  GridLayout {
    visible: page.details && !!screens.current
    width: parent.width
    columns: 2
    uniformCellWidths: true
    columnSpacing: Style.space(26)
    rowSpacing: Style.space(6)
    Fact {
      Layout.fillWidth: true
      label: page.t("desktop")
      value: screens.logical ? screens.logical.w + " × " + screens.logical.h : "—"
    }
    Fact {
      readonly property var d: screens.hardware
      Layout.fillWidth: true
      label: page.t("diagonal")
      value: d?.physicalWidth && d.physicalHeight ? page.num(Math.hypot(d.physicalWidth, d.physicalHeight) / 25.4, 1) + "″" : "—"
    }
    Fact {
      Layout.fillWidth: true
      label: page.t("maker")
      value: screens.hardware?.make || "—"
    }
    Fact {
      Layout.fillWidth: true
      label: page.t("size")
      value: screens.hardware?.physicalWidth ? screens.hardware.physicalWidth + " × " + screens.hardware.physicalHeight + " mm" : "—"
    }
  }
  Key {
    visible: page.details && !!api.mirrorAvailable
    width: parent.width
    bordered: true
    enabled: !screens.locked
    iconText: "󰍺"
    text: page.t(api.mirrorEnabled ? "extend" : "mirror")
    onClicked: api.setMirror(!api.mirrorEnabled)
  }
}
