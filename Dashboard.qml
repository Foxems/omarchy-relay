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
    else host.close();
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
    font.bold: true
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
    font.bold: true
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
  component Choices: Flow {
    width: parent.width
    spacing: page.s(6)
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
      }
      Key {
        visible: !!api
        text: t(kind === "audio" ? "mixer" : "overview")
        selected: !page.details
        onClicked: page.details = false
      }
      Key {
        visible: !!api
        objectName: "detailsTab"
        text: t(kind + "More")
        selected: page.details
        onClicked: page.details = true
      }
      Key {
        text: "󰅖"
        glyph: true
        Accessible.name: t("close")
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
            monitor: monitor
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
  readonly property var pageRoot: page
  Component {
    id: options
    Column {
      spacing: s(9)
      Line {
        Heading {
          text: t("panels") + "  " + num(relay.keys.filter(k => relay.uses(k)).length) + "/" + num(relay.keys.length)
          Layout.fillWidth: true
        }
        Key {
          bordered: true
          text: t("allStock")
          onClicked: relay.save("all", false)
        }
        Key {
          bordered: true
          text: t("all")
          onClicked: relay.save("all", true)
        }
      }
      Repeater {
        model: relay.keys
        Line {
          required property string modelData
          required property int index
          readonly property bool useRelay: relay.uses(modelData)
          Symbol {
            symbol: relay.icons[index]
            tone: useRelay ? page.accent : page.dim
          }
          Column {
            Layout.fillWidth: true
            Ink { width: parent.width; text: t(modelData); font.bold: true }
            Detail {
              text: modelData !== "media" && !relay.present(modelData) ? t("missing") : t(modelData + "Hint")
            }
          }
          Key {
            selected: !parent.useRelay
            text: t("stock")
            onClicked: relay.save(modelData, false)
          }
          Key {
            selected: parent.useRelay
            text: "Relay"
            onClicked: relay.save(modelData, true)
          }
        }
      }
      PanelSeparator {}
      Heading { text: t("preferences") }
      Repeater {
        model: ["appIcons", "bits", "hideName", "exact", "autoQuota"]
        Line {
          required property string modelData
          required property int index
          readonly property bool activeOption: relay.options[modelData] ?? (modelData === "appIcons")
          Symbol { symbol: relay.icons[[1,3,3,5,5][index]]; tone: page.dim }
          Ink {
            Layout.fillWidth: true
            text: t(modelData)
            wrapMode: Text.Wrap
          }
          Key {
            selected: parent.activeOption
            bordered: true
            Layout.minimumWidth: s(78)
            text: (selected ? "󰔡  " : "󰔢  ") + t(selected ? "on" : "off")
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
        Key {
          enabled: !!api.adapter
          text: t(radioPane.powered ? "turnOff" : "turnOn")
          onClicked: api.toggleBluetooth()
        }
      }
      Group {
        visible: scan.running
        Heading { text: t("nearby") }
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
              Ink { width: parent.width; text: api.deviceLabel(modelData); font.bold: true }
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
        PanelSeparator {}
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
            Title {
              text: api.deviceLabel(dev)
            }
            Ink {
              visible: dev.batteryAvailable
              text: "󰁹  " + pct(dev.battery)
              color: dev.battery < .2 ? page.warning : page.good
            }
          }
          Meter {
            visible: dev.batteryAvailable
            fraction: dev.battery
            tone: dev.battery < .2 ? page.warning : page.good
          }
          Line {
            Ink {
              text: page.details ? dev.address || "—" : t(dev.trusted ? "trusted" : "paired")
              color: page.dim
              Layout.fillWidth: true
              font.pixelSize: Style.font.body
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
        }
      }
      PanelSeparator {
        visible: radioPane.powered && api.connectedDevices.length > 0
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
            font.pixelSize: Style.font.title
          }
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
              candidates: [player.p?.desktopEntry, player.p?.identity]
              fallback: ""
            }
            Ink {
              anchors.centerIn: parent
              visible: !player.p
              text: "󰎆"
              color: C.Color.popups.background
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
          selected: true
          implicitHeight: s(38)
          bordered: true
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
          text: "󰒲  " + (relay.pauseAt ? relay.sleepyPlayer?.identity || t("sleep") : t("sleep"))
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
      PanelSeparator {
        visible: sources.count > 1
      }
      Heading {
        visible: sources.count > 1
        text: t("sources")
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
          text: (selected ? "✓  " : "") + modelData.identity + "  ·  " + modelData.trackTitle
          onClicked: player.service.selectPlayer(player.service.playerKey(modelData))
        }
      }
    }
  }
  Component {
    id: monitor
    Column {
      id: screenPane
      spacing: s(9)
      readonly property var current: api.current
      readonly property var hardware: api.displays.find(d => d.name === current?.name)
      readonly property var logical: api.shownRects.find(d => d.name === current?.name)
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
      Item {
        id: map
        width: parent.width
        height: s(page.details ? 144 : 80)
        visible: api.shownRects.length > (page.details ? 0 : 1)
        readonly property var rects: api.shownRects
        readonly property real leftEdge: Math.min(0, ...rects.map(r => r.x))
        readonly property real topEdge: Math.min(0, ...rects.map(r => r.y))
        readonly property real span: Math.max(1, ...rects.map(r => r.x + r.w)) - leftEdge
        readonly property real depth: Math.max(1, ...rects.map(r => r.y + r.h)) - topEdge
        readonly property real zoom: Math.min(width / span, height / depth)
        Repeater {
          model: map.rects
          Key {
            required property var modelData
            x: (map.width - map.span * map.zoom) / 2 + (modelData.x - map.leftEdge) * map.zoom
            y: (map.height - map.depth * map.zoom) / 2 + (modelData.y - map.topEdge) * map.zoom
            width: Math.max(1, modelData.w * map.zoom - s(3))
            height: Math.max(1, modelData.h * map.zoom - s(3))
            selected: screenPane.current?.name === modelData.name
            bordered: true
            text: num(api.segments.findIndex(d => d.name === modelData.name) + 1) + (width > s(84) ? "  " + modelData.name : "")
            onClicked: api.selectDisplay(modelData.name)
          }
        }
      }
      Repeater {
        model: api.segments
        Group {
          required property var modelData
          readonly property bool chosen: screenPane.current?.name === modelData.name
          Line {
            Rectangle {
              implicitWidth: s(38)
              implicitHeight: s(25)
              radius: Style.cornerRadius
              border.color: chosen ? page.accent : page.dim
              border.width: 1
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
                text: modelData.title + (modelData.focused ? "  ·  " + t("focused") : "")
                font.bold: true
                font.pixelSize: Style.font.subtitle
              }
              Detail {
                text: modelData.name + "  ·  " + modelData.specs
                font.pixelSize: Style.font.bodySmall
              }
            }
            Key {
              selected: chosen
              text: chosen ? t("active") : t("select")
              onClicked: api.selectDisplay(modelData.name)
            }
          }
        }
      }
      Detail {
        visible: !screenPane.current
        text: t("noMonitor")
      }
      PanelSeparator {
        visible: !!screenPane.current
      }
      Stats {
        visible: !!screenPane.logical
        labels: [t("desktop"), t("position"), t("diagonal")]
        values: {
          const r = screenPane.logical, d = screenPane.hardware;
          return [r ? r.w + "×" + r.h : "—", r ? r.x + ", " + r.y : "—",
            d?.physicalWidth && d.physicalHeight ? num(Math.hypot(d.physicalWidth, d.physicalHeight) / 25.4, 1) + "″" : "—"];
        }
      }
      Group {
        visible: page.details && !!screenPane.current
        Heading {
          text: t("place").arg(screenPane.current?.name || "")
          visible: !!api.layoutMovable
        }
        Line {
          visible: !!api.layoutMovable
          Repeater {
            model: ["leftSide", "above", "below", "rightSide"]
            Key {
              required property string modelData
              required property int index
              Layout.fillWidth: true
              bordered: true
              enabled: !api.actionBusy
              text: ["←", "↑", "↓", "→"][index] + " " + t(modelData)
              onClicked: api.placeShown(["left", "above", "below", "right"][index])
            }
          }
        }
        Heading { text: t("rotation") }
        Line {
          Repeater {
            model: 4
            Key {
              required property int index
              Layout.fillWidth: true
              text: num(index * 90) + "°"
              selected: Number(screenPane.hardware?.transform || 0) % 4 === index
              bordered: true
              enabled: !api.actionBusy && !!screenPane.current
              onClicked: if (!selected) api.setRotation(screenPane.current.name, index * 90)
            }
          }
        }
        Pair {
          visible: !!screenPane.hardware?.make
          label: t("maker")
          value: screenPane.hardware?.make || ""
        }
        Pair {
          visible: !!screenPane.hardware?.physicalWidth && !!screenPane.hardware?.physicalHeight
          label: t("size")
          value: (screenPane.hardware?.physicalWidth || 0) + " × " + (screenPane.hardware?.physicalHeight || 0) + " mm"
        }
      }
      Group {
        visible: !page.details && api.currentBrightness >= 0
        Line {
          Title {
            text: t("brightness")
          }
          Ink {
            text: num(brightness.value) + "%"
            color: page.accent
          }
        }
        Rail {
          id: brightness
          tone: page.warning
          width: parent.width
          from: 1
          value: api.currentBrightness
          onMoved: if (screenPane.current)
            api.setDisplayBrightness(screenPane.current.name, value)
        }
        Line {
          Repeater {
            model: [20, 45, 70, 100]
            Key {
              required property int modelData
              text: num(modelData) + "%"
              Layout.fillWidth: true
              selected: api.currentBrightness === modelData
              onClicked: api.setDisplayBrightness(screenPane.current.name, modelData)
            }
          }
        }
      }
      Heading {
        visible: !page.details && resolutions.count > 0
        text: t("resolution")
      }
      Choices {
        Repeater {
          id: resolutions
          model: page.details ? [] : screenPane.current?.resolutions || []
          Key {
            required property string modelData
            text: modelData
            selected: screenPane.current?.current === modelData
            bordered: true
            enabled: !api.actionBusy
            onClicked: if (!selected) api.setResolution(screenPane.current.name, modelData)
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
          model: page.details ? [] : screenPane.current?.scales || []
          Key {
            required property var modelData
            required property int index
            text: pct(Number(modelData))
            selected: index === screenPane.current?.scaleIndex
            enabled: !api.actionBusy
            onClicked: api.setScale(screenPane.current.name, modelData)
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
          model: page.details ? [] : screenPane.current?.refreshes || []
          Key {
            required property var modelData
            text: num(modelData.rate) + " Hz"
            selected: Math.round(modelData.rate) === Math.round(screenPane.current?.refreshRate)
            enabled: !api.actionBusy
            onClicked: api.setResolution(screenPane.current.name, screenPane.current.current + "@" + modelData.rate)
          }
        }
      }
      Line {
        visible: !page.details
        PanelSeparator { Layout.fillWidth: true }
      }
      Line {
        visible: !page.details
        Title {
          text: t("textSize") + "  ·  " + t("global")
        }
        Key {
          text: "−"
          onClicked: api.adjustTextSize(-1)
        }
        Ink {
          text: num(api.displayedTextPx()) + " px"
        }
        Key {
          text: "+"
          onClicked: api.adjustTextSize(1)
        }
      }
      Key {
        visible: page.details && !!api.mirrorAvailable
        width: parent.width
        bordered: true
        text: t(api.mirrorEnabled ? "extend" : "mirror")
        onClicked: api.setMirror(!api.mirrorEnabled)
      }
    }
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
            font.pixelSize: Style.font.title
            width: parent.width
            text: !net.iface ? t("offline") : net.wifi ? (relay.options.hideName ? "Wi-Fi" : api.connectedWifiNetwork?.name || "Wi-Fi") : "Ethernet"
          }
          Detail {
            text: [net.iface, net.wifi && net.signalPercent > 0 ? num(net.signalPercent) + "%" : "", api.restricted ? t("limited") : ""].filter(Boolean).join("  ·  ")
          }
        }
        Key {
          visible: !!net.iface
          text: net.bits ? "Mbps" : "B/s"
          bordered: true
          onClicked: net.bits = !net.bits
        }
        Key {
          visible: !!api.wifiDevice
          selected: Networking.wifiEnabled
          text: "Wi-Fi  " + t(selected ? "on" : "off")
          onClicked: api.toggleNetwork()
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
              Item {
                id: plot
                width: parent.width
                height: s(74)
                readonly property int channel: parent.index
                readonly property real ceiling: Math.max(1, net.peak(channel))
                Repeater {
                  model: 4
                  Rectangle {
                    required property int index
                    width: parent.width
                    height: 1
                    y: (parent.height - 1) * index / 3
                    color: page.line
                  }
                }
                Repeater {
                  model: 36
                  Rectangle {
                    required property int index
                    readonly property var point: net.series[index - 36 + net.series.length]
                    width: Math.max(1, plot.width / 36 - 1)
                    x: index * plot.width / 36
                    anchors.bottom: parent.bottom
                    height: point ? plot.height * point[plot.channel] / plot.ceiling : 0
                    color: plot.channel ? page.upload : page.download
                    opacity: .5 + index / 70
                  }
                }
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
                color: index ? page.upload : page.download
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
          text: net.testing ? t("cancel") : t("speed")
          selected: net.testing
          onClicked: net.testing = !net.testing
        }
        Key {
          visible: net.wifi && !relay.options.hideName && !!api.canShareNetwork(api.connectedWifiNetwork)
          bordered: true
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
      Stats {
        visible: quota.tracked.length > 0
        labels: [t("today"), t("week"), t("prompts")]
        values: [quota.tokens(quota.today), quota.days.length ? quota.tokens(quota.week) : "—",
          quota.tracked.some(p => p.hasPromptStats !== false && p.todayPrompts != null)
            ? num(quota.tracked.reduce((n,p) => n + (p.hasPromptStats === false ? 0 : Number(p.todayPrompts || 0)), 0)) : "—"]
      }
      Line {
        Key {
          text: t("left")
          selected: !quota.history && quota.remaining
          onClicked: { quota.history = false; quota.remaining = true; }
        }
        Key {
          text: t("used")
          selected: !quota.history && !quota.remaining
          onClicked: { quota.history = false; quota.remaining = false; }
        }
        Key {
          visible: quota.tracked.length > 0
          text: t("tokens")
          selected: quota.history
          onClicked: quota.history = true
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
                  color: modelData.date === quota.day ? page.accent : page.blue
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
                  font.bold: true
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
          text: "  " + t("launch")
          onClicked: page.details = true
        }
      }
    }
  }
}
