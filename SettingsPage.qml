import QtQuick
import QtQuick.Layouts
import qs.Commons

Column {
  id: settings
  required property var page
  readonly property var relay: page.relay
  spacing: Style.space(6)
  function t(key) { return page.t(key); }
  Section {
    title: settings.t("panels")
    note: page.num(relay.keys.filter(k => relay.uses(k)).length) + " / " + page.num(relay.keys.length)
    Key { text: settings.t("allStock"); onClicked: relay.save("all", false) }
    Key { text: settings.t("all"); onClicked: relay.save("all", true) }
  }
  Repeater {
    model: relay.keys
    Line {
      required property string modelData
      required property int index
      readonly property bool useRelay: relay.uses(modelData)
      spacing: Style.space(12)
      Symbol { text: relay.icons[index]; color: useRelay ? page.accent : page.dim }
      Column {
        Layout.fillWidth: true
        Ink { width: parent.width; text: settings.t(modelData) }
        Detail { text: modelData !== "media" && !relay.present(modelData) ? settings.t("missing") : settings.t(modelData + "Hint") }
      }
      Lever { label: settings.t(modelData); checked: useRelay; onToggled: relay.save(modelData, !useRelay) }
    }
  }
  Detail { text: settings.t("panelsHint"); wrapMode: Text.Wrap }
  component Choices: Repeater {
    Line {
      required property string modelData
      readonly property bool on: relay.on(modelData)
      height: Style.space(26)
      // Without a chosen city there is no time to switch off.
      visible: modelData !== "clockTime" || !!relay.options.clockPin
      Ink { Layout.fillWidth: true; text: settings.t(modelData) }
      Lever { label: settings.t(modelData); checked: on; onToggled: relay.save(modelData, !on) }
    }
  }
  Section { title: settings.t("inBar") }
  Choices { model: ["weatherTemp", "rainBar", "trackTitle", "agentLow", "clockTime"] }
  Section { title: settings.t("inPanels") }
  Choices { model: ["appIcons", "hideName", "autoQuota"] }
  Detail { text: settings.t("quotaHint"); wrapMode: Text.Wrap }
}
