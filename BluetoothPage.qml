import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Ui

Column {
  id: radioPane
  required property var page
  readonly property var api: page.api
  readonly property var relay: page.relay
  function t(key) { return page.t(key); }
  function s(n) { return Style.space(n); }
  function num(v, d = 0) { return page.num(v, d); }
  function pct(v) { return page.pct(v); }
  spacing: s(9)
  readonly property bool powered: !!api.adapter?.enabled
  property bool saved: true
  property string removing: ""
  component Forget: Key {
    required property var device
    visible: page.details
    quiet: true
    readonly property bool confirming: !!device?.address && radioPane.removing === device.address
    text: t(confirming ? "confirm" : "forget")
    selected: confirming
    enabled: !!device?.address && !api.pendingAction(device.address)
    onClicked: {
      if (!confirming) {
        radioPane.removing = device.address;
        clearConfirmation.restart();
      } else {
        radioPane.removing = "";
        api.forgetDevice(device);
      }
    }
  }
  Timer { id: clearConfirmation; interval: 4000; onTriggered: radioPane.removing = "" }
  Connections {
    target: page
    function onDetailsChanged() {
      radioPane.removing = "";
      if (page.details) radioPane.saved = true;
    }
  }
  property bool ownsScan: false
  function finishScan() {
    // Let the native cleanup handle a delayed BlueZ acknowledgement.
    if (ownsScan && api)
      api.owesDiscoveryStop = true;
    ownsScan = false;
    scan.stop();
  }
  Component.onDestruction: finishScan()
  onPoweredChanged: if (!powered && scan.running) finishScan()
  Timer { id: scan; interval: 30000; onTriggered: radioPane.finishScan() }
  Line {
    Symbol { text: "󰂱"; color: radioPane.powered ? page.accent : page.dim }
    Ink {
      Layout.fillWidth: true
      text: !api.adapter ? t("noAdapter") : !radioPane.powered ? t("off") : api.connectedDevices.length ? t("connected").arg(num(api.connectedDevices.length)) : t("on")
    }
    Key {
      visible: radioPane.powered
      selected: scan.running
      bordered: true
      iconText: scan.running ? "󰅖" : "󰍉"
      text: t(scan.running ? "stop" : "scan")
      onClicked: {
        if (scan.running) {
          radioPane.finishScan();
          return;
        }
        radioPane.ownsScan = !api.adapter.discovering || !!api.owesDiscoveryStop;
        api.owesDiscoveryStop = false;
        if (!api.adapter.discovering)
          api.adapter.discovering = true;
        scan.start();
      }
    }
    Lever {
      enabled: !!api.adapter
      label: t("bluetooth")
      checked: radioPane.powered
      onToggled: api.toggleBluetooth()
    }
  }
  Column {
    width: parent.width
    spacing: s(6)
    visible: scan.running
    Section { title: t("nearby") }
    Detail {
      text: t("pairHint")
      wrapMode: Text.Wrap
    }
    Repeater {
      model: scan.running ? api.discoveredDevices : []
      Line {
        required property var modelData
        Column {
          Layout.fillWidth: true
          Ink { width: parent.width; text: api.deviceLabel(modelData) }
          Detail { text: modelData.address || "" }
        }
        Key {
          bordered: true
          text: enabled ? t("pair") : t("pairing")
          enabled: !api.pendingAction(modelData.address) && !modelData.pairing
          onClicked: api.connectDevice(modelData)
        }
      }
    }
  }
  Section {
    visible: radioPane.powered && api.connectedDevices.length > 0
    title: t("connectedDevices")
  }
  Repeater {
    model: radioPane.powered ? api.connectedDevices : []
    Column {
      width: parent.width
      spacing: s(6)
      required property var modelData
      readonly property var dev: modelData
      readonly property var sink: api.bluetoothAudioSink(dev)
      Line {
        Symbol {
          text: dev.icon?.includes("mouse") ? "󰍽" : dev.icon?.includes("keyboard") ? "󰌌" : sink ? "󰋋" : "󰂱"
        }
        Column {
          Layout.fillWidth: true
          Ink { width: parent.width; text: api.deviceLabel(dev) }
          Row {
            visible: !!battery.text
            spacing: s(8)
            Detail {
              id: battery
              width: implicitWidth
              text: page.details ? dev.address || "—" : dev.batteryAvailable ? t("battery").arg(pct(dev.battery)) : ""
              color: dev.batteryAvailable && dev.battery < .2 && !page.details ? page.warning : page.dim
            }
            Meter {
              visible: dev.batteryAvailable && !page.details
              anchors.verticalCenter: parent.verticalCenter
              width: s(44)
              fraction: dev.battery
              tone: dev.battery < .2 ? page.warning : page.accent
            }
          }
        }
        Key {
          visible: !!sink && !page.details
          text: t("output")
          onClicked: api.setDefaultAudioSink(sink)
        }
        Key {
          enabled: !api.pendingAction(dev.address)
          quiet: true
          text: enabled ? t("disconnect") : "…"
          onClicked: api.disconnectDevice(dev)
        }
        Forget { device: dev }
      }
    }
  }
  Section {
    visible: radioPane.powered
    title: t("saved")
    Key {
      text: radioPane.saved ? t("hide") : t("show")
      onClicked: radioPane.saved = !radioPane.saved
    }
  }
  Repeater {
    model: radioPane.powered && radioPane.saved ? api.knownDevices : []
    Line {
      required property var modelData
      Symbol { text: "󰂯"; color: page.dim }
      Column {
        Layout.fillWidth: true
        Ink { width: parent.width; text: api.deviceLabel(modelData) }
        Detail { visible: page.details; text: modelData.address || "—" }
      }
      Key {
        enabled: !api.pendingAction(modelData.address)
        text: enabled ? t("connect") : "…"
        onClicked: api.connectDevice(modelData)
      }
      Forget { device: modelData }
    }
  }
  Detail {
    visible: radioPane.powered && !api.connectedDevices.length && !api.knownDevices.length
    text: t("scanHint")
    wrapMode: Text.Wrap
  }
}
