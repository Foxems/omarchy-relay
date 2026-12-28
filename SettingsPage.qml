import QtQuick
import QtQuick.Layouts
import qs.Commons

Stack {
  id: settings
  readonly property var relay: page.relay
  spacing: Style.space(6)
  function t(key) { return page.t(key); }
  // The whole plugin first, and only then its parts.
  property bool leaving: false
  Rectangle {
    width: parent.width
    height: master.implicitHeight + 2 * master.y
    radius: Style.cornerRadius
    color: settings.leaving ? Qt.alpha(page.warning, .1) : Qt.alpha(page.accent, .1)
    Behavior on color { ColorAnimation { duration: Style.duration(160); easing.type: Easing.OutCubic } }
    Column {
      id: master
      x: Style.space(10)
      y: Style.space(8)
      width: parent.width - 2 * x
      spacing: Style.space(8)
      Line {
        spacing: Style.space(12)
        Symbol { text: "󰐥"; color: settings.leaving ? page.warning : page.accent }
        Column {
          Layout.fillWidth: true
          Ink { width: parent.width; text: "Relay"; font.bold: true }
          Detail { text: settings.t("masterHint") }
        }
        Lever { label: "Relay"; checked: !settings.leaving; onToggled: settings.leaving = !settings.leaving }
      }
      Fold {
        open: settings.leaving
        spacing: Style.space(8)
        Detail { text: settings.t("offHint"); wrapMode: Text.Wrap }
        Line {
          Item { Layout.fillWidth: true }
          Key { text: settings.t("cancel"); onClicked: settings.leaving = false }
          Key {
            iconText: "󰐥"
            text: settings.t("turnOff")
            primary: true
            onClicked: {
              page.host.close();
              relay.turnOff();
            }
          }
        }
      }
    }
  }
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
      readonly property int choice: relay.gone(modelData) ? 2 : relay.uses(modelData) ? 0 : 1
      spacing: Style.space(12)
      Symbol { text: relay.icons[index]; color: choice === 0 ? page.accent : page.dim; opacity: choice === 2 ? .5 : 1 }
      Column {
        Layout.fillWidth: true
        Ink { width: parent.width; text: settings.t(modelData) }
        Detail { text: choice !== 2 && modelData !== "media" && !relay.present(modelData) ? settings.t("missing") : settings.t(modelData + "Hint") }
      }
      Segments {
        objectName: "choice-" + modelData
        labels: ["Relay", "Omarchy", settings.t("off")]
        current: choice
        onPicked: i => relay.save(modelData, [true, false, "hidden"][i])
      }
    }
  }
  Detail { text: settings.t("panelsHint"); wrapMode: Text.Wrap }
  component Choices: Repeater {
    Line {
      required property string modelData
      readonly property bool on: relay.on(modelData)
      height: Style.space(26)
      // Only what Relay draws can say more. Without a chosen city there is
      // no time to switch off either.
      readonly property string panel: ({weatherTemp: "weather", rainBar: "weather", trackTitle: "media", agentLow: "agents", clockTime: "elsewhen"})[modelData] || ""
      visible: (!panel || relay.uses(panel)) && (modelData !== "clockTime" || !!relay.options.clockPin)
      Ink { Layout.fillWidth: true; text: settings.t(modelData) }
      Lever { label: settings.t(modelData); checked: on; onToggled: relay.save(modelData, !on) }
    }
  }
  Section { visible: ["weather", "media", "agents"].some(k => relay.uses(k)) || relay.uses("elsewhen") && !!relay.options.clockPin; title: settings.t("inBar") }
  Choices { model: ["weatherTemp", "rainBar", "trackTitle", "agentLow", "clockTime"] }
  Section { title: settings.t("inPanels") }
  Choices { model: ["appIcons", "hideName", "autoQuota"] }
  Detail { text: settings.t("quotaHint"); wrapMode: Text.Wrap }
}
