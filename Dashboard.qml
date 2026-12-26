import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import qs.Commons
import qs.Commons as C
import qs.Ui

FocusScope {
  id: page
  required property var host
  readonly property var api: host.backend
  readonly property var relay: host.relay
  readonly property string kind: host.kind
  readonly property bool live: host.quick
  readonly property color ink: C.Color.popups.text
  readonly property color dim: Qt.alpha(ink, .71)
  readonly property color accent: C.Color.accent
  readonly property color line: Qt.alpha(ink, .105)
  readonly property bool light: C.Color.popups.background.hslLightness > .55
  readonly property color download: light ? "#00717a" : "#60c5d2"
  readonly property color upload: light ? "#a34512" : "#f2995b"
  readonly property color good: light ? "#24704d" : "#69c893"
  readonly property color warning: light ? "#79600f" : "#e5bc5e"
  readonly property color blue: light ? "#255dac" : "#75aaff"
  readonly property color purple: light ? "#7644ad" : "#bd9bf3"
  property bool details: false
  readonly property bool separate: details && (kind === "network" || kind === "agents")
  readonly property int preferredWidth: s(kind === "monitor" && details ? 600 : 440)
  implicitHeight: header.implicitHeight + 2 * s(10) + 1 + scroll.contentHeight
  onDetailsChanged: {
    scroll.contentY = 0;
    page.forceActiveFocus();
  }
  onLiveChanged: if (!live) details = false
  C.Translations {
    id: strings
    directory: Qt.resolvedUrl("i18n")
  }
  function t(key) {
    return strings.t(key);
  }
  function s(n) {
    return Style.space(n);
  }
  function num(v, d = 0) {
    return C.I18n.formatNumber(v, d);
  }
  function pct(v) {
    return num(Math.round(v * 100)) + "%";
  }
  function bytes(v) {
    let n = Number(v), i = 0;
    if (!isFinite(n) || n < 0)
      return "—";
    while (n >= 1024 && i < 4) {
      n /= 1024;
      i++;
    }
    return num(n, n < 10 && i ? 1 : 0) + " " + ["B", "KiB", "MiB", "GiB", "TiB"][i];
  }
  Keys.onEscapePressed: {
    if (details) details = false;
    else if (!view.item?.back?.()) host.close();
  }
  Connections {
    target: page.Window.window
    function onActiveFocusItemChanged() {
      const item = page.Window.window?.activeFocusItem;
      let ancestor = item;
      while (ancestor && ancestor !== scroll.contentItem)
        ancestor = ancestor.parent;
      if (!ancestor)
        return;
      const y = item.mapToItem(scroll.contentItem, 0, 0).y;
      if (y < scroll.contentY)
        scroll.contentY = y;
      else if (y + item.height > scroll.contentY + scroll.height)
        scroll.contentY = y + item.height - scroll.height;
    }
  }
  Keys.onPressed: event => {
    const key = Util.readingKey(event);
    if (key === Qt.Key_Left || key === Qt.Key_Right) {
      event.accepted = relay.surface.switchPanelFrom(host, key === Qt.Key_Left ? -1 : 1);
      return;
    }
    if (event.key === Qt.Key_PageDown || event.key === Qt.Key_PageUp) {
      scroll.contentY = Math.max(0, Math.min(scroll.contentHeight - scroll.height, scroll.contentY + (event.key === Qt.Key_PageDown ? 1 : -1) * scroll.height * .8));
      event.accepted = true;
    }
  }
  component Heading: Ink {
    color: page.dim
    font.pixelSize: Style.font.bodySmall
    font.capitalization: Font.AllUppercase
    font.letterSpacing: s(1)
    height: page.s(20)
  }
  component Group: Column {
    width: parent.width
    spacing: page.s(6)
  }
  component Line: RowLayout {
    width: parent.width
    spacing: page.s(8)
  }
  component Title: Ink {
    Layout.fillWidth: true
  }
  component Detail: Ink {
    color: page.dim
    font.pixelSize: Style.font.bodySmall
    width: parent.width
  }
  component Symbol: Ink {
    property string symbol
    property color tone: page.accent
    text: symbol
    color: tone
    horizontalAlignment: Text.AlignHCenter
    font.pixelSize: Style.font.iconLarge
    Layout.preferredWidth: page.s(22)
  }
  component Meter: Rectangle {
    property real fraction
    property color tone: page.accent
    width: parent.width
    height: page.s(4)
    color: page.line
    radius: Style.cornerRadius
    Rectangle {
      width: parent.width * Math.max(0, Math.min(1, parent.fraction))
      height: parent.height
      radius: Style.cornerRadius
      color: parent.tone
    }
  }
  component Pair: Line {
    property string label
    property string value
    Ink {
      text: parent.label
      color: page.dim
      font.pixelSize: Style.font.body
    }
    Ink {
      text: parent.value
      font.pixelSize: Style.font.body
      Layout.fillWidth: true
      horizontalAlignment: Text.AlignRight
    }
  }
  component Stats: Line {
    property var labels
    property var values
    Repeater {
      model: parent.labels
      Column {
        required property int index
        required property string modelData
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        Heading { text: modelData; width: parent.width }
        Ink {
          text: parent.parent.values[index]
          width: parent.width
          font.pixelSize: Style.font.title
          font.bold: true
        }
      }
    }
  }
  Column {
    id: body
    width: parent.width
    spacing: s(10)
    Line {
      id: header
      Mark {
        visible: kind === "relay"
        Layout.preferredHeight: s(18)
        Layout.preferredWidth: s(18)
      }
      Symbol {
        visible: kind !== "relay"
        symbol: kind === "network" && api?.kind === "ethernet" ? "󰈀" : relay.icons[relay.keys.indexOf(kind)] || ""
      }
      Title {
        text: t(kind)
        font.pixelSize: Style.font.heading
        font.bold: true
      }
      Segments {
        visible: !!api
        labels: [t(kind === "audio" ? "mixer" : "overview"), t(kind + "More")]
        current: page.details ? 1 : 0
        onPicked: i => page.details = i === 1
      }
      Key {
        text: "󰅖"
        glyph: true
        tip: t("close")
        onClicked: host.close()
      }
    }
    PanelSeparator {}
    Flickable {
      id: scroll
      width: parent.width
      height: Math.max(0, page.height - y)
      contentHeight: page.separate ? manager.implicitHeight : view.implicitHeight
      clip: true
      boundsBehavior: Flickable.StopAtBounds
      ScrollBar.vertical: ScrollBar {
        width: s(4)
      }
      Loader {
        id: view
        visible: !page.separate
        width: parent.width
        active: page.live
        sourceComponent: ({
            relay: options,
            audio: mixer,
            media: music,
            agents: agents,
            bluetooth: radio,
            network: network,
            monitor: monitor,
            weather: sky,
            elsewhen: clocks
          })[kind] || null
        onLoaded: scroll.contentY = 0
      }
      Loader {
        id: manager
        width: parent.width
        active: page.live && page.separate
        sourceComponent: kind === "network" ? connectionsPage : accountsPage
      }
    }
  }
  Component {
    id: accountsPage
    Accounts { dashboard: page }
  }
  Component {
    id: connectionsPage
    ConnectionsPage { dashboard: page }
  }
  Component {
    id: mixer
    Mixer { page: pageRoot }
  }
  Component {
    id: sky
    WeatherPage { page: pageRoot }
  }
  Component {
    id: clocks
    ClockPage { page: pageRoot }
  }
  readonly property var pageRoot: page
  Component {
    id: options
    Column {
      spacing: s(9)
      Section {
        title: t("panels")
        note: num(relay.keys.filter(k => relay.uses(k)).length) + " / " + num(relay.keys.length)
        Key { text: t("allStock"); onClicked: relay.save("all", false) }
        Key { text: t("all"); onClicked: relay.save("all", true) }
      }
      Repeater {
        model: relay.keys
        Line {
          required property string modelData
          required property int index
          readonly property bool useRelay: relay.uses(modelData)
          spacing: s(12)
          Symbol {
            symbol: relay.icons[index]
            tone: useRelay ? page.accent : page.dim
          }
          Column {
            Layout.fillWidth: true
            Ink { width: parent.width; text: t(modelData) }
            Detail {
              text: modelData !== "media" && !relay.present(modelData) ? t("missing") : t(modelData + "Hint")
            }
          }
          Lever {
            label: t(modelData)
            checked: useRelay
            onToggled: relay.save(modelData, !useRelay)
          }
        }
      }
      Detail { text: t("panelsHint"); wrapMode: Text.Wrap }
      Section { title: t("preferences") }
      Repeater {
        model: ["weatherTemp", "clockTime", "appIcons", "bits", "hideName", "exact", "autoQuota"]
        Line {
          required property string modelData
          readonly property bool activeOption: relay.options[modelData] ?? ["appIcons", "weatherTemp", "clockTime"].includes(modelData)
          // Without a chosen city there is no time to switch off.
          visible: modelData !== "clockTime" || !!relay.options.clockPin
          Ink {
            Layout.fillWidth: true
            text: t(modelData)
            wrapMode: Text.Wrap
          }
          Lever {
            label: t(modelData)
            checked: activeOption
            onToggled: relay.save(modelData, !activeOption)
          }
        }
      }
      Detail {
        text: t("quotaHint")
        wrapMode: Text.Wrap
      }
    }
  }
  Component {
    id: radio
    Column {
      id: radioPane
      spacing: s(9)
      readonly property bool powered: !!api.adapter?.enabled
      property bool saved: true
      property string removing: ""
      component Forget: Key {
        required property var device
        visible: page.details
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
        Symbol { symbol: "󰂱"; tone: radioPane.powered ? page.good : page.dim }
        Title {
          text: !api.adapter ? t("noAdapter") : radioPane.powered ? t("connected").arg(num(api.connectedDevices.length)) : t("off")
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
      Group {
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
        Group {
          required property var modelData
          readonly property var dev: modelData
          readonly property var sink: api.bluetoothAudioSink(dev)
          Line {
            Symbol {
              symbol: dev.icon?.includes("mouse") ? "󰍽" : dev.icon?.includes("keyboard") ? "󰌌" : sink ? "󰋋" : "󰂱"
            }
            Column {
              Layout.fillWidth: true
              Ink { width: parent.width; text: api.deviceLabel(dev) }
              Detail {
                text: [page.details ? dev.address || "—" : t(dev.trusted ? "trusted" : "paired"), dev.batteryAvailable ? "󰁹 " + pct(dev.battery) : ""].filter(Boolean).join("  ·  ")
              }
            }
            Key {
              visible: !!sink && !page.details
              text: t("output")
              onClicked: api.setDefaultAudioSink(sink)
            }
            Key {
              enabled: !api.pendingAction(dev.address)
              text: enabled ? t("disconnect") : "…"
              onClicked: api.disconnectDevice(dev)
            }
            Forget { device: dev }
          }
          Meter {
            visible: dev.batteryAvailable
            fraction: dev.battery
            tone: dev.battery < .2 ? page.warning : page.good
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
          Symbol { symbol: "󰂯"; tone: page.dim }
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
  }
  Component {
    id: music
    Column {
      id: player
      spacing: s(9)
      readonly property var service: host.media
      readonly property var p: service?.activePlayer || null
      function time(sec) {
        const n = Math.max(Math.floor(sec || 0), 0);
        return Math.floor(n / 60) + ":" + String(n % 60).padStart(2, "0");
      }
      Timer {
        interval: 500
        repeat: true
        running: !!player.p?.isPlaying && !!player.p?.positionSupported
        onTriggered: player.p?.positionChanged()
      }
      Group {
        Line {
          Rectangle {
            Layout.preferredWidth: s(76)
            Layout.preferredHeight: s(76)
            color: Qt.alpha(page.accent, .1)
            radius: Style.cornerRadius
            Repeater {
              model: 4
              Rectangle {
                required property int index
                anchors.centerIn: parent
                width: s(66 - index * 8)
                height: width
                radius: width / 2
                color: index === 3 ? page.accent : C.Color.popups.background
                border.color: Qt.alpha(page.ink, .22)
              }
            }
            Rectangle {
              anchors.centerIn: parent
              width: s(8)
              height: width
              radius: width / 2
              color: C.Color.popups.background
            }
            AppIcon {
              anchors.centerIn: parent
              visible: !!player.p
              candidates: [player.p?.desktopEntry, player.p?.identity]
              fallback: ""
            }
            Ink {
              anchors.centerIn: parent
              visible: !player.p
              text: "󰎆"
              color: C.Color.popups.background
            }
            SizedImage {
              anchors.fill: parent
              url: /^(file|https?|data):/.test(player.p?.trackArtUrl || "") ? player.p.trackArtUrl : ""
              visible: status === Image.Ready
              crop: true
              cache: false
            }
          }
          Column {
            Layout.fillWidth: true
            spacing: s(3)
            Heading {
              text: player.p ? player.p.identity + "  ·  " + t(player.p.isPlaying ? "playing" : "paused") : "MPRIS"
              color: player.p?.isPlaying ? page.good : page.dim
              width: parent.width
            }
            Ink {
              text: player.p?.trackTitle || t("nothing")
              width: parent.width
              font.bold: true
              font.pixelSize: Style.font.heading
            }
            Detail {
              text: player.p ? [player.p.trackArtist, player.p.trackAlbum === player.p.trackTitle ? "" : player.p.trackAlbum].filter(Boolean).join("  ·  ") : t("startPlayer")
            }
          }
          Key {
            visible: !!player.p?.canRaise
            Layout.alignment: Qt.AlignTop
            glyph: true
            text: "󰏌"
            tip: t("openApp")
            onClicked: {
              player.p.raise();
              host.close();
            }
          }
        }
        Rail {
          id: seek
          visible: !!player.p?.lengthSupported && !!player.p?.positionSupported && to > 0
          width: parent.width
          to: player.p?.length || 0
          enabled: !!player.p?.canSeek
          tone: page.accent
          value: player.p?.position || 0
          onPressedChanged: if (!pressed && player.p?.canSeek)
            player.p.position = value
          onMoved: if (!pressed && player.p?.canSeek)
            player.p.position = value
        }
        Line {
          visible: seek.visible
          Ink {
            text: player.time(seek.value)
            font.pixelSize: Style.font.bodySmall
            Layout.fillWidth: true
          }
          Ink {
            text: "−" + player.time(seek.to - seek.value) + "  /  " + player.time(seek.to)
            font.pixelSize: Style.font.bodySmall
            color: page.dim
          }
        }
      }
      Line {
        Key {
          visible: !!player.p?.shuffleSupported
          glyph: true
          text: "󰒝"
          tip: t("shuffle")
          selected: !!player.p?.shuffle
          onClicked: player.p.shuffle = !selected
        }
        Item { Layout.fillWidth: true }
        Key {
          glyph: true
          text: "󰒮"
          tip: t("previous")
          enabled: !!player.p?.canGoPrevious
          onClicked: player.p.previous()
        }
        Key {
          glyph: true
          text: "󰴪"
          tip: "−10 s"
          enabled: !!player.p?.canSeek
          onClicked: player.p.seek(-10)
        }
        Key {
          Layout.preferredWidth: s(58)
          Layout.preferredHeight: s(38)
          glyph: true
          text: player.p?.isPlaying ? "󰏤" : "󰐊"
          Accessible.name: t("play")
          selected: true
          enabled: !!player.p?.canTogglePlaying
          onClicked: player.p.togglePlaying()
        }
        Key {
          glyph: true
          text: "󰵱"
          tip: "+10 s"
          enabled: !!player.p?.canSeek
          onClicked: player.p.seek(10)
        }
        Key {
          glyph: true
          text: "󰒭"
          tip: t("next")
          enabled: !!player.p?.canGoNext
          onClicked: player.p.next()
        }
        Item { Layout.fillWidth: true }
        Key {
          visible: !!player.p?.loopSupported
          glyph: true
          selected: !!player.p?.loopState
          text: ["󰑗", "󰑘", "󰑖"][player.p?.loopState || 0]
          tip: t(["repeat", "track", "playlist"][player.p?.loopState || 0])
          onClicked: player.p.loopState = (player.p.loopState + 1) % 3
        }
      }
      Line {
        visible: !!player.p?.volumeSupported
        Key {
          property real previous: .5
          glyph: true
          text: player.p?.volume ? "󰕾" : "󰖁"
          Accessible.name: t(player.p?.volume ? "mute" : "unmute")
          onClicked: {
            if (player.p.volume) {
              previous = player.p.volume;
              player.p.volume = 0;
            } else {
              player.p.volume = previous;
            }
          }
        }
        Rail {
          Layout.fillWidth: true
          tone: page.blue
          value: (player.p?.volume || 0) * 100
          onMoved: player.p.volume = value / 100
        }
        Ink {
          text: pct(player.p?.volume || 0)
        }
      }
      Line {
        id: nap
        visible: !!player.p?.canPause || !!relay.pauseAt
        property double now: Date.now()
        Timer {
          interval: 10000
          repeat: true
          running: !!relay.pauseAt
          onTriggered: nap.now = Date.now()
        }
        Ink {
          text: (relay.pauseAt ? relay.sleepyPlayer?.identity || t("sleep") : t("sleep"))
          Layout.fillWidth: true
          font.pixelSize: Style.font.body
          color: page.dim
        }
        Repeater {
          model: relay.pauseAt ? [] : [15, 30, 60]
          Key {
            required property int modelData
            text: num(modelData) + " min"
            onClicked: {
              nap.now = Date.now();
              relay.sleepAfter(player.p, modelData);
            }
          }
        }
        Key {
          visible: !!relay.pauseAt
          selected: true
          text: t("cancel") + " · " + num(Math.max(1, Math.ceil(((relay.pauseAt || 0) - nap.now) / 60000))) + " min"
          onClicked: relay.sleepAfter(null, 0)
        }
      }
      Section {
        visible: sources.count > 1
        title: t("sources")
      }
      Repeater {
        id: sources
        model: player.service?.sourcePlayers || []
        Key {
          required property var modelData
          visible: sources.count > 1
          leftAlign: true
          selected: !!player.p && player.service.playerKey(player.p) === player.service.playerKey(modelData)
          width: parent.width
          iconText: selected ? "󰄬" : "󰎆"
          text: modelData.identity + "  ·  " + modelData.trackTitle
          onClicked: player.service.selectPlayer(player.service.playerKey(modelData))
        }
      }
    }
  }
  Component {
    id: monitor
    Screens { page: pageRoot }
  }
  Component {
    id: network
    Column {
      id: net
      spacing: s(9)
      property bool alternate: false
      readonly property bool both: !!api.wifiDevice?.connected && !!api.wiredDevice?.connected
      readonly property bool wifi: both ? alternate : api.kind === "wifi"
      readonly property string iface: api.kind === "disconnected" ? "" : (wifi ? api.wifiDevice?.name : api.wiredDevice?.name) || ""
      // The native panel reports -1 for Wi-Fi when Ethernet is primary.
      readonly property int signalPercent: api.signalStrength > 0 ? api.signalStrength : Math.round((api.connectedWifiNetwork?.signalStrength || 0) * 100)
      readonly property string wifiName: wifi ? api.connectedWifiNetwork?.name || "" : ""
      onWifiNameChanged: {
        sharing = false;
        reveal = false;
        address = "";
      }
      property bool reveal: false
      property bool sharing: false
      property bool testing: false
      Connections {
        target: page
        function onDetailsChanged() {
          net.testing = false;
          net.sharing = false;
          net.reveal = false;
          net.address = "";
        }
      }
      property string address: ""
      property var series: host.samples || []
      property var previous: null
      property real rx: host.rx || 0
      property real tx: host.tx || 0
      readonly property var last: series[series.length - 1] || [0, 0]
      property bool bits: !!relay.options.bits
      property real startRx: host.samples ? rx - 124000000 : 0
      property real startTx: host.samples ? tx - 18500000 : 0
      function peak(channel) {
        return series.reduce((m, p) => Math.max(m, p[channel]), 0);
      }
      function rate(n) {
        return !series.length ? "—" : bits ? num(n * 8 / 1e6, 2) + " Mbps" : bytes(n) + "/s";
      }
      function mean(channel) {
        return series.reduce((sum, p) => sum + p[channel], 0) / Math.max(1, series.length);
      }
      function sample(raw) {
        const row = raw.split("\n").find(x => x.trim().startsWith(iface + ":"));
        if (!row)
          return;
        const data = row.slice(row.indexOf(":") + 1).trim().split(/\s+/);
        rx = Number(data[0]);
        tx = Number(data[8]);
        const now = Date.now();
        if (!previous || rx < previous.rx || tx < previous.tx) {
          startRx = rx;
          startTx = tx;
          series = [];
        } else if (now > previous.time) {
          const dt = (now - previous.time) / 1000;
          series = series.concat([[(rx - previous.rx) / dt, (tx - previous.tx) / dt]]).slice(-36);
        }
        previous = {
          rx,
          tx,
          time: now
        };
      }
      onIfaceChanged: {
        previous = null;
        sharing = false;
        testing = false;
        reveal = false;
        address = "";
        if (!host.samples) {
          startRx = startTx = 0;
          series = [];
          rx = tx = 0;
        }
      }
      Process {
        id: traffic
        command: ["cat", "/proc/net/dev"]
        stdout: StdioCollector {
          onStreamFinished: net.sample(text)
        }
      }
      Timer {
        interval: 1000
        repeat: true
        triggeredOnStart: true
        running: !!net.iface && !host.samples
        onTriggered: if (!traffic.running)
          traffic.running = true
      }
      Process {
        id: lookup
        stdout: StdioCollector {
          onStreamFinished: {
            if (!net.reveal || lookup.command[5] !== net.iface)
              return;
            try {
              net.address = JSON.parse(text)[0].addr_info.filter(a => a.scope === "global").map(a => a.local + "/" + a.prefixlen).slice(0, 4).join("\n") || "—";
            } catch (e) {
              net.address = "—";
            }
          }
        }
      }
      Segments {
        visible: net.both
        width: parent.width
        labels: ["Ethernet", "Wi-Fi"]
        current: net.wifi ? 1 : 0
        onPicked: i => net.alternate = i === 1
      }
      Line {
        Column {
          Layout.fillWidth: true
          Ink {
            font.pixelSize: Style.font.title
            width: parent.width
            text: !net.iface ? t("offline") : net.wifi ? (relay.options.hideName ? "Wi-Fi" : api.connectedWifiNetwork?.name || "Wi-Fi") : "Ethernet"
          }
          Detail {
            text: [net.iface, net.wifi && net.signalPercent > 0 ? num(net.signalPercent) + "%" : "", api.restricted ? t("limited") : ""].filter(Boolean).join("  ·  ")
          }
        }
        Segments {
          visible: !!net.iface
          labels: ["B/s", "Mbps"]
          current: net.bits ? 1 : 0
          onPicked: i => net.bits = i === 1
        }
        Ink {
          visible: !!api.wifiDevice
          Layout.leftMargin: s(8)
          text: "Wi-Fi"
          color: page.dim
        }
        Lever {
          visible: !!api.wifiDevice
          label: "Wi-Fi"
          checked: Networking.wifiEnabled
          onToggled: api.toggleNetwork()
        }
      }
      Group {
        visible: !!net.iface
        Line {
          Repeater {
            model: 2
            Column {
              required property int index
              Layout.fillWidth: true
              Layout.preferredWidth: 1
              Heading {
                text: (index ? "↑  " : "↓  ") + t(index ? "upload" : "download")
                color: index ? page.upload : page.download
              }
              Ink {
                width: parent.width
                text: net.rate(net.last[index])
                font.pixelSize: Style.font.heading
                font.bold: true
              }
              Item { width: 1; height: s(6) }
              Trace {
                width: parent.width
                height: s(74)
                samples: net.series
                channel: parent.index
                tone: parent.index ? page.upload : page.download
              }
            }
          }
        }
        Repeater {
          model: ["peak", "average", "session", "totals"]
          Line {
            required property string modelData
            readonly property string metric: modelData
            Ink {
              text: t(parent.metric)
              color: page.dim
              Layout.fillWidth: true
              font.pixelSize: Style.font.bodySmall
            }
            Repeater {
              model: 2
              Ink {
                required property int index
                Layout.preferredWidth: parent.width * .30
                horizontalAlignment: Text.AlignRight
                text: {
                  if (parent.metric === "peak") return net.rate(net.peak(index));
                  if (parent.metric === "average") return net.rate(net.mean(index));
                  const delta = parent.metric === "session";
                  return bytes(index ? net.tx - (delta ? net.startTx : 0) : net.rx - (delta ? net.startRx : 0));
                }
              }
            }
          }
        }
      }
      PanelSeparator {}
      Line {
        Key {
          visible: !!net.iface
          Layout.fillWidth: true
          bordered: true
          iconText: net.reveal ? "󰛑" : "󰛐"
          text: t(net.reveal ? "mask" : "reveal")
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
          visible: !!net.iface
          Layout.fillWidth: true
          bordered: true
          iconText: "󰓅"
          text: net.testing ? t("cancel") : t("speed")
          selected: net.testing
          onClicked: net.testing = !net.testing
        }
        Key {
          visible: net.wifi && !relay.options.hideName && !!api.canShareNetwork(api.connectedWifiNetwork)
          bordered: true
          iconText: "󰐲"
          text: "Wi-Fi QR"
          selected: net.sharing
          onClicked: net.sharing = !net.sharing
        }
        Key {
          visible: !!api.hasCaptivePortal
          text: t("signIn")
          onClicked: {
            host.close();
            api.openCaptivePortal();
          }
        }
      }
      Group {
        visible: net.reveal
        Ink {
          width: parent.width
          text: net.address || "…"
          wrapMode: Text.WrapAnywhere
        }
        Key {
          enabled: !!net.address && net.address !== "—"
          text: t("copy")
          onClicked: api.copyToClipboard(net.address)
        }
      }
      Loader {
        width: parent.width
        active: net.testing
        visible: active
        sourceComponent: Group {
          // Use the helper's lifecycle and watchdog without opening its overlay.
          readonly property var speed: speedLoader.item
          Loader { id: speedLoader; visible: false; sourceComponent: host.speedBackend }
          Stats {
            labels: [t("download"), t("upload")]
            values: [speed?.downloadMbps, speed?.uploadMbps].map(v => v ? num(Number(v), 1) + " Mbps" : "—")
          }
          Detail {
            text: speed?.error || "speed.omarchy.org" + (speed?.running ? "  ·  " + t(speed.phase === "up" ? "upload" : "download") + "…" : "")
            wrapMode: Text.Wrap
          }
        }
      }
      Loader {
        width: parent.width
        active: net.sharing && net.wifi && !relay.options.hideName
        visible: active
        sourceComponent: Group {
          readonly property var qr: qrLoader.item
          Loader {
            id: qrLoader
            visible: false
            sourceComponent: host.shareBackend
            onLoaded: item.generate(net.iface)
          }
          Detail { text: qr?.error || (qr?.loading ? "…" : qr?.ssid || "") }
          Canvas {
            visible: !!qr?.showingQr
            anchors.horizontalCenter: parent.horizontalCenter
            width: qr?.qrSize ? qr.qrSize * Math.max(1, Math.floor(s(210) / qr.qrSize)) : 0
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
  }
  Component {
    id: agents
    Column {
      id: quota
      spacing: s(9)
      property var extras: []
      property bool checked: false
      property bool remaining: true
      property bool history: false
      property bool exact: !!relay.options.exact
      property string day: ""
      property double now: Date.now()
      readonly property var rows: [...api.providers, ...extras]
      // Omarchy splits subscriptions by account but copies provider-wide stats.
      readonly property var tracked: rows.filter((p, i) =>
        (p.todayTotalTokens != null || p.recentDays?.length) &&
        (!p.providerId || rows.findIndex(other => other.providerId === p.providerId) === i))
      readonly property var days: {
        const totals = {};
        for (const provider of tracked)
          for (const d of provider.recentDays || [])
            totals[d.date] = (totals[d.date] || 0) + Number(d.messageCount || 0);
        return Object.keys(totals).sort().slice(-7).map(date => ({date, count: totals[date]}));
      }
      readonly property real today: tracked.reduce((n, p) => n + Number(p.todayTotalTokens || 0), 0)
      readonly property real week: days.reduce((n, d) => n + d.count, 0)
      readonly property real high: Math.max(1, ...days.map(d => d.count))
      readonly property real selectedTotal: day ? days.find(d => d.date === day)?.count || 0 : today
      function tokens(n) {
        if (exact)
          return Number(n).toLocaleString(Qt.locale(C.I18n.formatLocale), "f", 0);
        if (n < 1000)
          return num(n);
        const i = Math.min(3, Math.floor(Math.log10(n) / 3));
        return num(n / Math.pow(1000, i), 2) + ["", "K", "M", "B"][i];
      }
      function daily(p) {
        return day ? p.recentDays?.find(d => d.date === day)?.messageCount : p.todayTotalTokens;
      }
      function reset(stamp) {
        const d = Date.parse(stamp);
        if (!isFinite(d))
          return "";
        const mins = Math.ceil((d - now) / 60000);
        if (mins <= 0)
          return t("stale");
        return (mins >= 1440 ? num(Math.floor(mins / 1440)) + "d " + num(Math.floor(mins / 60) % 24) + "h" : mins >= 60 ? num(Math.floor(mins / 60)) + "h " + num(mins % 60) + "m" : num(mins) + "m");
      }
      Timer {
        interval: 30000
        repeat: true
        running: true
        onTriggered: quota.now = Date.now()
      }
      Process {
        id: check
        command: ["timeout", "15", "python3", "-I", decodeURIComponent(String(Qt.resolvedUrl("quotas.py")).replace(/^file:\/\//, ""))]
        stdout: StdioCollector {
          onStreamFinished: {
            try {
              quota.extras = JSON.parse(text);
            } catch (e) {
              quota.extras = [
                {
                  providerName: "Relay",
                  problem: "unavailable"
                }
              ];
            }
            quota.checked = true;
          }
        }
      }
      Component.onCompleted: if (relay.options.autoQuota)
        check.running = true
      Stats {
        visible: quota.tracked.length > 0
        labels: [t("today"), t("week"), t("prompts")]
        values: [quota.tokens(quota.today), quota.days.length ? quota.tokens(quota.week) : "—",
          quota.tracked.some(p => p.hasPromptStats !== false && p.todayPrompts != null)
            ? num(quota.tracked.reduce((n,p) => n + (p.hasPromptStats === false ? 0 : Number(p.todayPrompts || 0)), 0)) : "—"]
      }
      Line {
        Segments {
          labels: [t("left"), t("used")].concat(quota.tracked.length ? [t("tokens")] : [])
          current: quota.history ? 2 : quota.remaining ? 0 : 1
          onPicked: i => {
            quota.history = i === 2;
            if (i < 2) quota.remaining = i === 0;
          }
        }
        Item {
          Layout.fillWidth: true
        }
        Key {
          iconText: "󰑐"
          text: check.running ? "…" : t("refresh")
          enabled: !check.running
          onClicked: {
            api.refreshNow();
            check.running = true;
          }
        }
      }
      Group {
        visible: quota.history
        Line {
          Repeater {
            model: quota.days
            Column {
              required property var modelData
              Layout.preferredWidth: 1
              Layout.fillWidth: true
              Rectangle {
                width: parent.width
                height: s(68)
                color: Qt.alpha(page.ink, .04)
                TapHandler { onTapped: dateButton.click() }
                HoverHandler { cursorShape: Qt.PointingHandCursor }
                Rectangle {
                  anchors.bottom: parent.bottom
                  width: parent.width
                  height: parent.height * modelData.count / quota.high
                  color: modelData.date === quota.day ? page.accent : Qt.alpha(page.blue, .75)
                }
              }
              Key {
                id: dateButton
                width: parent.width
                text: modelData.date.slice(5).replace("-", "/")
                selected: modelData.date === quota.day
                onClicked: quota.day = selected ? "" : modelData.date
              }
            }
          }
        }
        Line {
          Title { text: (quota.day || t("today")) + "  ·  " + quota.tokens(quota.selectedTotal) }
          Key {
            text: t("exact")
            selected: quota.exact
            onClicked: quota.exact = !quota.exact
          }
        }
        Repeater {
          model: quota.tracked
          Group {
            required property var modelData
            required property int index
            readonly property var count: quota.daily(modelData)
            Pair {
              label: modelData.providerName
              value: count == null ? "—" : quota.tokens(count) + (quota.selectedTotal ? "  ·  " + pct(count / quota.selectedTotal) : "")
            }
            Meter {
              fraction: quota.selectedTotal ? (count || 0) / quota.selectedTotal : 0
              tone: [page.blue, page.good, page.purple, page.download][index % 4]
            }
          }
        }
      }
      Repeater {
        model: quota.history ? [] : quota.rows
        Group {
          required property var modelData
          required property int index
          readonly property color meterColor: [page.blue, page.good, page.purple, page.download][index % 4]
          readonly property var provider: modelData
          readonly property var windows: provider.limits || []
          PanelSeparator {}
          Line {
            Title {
              text: provider.providerName + (provider.account ? "  #" + num(quota.rows.slice(0, index + 1).filter(p => p.providerId === provider.providerId).length) : "")
              color: meterColor
              font.pixelSize: Style.font.subtitle
            }
            Ink {
              visible: provider.todayTotalTokens != null && !provider.account
              text: quota.tokens(provider.todayTotalTokens || 0) + " " + t("tokens").toLowerCase()
              font.pixelSize: Style.font.bodySmall
            }
            Ink {
              text: provider.limitsStale ? t("stale") : (provider.tierLabel || "")
              color: page.dim
              font.pixelSize: Style.font.bodySmall
              Layout.maximumWidth: parent.width * .45
            }
          }
          Repeater {
            model: windows
            Column {
              required property var modelData
              readonly property real used: Number(modelData.percent)
              readonly property bool valid: isFinite(used) && used >= 0 && !(Date.parse(modelData.resetsAt) <= quota.now)
              readonly property real shown: quota.remaining ? Math.max(0, 1 - used) : used
              width: parent.width
              spacing: s(5)
              Line {
                Ink {
                  text: modelData.title || modelData.label || t("quota")
                  Layout.fillWidth: true
                  font.pixelSize: Style.font.body
                }
                Ink {
                  text: quota.reset(modelData.resetsAt)
                  color: page.dim
                  font.pixelSize: Style.font.bodySmall
                }
                Ink {
                  Layout.preferredWidth: s(44)
                  horizontalAlignment: Text.AlignRight
                  text: valid ? pct(shown) : "—"
                  color: gauge.tone
                }
              }
              Meter {
                id: gauge
                fraction: valid ? shown : 0
                tone: used >= .9 ? page.warning : meterColor
              }
            }
          }
          Pair {
            visible: !!provider.balance
            label: t("balance")
            value: provider.balance ? api.formatMoney(provider.balance.remaining, provider.balance.currency) : ""
          }
          Detail {
            visible: !windows.length && !provider.balance
            text: t(provider.problem || "noQuota")
            wrapMode: Text.Wrap
          }
        }
      }
      Detail {
        visible: !quota.rows.length
        text: t("noAgents")
        wrapMode: Text.Wrap
      }
      PanelSeparator {}
      Detail {
        visible: quota.checked && !quota.extras.length
        text: t("noKeys")
        wrapMode: Text.Wrap
      }
      Line {
        Key {
          Layout.fillWidth: true
          bordered: true
          enabled: !check.running
          visible: !quota.history
          text: check.running ? "…" : t("check")
          onClicked: check.running = true
        }
        Key {
          Layout.fillWidth: true
          bordered: true
          iconText: "󰆍"
          text: t("launch")
          onClicked: page.details = true
        }
      }
    }
  }
}
