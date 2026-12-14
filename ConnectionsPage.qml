import QtQuick
import QtQuick.Layouts
import Quickshell.Networking
import qs.Commons
import qs.Ui

Column {
  id: links
  required property var dashboard
  readonly property var api: dashboard.api
  readonly property bool privateNames: !!dashboard.relay.options.hideName
  readonly property bool editing: !!api.passwordSsid
  readonly property var target: api.wifiNetworks.find(row => row.ssid === api.passwordSsid)
  readonly property bool enterprise: target?.security === WifiSecurityType.Wpa2Eap || target?.security === WifiSecurityType.WpaEap
  property bool reveal: false
  property string forgetting: ""
  spacing: Style.space(9)
  function t(key) { return dashboard.t(key); }
  component RowBar: RowLayout {
    width: parent.width
    spacing: Style.space(6)
  }
  component Caption: Ink {
    font.bold: true
    color: dashboard.dim
    font.pixelSize: Style.font.bodySmall
    font.capitalization: Font.AllUppercase
    font.letterSpacing: Style.space(1)
  }
  // Scanning belongs to the visible page. Restore the device's previous state
  // on navigation, close or adapter replacement without opening the stock UI.
  Binding {
    target: links.dashboard.host.samples ? null : links.api.wifiDevice || null
    property: "scannerEnabled"
    when: !!links.api.wifiDevice && !links.dashboard.host.samples && Networking.wifiEnabled && !links.privateNames
    value: true
    restoreMode: Binding.RestoreBindingOrValue
  }
  Timer {
    interval: 3000
    running: !dashboard.host.samples
    triggeredOnStart: true
    repeat: true
    onTriggered: api.refresh(false)
  }
  Timer { id: reset; interval: 4000; onTriggered: links.forgetting = "" }
  Connections {
    target: api.actionKind === "connect" ? api.networkForSsid(api.actionSsid) : null
    function onConnectionFailed(reason) {
      const ssid = api.actionSsid;
      const network = api.networkForSsid(ssid);
      if (!network) return;
      const needsPassword = api.requiresCredentials(network.security);
      api.failNetworkAction(network, reason);
      if (api.shouldRepromptPassphrase(reason, needsPassword)) api.openPasswordPrompt(ssid);
    }
  }
  Component.onDestruction: if (api && api.passwordSsid) api.cancelPasswordPrompt()
  onEditingChanged: {
    password.clear();
    identity.clear();
    if (editing) {
      if (enterprise) identity.forceActiveFocus();
      else password.forceActiveFocus();
    }
  }
  RowBar {
    Ink {
      Layout.fillWidth: true
      text: [api.info.iface, api.headerDetail()].filter(Boolean).join("  ·  ") || t("offline")
      font.bold: true
      font.pixelSize: Style.font.subtitle
    }
    Key {
      visible: !!api.info.ip
      text: t(links.reveal ? "mask" : "reveal")
      selected: links.reveal
      onClicked: links.reveal = !links.reveal
    }
  }
  RowBar {
    Repeater {
      model: [t("ping"), t("loss")]
      Column {
        required property int index
        required property string modelData
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        Caption { text: modelData }
        Ink {
          text: index ? api.formatPacketLoss(api.internetPingPacketLoss) : api.formatPingLatency(api.internetPingLatency)
          color: index ? dashboard.upload : dashboard.download
          font.pixelSize: Style.font.title
          font.bold: true
        }
      }
    }
  }
  Repeater {
    model: links.reveal ? ["ip", "gateway"] : []
    RowBar {
      required property string modelData
      readonly property string address: api.info[modelData] || ""
      visible: !!address
      Caption { text: t(modelData) }
      Ink { Layout.fillWidth: true; text: parent.address; wrapMode: Text.WrapAnywhere }
      Key { text: t("copyOne"); onClicked: api.copyToClipboard(parent.address) }
    }
  }
  PanelSeparator {}
  Caption { text: "DNS" }
  Flow {
    width: parent.width
    spacing: Style.space(5)
    Repeater {
      model: api.dnsProviders
      Key {
        required property string modelData
        text: modelData + (modelData === "Custom" ? " ↗" : "")
        selected: modelData === api.dnsEffective
        bordered: true
        enabled: !api.pendingDnsProvider
        onClicked: api.setDns(modelData)
      }
    }
  }
  PanelSeparator {}
  RowBar {
    Caption { text: "Wi-Fi"; Layout.fillWidth: true }
    Key {
      visible: !!api.wifiDevice
      selected: Networking.wifiEnabled
      text: t(selected ? "turnOff" : "turnOn")
      onClicked: api.toggleNetwork()
    }
  }
  Flow {
    width: parent.width
    spacing: Style.space(5)
    visible: !!api.canSelectBand
    Repeater {
      model: api.canSelectBand ? ["auto", ...api.bandAvailable.filter(b => b !== "auto")] : []
      Key {
        required property string modelData
        text: api.bandLabel(modelData)
        selected: api.bandEffective === modelData
        enabled: !api.bandBusy
        onClicked: api.setBand(modelData)
      }
    }
  }
  Ink {
    visible: links.privateNames || !api.wifiNetworks.length
    width: parent.width
    wrapMode: Text.Wrap
    color: dashboard.dim
    text: t(links.privateNames ? "hiddenNetworks" : "noWifi")
  }
  Ink {
    visible: !!api.failureReason && !links.privateNames
    width: parent.width
    wrapMode: Text.Wrap
    text: api.failureReason || ""
    color: dashboard.warning
  }
  Column {
    visible: links.editing && !links.privateNames
    width: parent.width
    spacing: Style.space(6)
    Ink { width: parent.width; text: api.passwordSsid || ""; font.bold: true }
    Entry { id: identity; visible: links.enterprise; placeholderText: t("identity") }
    Entry {
      id: password
      placeholderText: t("passphrase")
      echoMode: TextInput.Password
      onAccepted: if (join.enabled) join.click()
    }
    RowBar {
      Key { text: t("cancel"); onClicked: api.cancelPasswordPrompt() }
      Key {
        id: join
        text: t("connect")
        bordered: true
        enabled: !!links.target && !!password.text && !api.actionKind && (!links.enterprise || !!identity.text)
        onClicked: {
          if (links.enterprise) api.connectEnterprise(api.passwordSsid, identity.text, password.text);
          else api.connectWithPassphrase(api.passwordSsid, password.text);
          password.clear();
        }
      }
    }
  }
  Repeater {
    model: links.privateNames || links.editing ? [] : api.wifiNetworks.filter(n => !!n.ssid)
    RowBar {
      id: wifi
      required property var modelData
      readonly property var row: modelData
      Ink {
        text: api.wifiIconFor(wifi.row.signal)
        color: wifi.row.connected ? dashboard.good : dashboard.dim
        font.pixelSize: Style.font.iconLarge
      }
      Column {
        Layout.fillWidth: true
        Ink { width: parent.width; text: wifi.row.ssid; font.bold: !!wifi.row.connected }
        Ink {
          width: parent.width
          font.pixelSize: Style.font.bodySmall
          color: dashboard.dim
          text: [dashboard.num(wifi.row.signal) + "%", wifi.row.known ? t("remembered") : "", api.requiresCredentials(wifi.row.security) ? "󰌾" : ""].filter(Boolean).join("  ·  ")
        }
      }
      Key {
        visible: !!api.canForgetNetwork(wifi.row)
        selected: links.forgetting === wifi.row.ssid
        text: t(selected ? "confirm" : "forget")
        enabled: !api.actionKind
        onClicked: {
          if (selected) {
            links.forgetting = "";
            api.forget(wifi.row);
          } else {
            links.forgetting = wifi.row.ssid;
            reset.restart();
          }
        }
      }
      Key {
        selected: !!wifi.row.connected
        enabled: !api.actionKind
        text: api.actionSsid === wifi.row.ssid ? "…" : t(selected ? "disconnect" : "connect")
        onClicked: {
          if (wifi.row.connected) api.disconnectRow(wifi.row.ssid);
          else if (!wifi.row.known && api.requiresCredentials(wifi.row.security)) api.openPasswordPrompt(wifi.row.ssid);
          else api.connectDirectly(wifi.row.ssid);
        }
      }
    }
  }
}
