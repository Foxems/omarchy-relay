import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import Quickshell.Networking
import qs.Commons
import qs.Ui
import "Traffic.js" as Counters

// Networks first. The numbers behind the connection wait on the second page.
Column {
  id: net
  required property var page
  readonly property var api: page.api
  readonly property var relay: page.relay
  readonly property bool privateNames: !!relay.options.hideName
  spacing: Style.space(10)
  function t(key) { return page.t(key); }

  property bool alternate: false
  readonly property bool both: !!api.wifiDevice?.connected && !!api.wiredDevice?.connected
  readonly property bool wifi: both ? alternate : api.kind === "wifi"
  readonly property string iface: api.kind === "disconnected" ? "" : (wifi ? api.wifiDevice?.name : api.wiredDevice?.name) || ""
  // The native panel reports -1 for Wi-Fi when Ethernet is primary.
  readonly property int signalPercent: api.signalStrength > 0 ? api.signalStrength : Math.round((api.connectedWifiNetwork?.signalStrength || 0) * 100)

  readonly property var record: relay.traffic.history[iface] || null
  readonly property var points: record?.points || []
  readonly property var last: points[points.length - 1] || null
  readonly property bool bits: !!relay.options.bits
  property var start: null
  onRecordChanged: if (record && (!start || start.iface !== iface || record.rx < start.rx || record.tx < start.tx))
    start = {iface, rx: record.rx, tx: record.tx}
  function rate(n) {
    return bits ? page.num(n * 8 / 1e6, 2) + " Mbps" : page.bytes(n) + "/s";
  }
  function metric(name, up) {
    const key = up ? "up" : "down", total = record ? record[up ? "tx" : "rx"] : 0;
    if (!record) return "—";
    if (name === "totals") return page.bytes(total);
    if (name === "session") return page.bytes(total - (start ? start[up ? "tx" : "rx"] : total));
    if (!last) return "—";
    return rate(name === "current" ? last[key] : name === "peak" ? Counters.peak(points, key) : Counters.mean(points, key));
  }

  property bool reveal: false
  property bool sharing: false
  property bool testing: false
  property string address: ""
  property string forgetting: ""
  property bool everything: false
  function putAway() {
    testing = sharing = reveal = false;
    address = forgetting = "";
  }
  onIfaceChanged: putAway()
  Connections {
    target: page
    function onDetailsChanged() { net.putAway(); }
  }
  Component.onCompleted: relay.traffic.watchers++
  Component.onDestruction: {
    relay.traffic.watchers--;
    if (api && api.passwordSsid) api.cancelPasswordPrompt();
  }

  // Scanning belongs to the visible page. Restore the device's previous state
  // on navigation, close or adapter replacement without opening the stock UI.
  Binding {
    target: page.host.samples ? null : net.api.wifiDevice || null
    property: "scannerEnabled"
    when: !!net.api.wifiDevice && !page.host.samples && Networking.wifiEnabled && !net.privateNames && !page.details
    value: true
    restoreMode: Binding.RestoreBindingOrValue
  }
  Timer {
    interval: 3000
    running: !page.host.samples
    triggeredOnStart: true
    repeat: true
    onTriggered: api.refresh(false)
  }
  Timer { id: reset; interval: 4000; onTriggered: net.forgetting = "" }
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
  Process {
    id: lookup
    stdout: StdioCollector {
      onStreamFinished: {
        if (!net.reveal || lookup.command[5] !== net.iface) return;
        try {
          net.address = JSON.parse(text)[0].addr_info.filter(a => a.scope === "global").map(a => a.local + "/" + a.prefixlen).slice(0, 4).join("\n") || "—";
        } catch (e) {
          net.address = "—";
        }
      }
    }
  }

  // Overview
  Line {
    visible: !page.details
    spacing: Style.space(12)
    Symbol {
      text: api.kind === "wifi" ? "󰖩" : api.kind === "disconnected" ? "󰖪" : "󰈀"
      font.pixelSize: Style.space(26)
      color: api.kind === "disconnected" ? page.dim : page.accent
      Layout.preferredWidth: Style.space(32)
    }
    Column {
      Layout.fillWidth: true
      Ink {
        width: parent.width
        font.pixelSize: Style.font.heading
        font.bold: true
        text: api.kind === "disconnected" ? net.t("offline") : api.kind === "wifi" ? net.privateNames ? "Wi-Fi" : api.connectedWifiNetwork?.name || "Wi-Fi" : "Ethernet"
      }
      Detail {
        text: api.restricted ? net.t("limited") : api.kind === "disconnected" ? "" : [api.headerDetail(), api.formatPingLatency(api.internetPingLatency)].filter(v => v && v !== "—").join("  ·  ")
        color: api.restricted ? page.warning : page.dim
      }
    }
    Key {
      visible: !!api.hasCaptivePortal
      primary: true
      text: net.t("signIn")
      onClicked: {
        page.host.close();
        api.openCaptivePortal();
      }
    }
  }
  Section {
    visible: !page.details && !!api.wifiDevice
    title: "Wi-Fi"
    Lever {
      label: "Wi-Fi"
      checked: Networking.wifiEnabled
      onToggled: api.toggleNetwork()
    }
  }
  Detail {
    visible: !page.details && !!api.wifiDevice && (net.privateNames || !api.wifiNetworks.length)
    wrapMode: Text.Wrap
    text: net.t(net.privateNames ? "hiddenNetworks" : Networking.wifiEnabled || page.host.samples ? "noWifi" : "off")
  }
  Detail {
    visible: !page.details && !!api.failureReason && !net.privateNames
    wrapMode: Text.Wrap
    text: api.failureReason || ""
    color: page.warning
  }
  readonly property bool editing: !!api.passwordSsid
  readonly property var target: api.wifiNetworks.find(row => row.ssid === api.passwordSsid)
  readonly property bool enterprise: target?.security === WifiSecurityType.Wpa2Eap || target?.security === WifiSecurityType.WpaEap
  onEditingChanged: {
    password.clear();
    identity.clear();
    if (editing) (enterprise ? identity : password).forceActiveFocus();
  }
  Column {
    visible: net.editing && !net.privateNames && !page.details
    width: parent.width
    spacing: Style.space(8)
    Ink { width: parent.width; text: api.passwordSsid || ""; font.bold: true }
    Entry { id: identity; visible: net.enterprise; placeholderText: net.t("identity") }
    Entry {
      id: password
      placeholderText: net.t("passphrase")
      echoMode: TextInput.Password
      onAccepted: if (join.enabled) join.click()
    }
    Line {
      Item { Layout.fillWidth: true }
      Key { text: net.t("cancel"); onClicked: api.cancelPasswordPrompt() }
      Key {
        id: join
        text: net.t("connect")
        primary: true
        enabled: !!net.target && !!password.text && !api.actionKind && (!net.enterprise || !!identity.text)
        onClicked: {
          if (net.enterprise) api.connectEnterprise(api.passwordSsid, identity.text, password.text);
          else api.connectWithPassphrase(api.passwordSsid, password.text);
          password.clear();
        }
      }
    }
  }
  readonly property var networks: privateNames || editing ? [] : api.wifiNetworks.filter(n => !!n.ssid)
  Column {
    visible: !page.details && net.networks.length > 0
    width: parent.width
    spacing: Style.space(2)
    Repeater {
      model: net.everything ? net.networks : net.networks.slice(0, 5)
      Plate {
        id: wifi
        required property var modelData
        readonly property var row: modelData
        readonly property bool busy: api.actionSsid === row.ssid && !!api.actionKind
        readonly property bool near: hot || drop.hot || forget.hot
        width: parent.width
        height: Style.space(38)
        padding: Style.space(6)
        rightPadding: Style.space(2)
        selected: !!row.connected
        text: row.ssid
        tip: net.t(row.connected ? "connectedTo" : "connectTo").arg(row.ssid)
        onClicked: {
          if (row.connected || api.actionKind) return;
          if (!row.known && api.requiresCredentials(row.security)) api.openPasswordPrompt(row.ssid);
          else api.connectDirectly(row.ssid);
        }
        contentItem: RowLayout {
          spacing: Style.space(8)
          Symbol { text: api.wifiIconFor(wifi.row.signal); color: wifi.row.connected ? page.accent : page.dim }
          Ink { Layout.fillWidth: true; text: wifi.row.ssid; color: wifi.row.connected ? page.accent : page.ink }
          Ink {
            visible: wifi.busy || !wifi.near && (!!wifi.row.known || !!wifi.row.connected)
            text: wifi.busy ? "…" : net.t(wifi.row.connected ? "online" : "remembered")
            color: page.dim
            font.pixelSize: Style.font.bodySmall
          }
          Key {
            id: forget
            visible: !!api.canForgetNetwork(wifi.row) && !wifi.busy && (wifi.near || selected || activeFocus)
            Layout.preferredHeight: Style.space(26)
            quiet: true
            selected: net.forgetting === wifi.row.ssid
            text: net.t(selected ? "confirm" : "forget")
            enabled: !api.actionKind
            onClicked: {
              if (selected) {
                net.forgetting = "";
                api.forget(wifi.row);
              } else {
                net.forgetting = wifi.row.ssid;
                reset.restart();
              }
            }
          }
          Key {
            id: drop
            visible: !!wifi.row.connected && !wifi.busy && (wifi.near || activeFocus)
            Layout.preferredHeight: Style.space(26)
            text: net.t("disconnect")
            enabled: !api.actionKind
            onClicked: api.disconnectRow(wifi.row.ssid)
          }
          Ink {
            visible: api.requiresCredentials(wifi.row.security) && !wifi.near
            text: "󰌾"
            color: page.dim
          }
          Item { Layout.preferredWidth: Style.space(2) }
        }
      }
    }
    Key {
      visible: net.networks.length > 5
      width: parent.width
      quiet: true
      iconText: net.everything ? "󰅃" : "󰅀"
      text: net.everything ? net.t("less") : net.t("allNetworks").arg(page.num(net.networks.length))
      onClicked: net.everything = !net.everything
    }
  }
  Section {
    visible: !page.details && !!net.iface
    title: net.t("traffic")
    Ink { text: "↓ " + net.metric("current", false) }
    Ink { text: "↑ " + net.metric("current", true); color: page.dim }
  }
  Trace {
    visible: !page.details && !!net.iface
    width: parent.width
    height: Style.space(52)
    points: net.points
    span: relay.traffic.span
  }

  // Details
  Segments {
    visible: page.details && net.both
    width: parent.width
    labels: ["Ethernet", "Wi-Fi"]
    current: net.wifi ? 1 : 0
    onPicked: i => net.alternate = i === 1
  }
  Stats {
    visible: page.details && !!net.iface
    labels: [net.t("ping"), net.t("loss"), net.wifi ? net.t("signal") : net.t("interface")]
    values: [api.formatPingLatency(api.internetPingLatency), api.formatPacketLoss(api.internetPingPacketLoss),
      net.wifi ? net.signalPercent > 0 ? page.num(net.signalPercent) + "%" : "—" : net.iface]
    // Nothing lost is good news, so only a loss gets a color.
    tones: [null, Number(api.internetPingPacketLoss) > 0 ? page.warning : null, null]
  }
  Section {
    visible: page.details && !!net.iface
    title: net.t("traffic")
    Segments {
      labels: ["B/s", "Mbps"]
      current: net.bits ? 1 : 0
      onPicked: i => relay.save("bits", i === 1)
    }
  }
  Column {
    visible: page.details && !!net.iface
    width: parent.width
    spacing: Style.space(4)
    Repeater {
      model: ["head", "current", "peak", "average", "session", "totals"]
      Line {
        id: figure
        required property string modelData
        Detail { Layout.fillWidth: true; text: figure.modelData === "head" ? "" : net.t(figure.modelData) }
        Repeater {
          model: 2
          Ink {
            required property int index
            Layout.preferredWidth: figure.width * .3
            horizontalAlignment: Text.AlignRight
            text: figure.modelData === "head" ? (index ? "↑ " + net.t("upload") : "↓ " + net.t("download")) : net.metric(figure.modelData, index === 1)
            color: figure.modelData !== "head" ? page.ink : index ? page.dim : page.accent
          }
        }
      }
    }
  }
  Section { visible: page.details; title: "DNS" }
  Segments {
    readonly property var providers: Array.from(api.dnsProviders || [])
    visible: page.details
    width: parent.width
    labels: providers.map(p => p + (p === "Custom" ? " ↗" : ""))
    current: providers.indexOf(api.dnsEffective)
    enabled: !api.pendingDnsProvider
    onPicked: i => api.setDns(providers[i])
  }
  Section { visible: bands.visible; title: net.t("band") }
  Segments {
    id: bands
    readonly property var list: api.canSelectBand ? ["auto", ...api.bandAvailable.filter(b => b !== "auto")] : []
    visible: page.details && list.length > 0
    width: parent.width
    labels: list.map(b => api.bandLabel(b))
    current: list.indexOf(api.bandEffective)
    enabled: !api.bandBusy
    onPicked: i => api.setBand(list[i])
  }
  Line {
    visible: page.details && !!net.iface
    Key {
      Layout.fillWidth: true
      Layout.preferredWidth: 1
      bordered: true
      iconText: net.reveal ? "󰛑" : "󰛐"
      text: net.t(net.reveal ? "mask" : "reveal")
      selected: net.reveal
      onClicked: {
        net.reveal = !net.reveal;
        net.address = "";
        if (net.reveal) {
          lookup.command = ["ip", "-j", "address", "show", "dev", net.iface];
          lookup.running = true;
        }
      }
    }
    Key {
      Layout.fillWidth: true
      Layout.preferredWidth: 1
      bordered: true
      iconText: "󰓅"
      text: net.t(net.testing ? "cancel" : "speed")
      selected: net.testing
      onClicked: net.testing = !net.testing
    }
    Key {
      visible: net.wifi && !net.privateNames && !!api.canShareNetwork(api.connectedWifiNetwork)
      Layout.fillWidth: true
      Layout.preferredWidth: 1
      bordered: true
      iconText: "󰐲"
      text: "Wi-Fi QR"
      selected: net.sharing
      onClicked: net.sharing = !net.sharing
    }
  }
  Column {
    visible: net.reveal
    width: parent.width
    Repeater {
      model: ["ip", "gateway"]
      Line {
        id: place
        required property string modelData
        readonly property string value: modelData === "ip" ? net.address : net.wifi && net.both ? "" : api.info?.gateway || ""
        visible: modelData === "ip" || !!value
        Detail { Layout.preferredWidth: Style.space(96); text: net.t(place.modelData) }
        Ink { Layout.fillWidth: true; text: place.value || "…"; wrapMode: Text.WrapAnywhere }
        Key {
          glyph: true
          text: "󰆏"
          tip: net.t("copyOne")
          enabled: !!place.value && place.value !== "—"
          onClicked: api.copyToClipboard(place.value)
        }
      }
    }
  }
  Loader {
    width: parent.width
    active: net.testing
    visible: active
    sourceComponent: Column {
      // Use the helper's lifecycle and watchdog without opening its overlay.
      readonly property var speed: speedLoader.item
      spacing: Style.space(6)
      Loader { id: speedLoader; visible: false; sourceComponent: page.host.speedBackend }
      Stats {
        labels: [net.t("download"), net.t("upload")]
        values: [speed?.downloadMbps, speed?.uploadMbps].map(v => v ? page.num(Number(v), 1) + " Mbps" : "—")
      }
      Detail {
        text: speed?.error || "speed.omarchy.org" + (speed?.running ? "  ·  " + net.t(speed.phase === "up" ? "upload" : "download") + "…" : "")
        wrapMode: Text.Wrap
      }
    }
  }
  Loader {
    width: parent.width
    active: net.sharing && net.wifi && !net.privateNames
    visible: active
    sourceComponent: Column {
      readonly property var qr: qrLoader.item
      spacing: Style.space(6)
      Loader {
        id: qrLoader
        visible: false
        sourceComponent: page.host.shareBackend
        onLoaded: item.generate(net.iface)
      }
      Detail { text: qr?.error || (qr?.loading ? "…" : qr?.ssid || "") }
      Canvas {
        visible: !!qr?.showingQr
        anchors.horizontalCenter: parent.horizontalCenter
        width: qr?.qrSize ? qr.qrSize * Math.max(1, Math.floor(Style.space(210) / qr.qrSize)) : 0
        height: width
        onVisibleChanged: if (visible) requestPaint()
        onPaint: {
          if (!qr?.qrSize) return;
          const ctx = getContext("2d"), unit = width / qr.qrSize;
          ctx.fillStyle = "white";
          ctx.fillRect(0, 0, width, height);
          ctx.fillStyle = "black";
          for (let y = 0; y < qr.qrSize; y++)
            for (let x = 0; x < qr.qrSize; x++)
              if (qr.qrRows[y].charAt(x) === "1") ctx.fillRect(x * unit, y * unit, unit, unit);
        }
      }
    }
  }
}
