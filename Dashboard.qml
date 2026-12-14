import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import qs.Commons
import qs.Commons as C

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
  readonly property color warning: C.Color.warning
  implicitHeight: header.implicitHeight + 2 * s(14) + 1 + view.implicitHeight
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
  Keys.onEscapePressed: host.close()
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
    px: 11
    font.capitalization: Font.AllUppercase
    font.weight: Font.Bold
    font.letterSpacing: 1.15
    height: page.s(22)
  }
  component Tile: Rectangle {
    default property alias items: inner.data
    property color tint: page.ink
    width: parent.width
    implicitHeight: inner.implicitHeight + page.s(26)
    color: Qt.alpha(tint, .058)
    radius: page.s(14)
    Column {
      id: inner
      x: page.s(14)
      y: page.s(13)
      width: parent.width - 2 * x
      spacing: page.s(7)
    }
  }
  component Line: RowLayout {
    width: parent.width
    spacing: page.s(9)
  }
  component Title: Ink {
    font.weight: Font.Bold
    px: 16
    Layout.fillWidth: true
  }
  component Detail: Ink {
    color: page.dim
    px: 13
    width: parent.width
  }
  component Badge: Rectangle {
    property string symbol
    property color tone: page.accent
    implicitWidth: page.s(38)
    implicitHeight: implicitWidth
    radius: page.s(11)
    color: Qt.alpha(tone, .14)
    Mark {
      visible: parent.symbol === "relay"
      anchors.centerIn: parent
      width: s(20)
      height: width
    }
    Ink {
      visible: parent.symbol !== "relay"
      anchors.centerIn: parent
      text: parent.symbol
      color: parent.tone
      mono: true
      px: 20
    }
  }
  component Meter: Rectangle {
    property real fraction
    property color tone: page.accent
    width: parent.width
    height: page.s(6)
    color: page.line
    radius: height / 2
    Rectangle {
      width: parent.width * Math.max(0, Math.min(1, parent.fraction))
      height: parent.height
      radius: height / 2
      color: parent.tone
    }
  }
  component Pair: Line {
    property string label
    property string value
    Ink {
      text: parent.label
      color: page.dim
      px: 13
    }
    Ink {
      text: parent.value
      mono: true
      px: 13
      Layout.fillWidth: true
      horizontalAlignment: Text.AlignRight
    }
  }
  component Choices: Flow {
    width: parent.width
    spacing: page.s(6)
  }
  Column {
    id: body
    width: parent.width
    spacing: s(14)
    Line {
      id: header
      Badge {
        symbol: kind === "relay" ? "relay" : relay.icons[relay.keys.indexOf(kind)] || ""
      }
      Column {
        Layout.fillWidth: true
        Ink {
          text: kind === "relay" ? "RELAY   /   V1.0" : "RELAY   /   0" + (relay.keys.indexOf(kind) + 1)
          mono: true
          px: 10
          font.letterSpacing: 1
          color: accent
        }
        Ink {
          text: t(kind)
          font.bold: true
          px: 22
          width: parent.width
        }
      }
      Key {
        visible: !!api
        text: t(kind + "More") + "  ↗"
        onClicked: host.advanced()
      }
      Key {
        text: "󰅖"
        glyph: true
        Accessible.name: t("close")
        onClicked: host.close()
      }
    }
    Rectangle {
      width: parent.width
      height: 1
      color: line
    }
    Flickable {
      id: scroll
      width: parent.width
      height: Math.max(0, page.height - y)
      implicitHeight: view.implicitHeight
      contentHeight: view.implicitHeight
      clip: true
      boundsBehavior: Flickable.StopAtBounds
      ScrollBar.vertical: ScrollBar {
        width: s(4)
      }
      Loader {
        id: view
        width: parent.width
        active: page.live
        sourceComponent: ({
            relay: options,
            media: music,
            agents: agents,
            bluetooth: radio,
            network: network,
            monitor: monitor
          })[kind] || null
        onLoaded: scroll.contentY = 0
      }
    }
  }
  Component {
    id: options
    Column {
      spacing: s(12)
      Line {
        Heading {
          text: t("panels")
          Layout.fillWidth: true
        }
        Key {
          text: t("all")
          onClicked: relay.save("all", true)
        }
        Key {
          text: t("stock")
          onClicked: relay.save("all", false)
        }
      }
      Repeater {
        model: relay.keys
        Tile {
          required property string modelData
          required property int index
          readonly property bool on: relay.uses(modelData)
          tint: on ? page.accent : page.ink
          Line {
            Badge {
              symbol: relay.icons[index]
              tone: on ? page.accent : page.dim
            }
            Column {
              Layout.fillWidth: true
              Ink {
                text: t(modelData)
                font.bold: true
                px: 15
              }
              Detail {
                text: modelData !== "media" && !relay.present(modelData) ? t("missing") : t(modelData + "Hint")
              }
            }
            Key {
              selected: on
              text: on ? "✓  Relay" : t("stock")
              Accessible.name: t(modelData) + " " + text
              onClicked: relay.save(modelData, !on)
            }
          }
        }
      }
      Heading {
        text: t("preferences")
      }
      Repeater {
        model: ["hideName", "autoQuota"]
        Line {
          required property string modelData
          Ink {
            Layout.fillWidth: true
            text: t(modelData)
            wrapMode: Text.Wrap
          }
          Key {
            selected: !!relay.options[modelData]
            text: selected ? t("on") : t("off")
            onClicked: relay.save(modelData, !selected)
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
      spacing: s(12)
      readonly property bool powered: !!api.adapter?.enabled
      property bool saved: true
      Line {
        Title {
          text: !api.adapter ? t("noAdapter") : radioPane.powered ? t("connected").arg(num(api.connectedDevices.length)) : t("off")
        }
        Key {
          enabled: !!api.adapter
          text: t(radioPane.powered ? "turnOff" : "turnOn")
          onClicked: api.toggleBluetooth()
        }
      }
      Repeater {
        model: radioPane.powered ? api.connectedDevices : []
        Tile {
          required property var modelData
          readonly property var dev: modelData
          readonly property var sink: api.bluetoothAudioSink(dev)
          tint: page.accent
          Line {
            Badge {
              symbol: dev.icon?.includes("mouse") ? "󰍽" : dev.icon?.includes("keyboard") ? "󰌌" : sink ? "󰋋" : "󰂱"
            }
            Title {
              text: api.deviceLabel(dev)
            }
            Ink {
              visible: dev.batteryAvailable
              text: pct(dev.battery)
              mono: true
              color: dev.battery < .2 ? page.warning : page.accent
            }
          }
          Meter {
            visible: dev.batteryAvailable
            fraction: dev.battery
            tone: dev.battery < .2 ? page.warning : page.accent
          }
          Line {
            Ink {
              text: t(dev.trusted ? "trusted" : "paired")
              color: page.dim
              Layout.fillWidth: true
              px: 13
            }
            Key {
              visible: !!sink
              text: t("output")
              onClicked: api.setDefaultAudioSink(sink)
            }
            Key {
              enabled: !api.pendingAction(dev.address)
              text: enabled ? t("disconnect") : "…"
              onClicked: api.disconnectDevice(dev)
            }
          }
        }
      }
      Line {
        visible: radioPane.powered
        Heading {
          text: t("saved")
          Layout.fillWidth: true
        }
        Key {
          text: radioPane.saved ? t("hide") : t("show")
          onClicked: radioPane.saved = !radioPane.saved
        }
      }
      Repeater {
        model: radioPane.powered && radioPane.saved ? api.knownDevices : []
        Line {
          required property var modelData
          Ink {
            text: "󰂯"
            color: page.dim
            mono: true
            px: 18
          }
          Ink {
            text: api.deviceLabel(modelData)
            Layout.fillWidth: true
          }
          Key {
            enabled: !api.pendingAction(modelData.address)
            text: enabled ? t("connect") : "…"
            onClicked: api.connectDevice(modelData)
          }
        }
      }
      Detail {
        visible: radioPane.powered
        text: t("pairHint")
        wrapMode: Text.Wrap
      }
    }
  }
  Component {
    id: music
    Column {
      id: player
      spacing: s(12)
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
      Tile {
        tint: page.accent
        Line {
          Rectangle {
            implicitWidth: s(78)
            implicitHeight: implicitWidth
            radius: s(12)
            color: Qt.alpha(page.accent, .14)
            Repeater {
              model: [.26, .5, .75, .41, .58, .34, .2]
              Rectangle {
                required property int index
                required property real modelData
                x: s(11 + index * 8)
                width: s(4)
                radius: width / 2
                height: parent.height * modelData
                anchors.verticalCenter: parent.verticalCenter
                color: page.accent
              }
            }
          }
          Column {
            Layout.fillWidth: true
            spacing: s(3)
            Heading {
              text: player.p?.identity || "MPRIS"
              width: parent.width
            }
            Ink {
              text: player.p?.trackTitle || t("nothing")
              width: parent.width
              font.bold: true
              px: 20
            }
            Detail {
              text: player.p ? [player.p.trackArtist, player.p.trackAlbum].filter(Boolean).join("  ·  ") : t("startPlayer")
            }
          }
        }
        Rail {
          id: seek
          visible: !!player.p?.lengthSupported && !!player.p?.positionSupported && to > 0
          width: parent.width
          to: player.p?.length || 0
          enabled: !!player.p?.canSeek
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
            mono: true
            px: 12
            Layout.fillWidth: true
          }
          Ink {
            text: player.time(seek.to)
            mono: true
            px: 12
            color: page.dim
          }
        }
      }
      Line {
        Key {
          Layout.fillWidth: true
          glyph: true
          text: "󰒮"
          Accessible.name: t("previous")
          enabled: !!player.p?.canGoPrevious
          onClicked: player.p.previous()
        }
        Key {
          Layout.fillWidth: true
          text: "−10 s"
          enabled: !!player.p?.canSeek
          onClicked: player.p.seek(-10)
        }
        Key {
          Layout.fillWidth: true
          glyph: true
          text: player.p?.isPlaying ? "󰏤" : "󰐊"
          Accessible.name: t("play")
          prominent: true
          implicitHeight: s(46)
          enabled: !!player.p?.canTogglePlaying
          onClicked: player.p.togglePlaying()
        }
        Key {
          Layout.fillWidth: true
          text: "+10 s"
          enabled: !!player.p?.canSeek
          onClicked: player.p.seek(10)
        }
        Key {
          Layout.fillWidth: true
          glyph: true
          text: "󰒭"
          Accessible.name: t("next")
          enabled: !!player.p?.canGoNext
          onClicked: player.p.next()
        }
      }
      Line {
        visible: !!player.p?.volumeSupported
        Ink {
          text: "󰕾"
          mono: true
          px: 18
        }
        Rail {
          Layout.fillWidth: true
          value: (player.p?.volume || 0) * 100
          onMoved: player.p.volume = value / 100
        }
        Ink {
          text: pct(player.p?.volume || 0)
          mono: true
        }
      }
      Choices {
        Key {
          visible: !!player.p?.shuffleSupported
          text: t("shuffle")
          selected: !!player.p?.shuffle
          onClicked: player.p.shuffle = !selected
        }
        Key {
          visible: !!player.p?.loopSupported
          selected: !!player.p?.loopState
          text: t(["repeat", "track", "playlist"][player.p?.loopState || 0])
          onClicked: player.p.loopState = (player.p.loopState + 1) % 3
        }
        Key {
          visible: !!player.p?.canRaise
          text: t("openApp")
          onClicked: {
            player.p.raise();
            host.close();
          }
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
          text: t("sleep")
          Layout.fillWidth: true
          px: 13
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
      Heading {
        visible: sources.count > 0
        text: t("sources")
      }
      Repeater {
        id: sources
        model: player.service?.sourcePlayers || []
        Key {
          required property var modelData
          selected: player.p === modelData
          width: parent.width
          text: (selected ? "✓  " : "") + modelData.identity + "   ·   " + modelData.trackTitle
          onClicked: player.service.selectPlayer(player.service.playerKey(modelData))
        }
      }
    }
  }
  Component {
    id: monitor
    Column {
      id: display
      spacing: s(12)
      readonly property var current: api.current
      Component.onCompleted: {
        api.selectedName = "";
        api.refresh();
      }
      Timer {
        interval: 5000
        repeat: true
        running: true
        onTriggered: api.refresh()
      }
      Repeater {
        model: api.segments
        Tile {
          required property var modelData
          readonly property bool chosen: display.current?.name === modelData.name
          tint: chosen ? page.accent : page.ink
          Line {
            Rectangle {
              implicitWidth: s(58)
              implicitHeight: s(36)
              radius: s(5)
              border.color: chosen ? page.accent : page.dim
              border.width: s(2)
              color: "transparent"
              Ink {
                anchors.centerIn: parent
                text: num(indexLabel())
                function indexLabel() {
                  return api.segments.findIndex(m => m.name === modelData.name) + 1;
                }
                color: parent.border.color
                font.bold: true
              }
            }
            Column {
              Layout.fillWidth: true
              Ink {
                width: parent.width
                text: modelData.title
                font.bold: true
                px: 16
              }
              Detail {
                text: modelData.name + "  ·  " + modelData.current + "  ·  " + num(modelData.refreshRate) + " Hz"
                px: 12
              }
            }
            Key {
              selected: chosen
              text: chosen ? "✓" : t("select")
              onClicked: api.selectDisplay(modelData.name)
            }
          }
        }
      }
      Detail {
        visible: !display.current
        text: t("noMonitor")
      }
      Tile {
        visible: api.currentBrightness >= 0
        Line {
          Title {
            text: t("brightness")
          }
          Ink {
            text: num(brightness.value) + "%"
            mono: true
            color: page.accent
          }
        }
        Rail {
          id: brightness
          width: parent.width
          from: 1
          value: api.currentBrightness
          onMoved: if (display.current)
            api.setDisplayBrightness(display.current.name, value)
        }
        Line {
          Repeater {
            model: [20, 45, 70, 100]
            Key {
              required property int modelData
              text: num(modelData) + "%"
              Layout.fillWidth: true
              selected: api.currentBrightness === modelData
              onClicked: api.setDisplayBrightness(display.current.name, modelData)
            }
          }
        }
      }
      Heading {
        visible: scales.count > 0
        text: t("scale")
      }
      Choices {
        Repeater {
          id: scales
          model: display.current?.scales || []
          Key {
            required property var modelData
            required property int index
            text: pct(Number(modelData))
            selected: index === display.current?.scaleIndex
            enabled: !api.actionBusy
            onClicked: api.setScale(display.current.name, modelData)
          }
        }
      }
      Heading {
        visible: rates.count > 0
        text: t("refreshRate")
      }
      Choices {
        Repeater {
          id: rates
          model: display.current?.refreshes || []
          Key {
            required property var modelData
            text: num(modelData.rate) + " Hz"
            selected: Math.round(modelData.rate) === Math.round(display.current?.refreshRate)
            enabled: !api.actionBusy
            onClicked: api.setResolution(display.current.name, display.current.current + "@" + modelData.rate)
          }
        }
      }
      Line {
        Title {
          text: t("textSize")
        }
        Key {
          text: "−"
          onClicked: api.adjustTextSize(-1)
        }
        Ink {
          text: num(api.displayedTextPx()) + " px"
          mono: true
        }
        Key {
          text: "+"
          onClicked: api.adjustTextSize(1)
        }
      }
      Key {
        visible: !!api.mirrorAvailable
        width: parent.width
        text: t(api.mirrorEnabled ? "extend" : "mirror")
        onClicked: api.setMirror(!api.mirrorEnabled)
      }
    }
  }
  Component {
    id: network
    Column {
      id: net
      spacing: s(12)
      property bool alternate: false
      readonly property bool both: !!api.wifiDevice?.connected && !!api.wiredDevice?.connected
      readonly property bool wifi: both ? alternate : api.kind === "wifi"
      readonly property string iface: api.kind === "disconnected" ? "" : (wifi ? api.wifiDevice?.name : api.wiredDevice?.name) || ""
      property bool reveal: false
      property string address: ""
      property var series: host.samples || []
      property var previous: null
      property real rx: host.rx || 0
      property real tx: host.tx || 0
      readonly property var last: series[series.length - 1] || [0, 0]
      readonly property real peak: series.reduce((m, p) => Math.max(m, p[0], p[1]), 1)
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
        if (previous && now > previous.time && rx >= previous.rx && tx >= previous.tx) {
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
        reveal = false;
        address = "";
        if (!host.samples) {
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
      Line {
        visible: net.both
        Key {
          Layout.fillWidth: true
          text: "Ethernet"
          selected: !net.wifi
          onClicked: net.alternate = false
        }
        Key {
          Layout.fillWidth: true
          text: "Wi-Fi"
          selected: net.wifi
          onClicked: net.alternate = true
        }
      }
      Line {
        Column {
          Layout.fillWidth: true
          Ink {
            font.bold: true
            px: 18
            width: parent.width
            text: !net.iface ? t("offline") : net.wifi ? (relay.options.hideName ? "Wi-Fi" : api.connectedWifiNetwork?.name || "Wi-Fi") : "Ethernet"
          }
          Detail {
            text: [net.iface, net.wifi && api.signalStrength > 0 ? num(api.signalStrength) + "%" : "", api.restricted ? t("limited") : ""].filter(Boolean).join("  ·  ")
          }
        }
        Key {
          visible: !!api.wifiDevice
          selected: Networking.wifiEnabled
          text: "Wi-Fi  " + t(selected ? "on" : "off")
          onClicked: api.toggleNetwork()
        }
      }
      Tile {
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
                color: index ? page.warning : page.accent
              }
              Ink {
                width: parent.width
                text: net.series.length ? bytes(net.last[index]) + "/s" : "—"
                mono: true
                px: 17
                font.bold: true
              }
            }
          }
        }
        Item {
          width: parent.width
          height: s(88)
          Repeater {
            model: 4
            Rectangle {
              required property int index
              width: parent.width
              height: 1
              y: parent.height * index / 3
              color: page.line
            }
          }
          Row {
            anchors.fill: parent
            Repeater {
              model: 36
              Item {
                required property int index
                readonly property var point: net.series[index - 36 + net.series.length] || [0, 0]
                width: parent.width / 36
                height: parent.height
                Rectangle {
                  width: parent.width * .55
                  height: parent.height * parent.point[0] / net.peak
                  anchors.bottom: parent.bottom
                  radius: 2
                  color: page.accent
                }
                Rectangle {
                  width: parent.width * .25
                  height: parent.height * parent.point[1] / net.peak
                  anchors.bottom: parent.bottom
                  anchors.right: parent.right
                  radius: 2
                  color: page.warning
                }
              }
            }
          }
        }
        Pair {
          label: t("peak")
          value: net.series.length ? bytes(net.peak) + "/s" : "—"
        }
        Pair {
          visible: net.series.length > 1
          label: t("average")
          value: "↓ " + bytes(net.mean(0)) + "/s   ↑ " + bytes(net.mean(1)) + "/s"
        }
        Pair {
          label: t("totals")
          value: "↓ " + bytes(net.rx) + "   ↑ " + bytes(net.tx)
        }
      }
      Choices {
        Key {
          visible: !!net.iface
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
          text: t("speed")
          onClicked: {
            host.close();
            relay.shell.summon("omarchy.speedtest", "{}");
          }
        }
        Key {
          visible: net.wifi
          text: "Wi-Fi QR"
          onClicked: {
            host.close();
            relay.shell.summon("omarchy.wifiqr", "{}");
          }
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
      Tile {
        visible: net.reveal
        Ink {
          width: parent.width
          text: net.address || "…"
          mono: true
          wrapMode: Text.WrapAnywhere
        }
        Key {
          enabled: !!net.address && net.address !== "—"
          text: t("copy")
          onClicked: api.copyToClipboard(net.address)
        }
      }
      Detail {
        text: t("addressHint")
        wrapMode: Text.Wrap
      }
    }
  }
  Component {
    id: agents
    Column {
      id: quota
      spacing: s(12)
      property var extras: []
      property bool checked: false
      property bool remaining: true
      property double now: Date.now()
      readonly property var rows: [...api.providers, ...extras]
      function reset(stamp) {
        const d = Date.parse(stamp);
        if (!isFinite(d))
          return "";
        const mins = Math.ceil((d - now) / 60000);
        if (mins <= 0)
          return t("stale");
        return "↻ " + (mins >= 1440 ? num(Math.floor(mins / 1440)) + "d " + num(Math.floor(mins / 60) % 24) + "h" : mins >= 60 ? num(Math.floor(mins / 60)) + "h " + num(mins % 60) + "m" : num(mins) + "m");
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
      Line {
        Key {
          text: t("left")
          selected: quota.remaining
          onClicked: quota.remaining = true
        }
        Key {
          text: t("used")
          selected: !quota.remaining
          onClicked: quota.remaining = false
        }
        Item {
          Layout.fillWidth: true
        }
        Key {
          text: check.running ? "…" : "↻  " + t("refresh")
          enabled: !check.running
          onClicked: {
            api.refreshNow();
            check.running = true;
          }
        }
      }
      Repeater {
        model: quota.rows
        Tile {
          required property var modelData
          readonly property var provider: modelData
          readonly property var windows: provider.limits || []
          Line {
            Title {
              text: provider.providerName
            }
            Ink {
              text: provider.limitsStale ? t("stale") : (provider.tierLabel || "")
              color: page.dim
              px: 12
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
                  px: 13
                }
                Ink {
                  text: quota.reset(modelData.resetsAt)
                  color: page.dim
                  px: 12
                  mono: true
                }
                Ink {
                  text: valid ? pct(shown) : "—"
                  mono: true
                  color: gauge.tone
                  font.bold: true
                }
              }
              Meter {
                id: gauge
                fraction: valid ? shown : 0
                tone: used >= .9 ? page.warning : page.accent
              }
            }
          }
          Pair {
            visible: !!provider.balance
            label: t("balance")
            value: provider.balance ? api.formatMoney(provider.balance.remaining, provider.balance.currency) : ""
          }
          Pair {
            visible: !!provider.todayTotalTokens
            label: t("today")
            value: num(provider.todayTotalTokens)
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
      Tile {
        tint: page.accent
        Title {
          text: "Factory  ·  Tavily  ·  Firecrawl"
          px: 14
        }
        Detail {
          text: t(quota.checked && !quota.extras.length ? "noKeys" : "quotaHint")
          wrapMode: Text.Wrap
        }
        Key {
          width: parent.width
          enabled: !check.running
          text: check.running ? "…" : t("check")
          onClicked: check.running = true
        }
      }
      Key {
        width: parent.width
        text: t("launch")
        onClicked: {
          host.close();
          api.launchAgent();
        }
      }
    }
  }
}
