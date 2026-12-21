import QtQuick
import QtTest
import Quickshell
import qs.Commons as C
import "plugin"

ShellRoot {
  id: mock
  C.Translations { id: strings; directory: Qt.resolvedUrl("plugin/i18n") }
  property var keys: ["bluetooth", "audio", "media", "network", "monitor", "agents"]
  property var icons: ["󰂯", "󰕾", "󰎆", "󰖩", "󰍹", "󱚣"]
  property var options: ({})
  function uses(k) {
    return k !== "monitor";
  }
  function present(k) {
    return true;
  }
  property var relay: mock
  property var backend: kind === "relay" || kind === "media" ? null : kind === "network" ? ({
      kind: "ethernet",
      signalStrength: -1,
      connectedWifiNetwork: {name: "Studio", signalStrength: .73},
      canShareNetwork: () => false,
      wiredDevice,
      wifiDevice,
      info: {iface: "enp4s0", ip: "192.0.2.15", gateway: "192.0.2.1"},
      headerDetail: () => "1 Gbit/s",
      formatPingLatency: () => "12 ms",
      formatPacketLoss: () => "0%",
      dnsProviders: ["DHCP", "Cloudflare", "Google", "Custom"],
      dnsEffective: "Cloudflare",
      wifiIconFor: () => "󰤨",
      canForgetNetwork: n => n.known,
      requiresCredentials: () => true,
      wifiNetworks: [{ssid: "Studio 5G", signal: 92, known: true}, {ssid: "Garden", signal: 71}, {ssid: "Guest", signal: 47}]
    }) : mock
  property var media: mock
  property bool quick: true
  property int idx: 0
  property string kind: ["relay", ...keys, "agents", "agents", "network", "monitor", "audio", "bluetooth"][idx]
  property string shot: ["relay", ...keys, "tokens", "accounts", "connections", "layout", "devices", "manage"][idx]
  property bool layoutMovable: true
  function starred(p) { return p.providerName === "Codex"; }
  function defaultIdFor(p) { return p.providerName; }
  function launches(p) { return true; }
  function supportsSignIn(p) { return true; }
  function forgets(p) { return true; }
  function sourceGlyph(d) { return "󰍬"; }
  function sinkGlyph(d) { return "󰕾"; }
  property bool hasInput: true
  property bool hasOutput: true
  property bool inputMuted: false
  property bool outputMuted: false
  property real inputVolume: .82
  property real outputVolume: .42
  property var volumeSink: ({id:1,name:"Arctis Nova 5"})
  property var source: ({id:2,name:"Studio USB"})
  property var audioSinks: [volumeSink, {id:3,name:"HDMI"}]
  property var audioSources: [source]
  property var audioStreams: ["Brave", "mpv", "Discord"].map((name, i) => ({
    name, audio: {volume:[.35,.76,.5][i], muted:i === 2}
  }))
  function rowSnapshot(list) { return list; }
  function nodeFor(row) { return row; }
  function nodeLabel(n) { return n.name; }
  function streamLabel(n) { return n.name; }
  function nodeProps(n) { return {"application.process.binary": n.name === "Brave" ? "brave-browser" : n.name.toLowerCase()}; }
  property bool owesDiscoveryStop: false
  property var discoveredDevices: [{name:"Pocket speaker",address:"02:00:00:00:00:01"}]
  property var adapter: ({
      enabled: true
    })
  property var connectedDevices: [
    {
      name: "Studio Headphones",
      address: "02:00:00:00:00:02",
      icon: "audio",
      trusted: true,
      batteryAvailable: true,
      battery: .76
    },
    {
      name: "MX Master 3S",
      address: "02:00:00:00:00:03",
      icon: "mouse",
      trusted: true,
      batteryAvailable: true,
      battery: .36
    }
  ]
  property var knownDevices: [
    {
      name: "Living room speaker", address: "02:00:00:00:00:04"
    },
    {
      name: "Keychron K3", address: "02:00:00:00:00:05"
    }
  ]
  function bluetoothAudioSink(d) {
    return d.icon === "audio" ? {} : null;
  }
  function pendingAction(a) {
    return false;
  }
  function deviceLabel(d) {
    return d.name;
  }
  function playerKey(p) {
    return p.identity;
  }
  property var activePlayer: ({
      identity: "mpv",
      isPlaying: true,
      trackTitle: "Velvet Signal",
      trackArtist: "Paper Planets",
      trackAlbum: "Night Shift",
      length: 274,
      position: 107,
      volume: .61,
      canSeek: true,
      canTogglePlaying: true,
      canGoNext: true,
      canGoPrevious: true,
      positionSupported: true,
      lengthSupported: true,
      volumeSupported: true,
      shuffleSupported: true,
      shuffle: true,
      loopSupported: true,
      loopState: 0,
      canRaise: true,
      canPause: true
    })
  property var sourcePlayers: [activePlayer,
    {
      identity: "Firefox",
      trackTitle: "Late Night Radio"
    }
  ]
  property var wiredDevice: ({
      connected: mock.dualLink,
      name: "enp4s0"
    })
  property var wifiDevice: ({
      connected: mock.dualLink,
      name: "wlan0"
    })
  property bool dualLink: false
  property bool speedActive: false
  property Component speedBackend: Item {
    property bool running: true
    property string phase: "down"
    Component.onCompleted: mock.speedActive = true
    Component.onDestruction: mock.speedActive = false
  }
  function hasText(item, text) {
    return (item.visible && String(item.text || "").includes(text)) || item.children.some(child => hasText(child, text));
  }
  property var samples: Array.from({
    length: 36
  }, (_, i) => [Math.round(1e6 * (1 + Math.sin(i * .61) * .56) * (1 + (i * 17 % 13))), Math.round(2e5 * (1 + (i * 11 % 16)))])
  property double rx: 23948270010
  property double tx: 3516812440
  property var segments: [
    {
      name: "DP-1",
      title: "Studio Display",
      current: "3840x2160",
      focused: true,
      specs: "3840×2160 · 144 Hz · 163 ppi",
      resolutions: ["1920x1080", "2560x1440", "3840x2160"],
      refreshRate: 144,
      scales: ["1", "1.25", "1.6", "2"],
      scaleIndex: 1,
      refreshes: [
        {
          rate: "60"
        },
        {
          rate: "120"
        },
        {
          rate: "144"
        }
      ]
    },
    {
      name: "eDP-1",
      title: "Laptop",
      current: "1920x1080",
      specs: "1920×1080 · 60 Hz · 141 ppi",
      refreshRate: 60
    }
  ]
  property var current: segments[0]
  property var displays: [{name:"DP-1",physicalWidth:597,physicalHeight:336,make:"Studio"}]
  property var shownRects: [{name:"DP-1",x:0,y:0,w:3072,h:1728},{name:"eDP-1",x:3072,y:648,w:1920,h:1080}]
  property string selectedName: ""
  property var trial: null
  property int trialLeft: 15
  property var previousLayout: null
  property var sent: null
  property string attempted: ""
  function identify(list) {}
  property bool restoring: false
  signal restored()
  function runNextAction() {}
  function selectDisplay(name) { current = segments.find(d => d.name === name); }
  function applyLayout(make) { sent = make(); shownRects = sent; }
  function setResolution(name, mode) { attempted = name + " " + mode; }
  function tryMode(name, mode, previous, scale, rects) { trial = {name, mode, previous}; }
  function endTrial(keep) { trial = null; }
  property int currentBrightness: 70
  property bool actionBusy: false
  property bool mirrorAvailable: true
  function displayedTextPx() {
    return 12;
  }
  function refresh() {
  }
  function w(label, p, h) {
    return {
      title: label,
      percent: p,
      resetsAt: new Date(Date.now() + h * 3600000).toISOString()
    };
  }
  property var providers: [
    {
      providerName: "Codex",
      todayTotalTokens: 24382875,
      todayPrompts: 83,
      recentDays: recent([12, 7, 18, 21, 6, 15, 24.382875]),
      tierLabel: "Pro",
      limits: [w("Session", .27, 3.2), w("Weekly", .61, 64)]
    },
    {
      providerName: "Devin",
      todayTotalTokens: 58985032,
      todayPrompts: 47,
      recentDays: recent([18, 26, 51, 16, 21, 66, 58.985032]),
      limits: [w("Standard · 5h", .48, 1.5), w("Standard · 7d", .92, 36)]
    },
    {
      providerName: "Claude",
      todayTotalTokens: 8780000,
      todayPrompts: 19,
      recentDays: recent([5, 8, 2, 14, 11, 6, 8.78]),
      tierLabel: "Max",
      limits: [w("Weekly", .14, 91)]
    }
  ]
  function recent(values) {
    return values.map((n,i) => ({date:"2026-12-" + (10+i), messageCount:Math.round(n*1e6)}));
  }
  function named(item, name) {
    if (item.objectName === name) return item;
    for (const child of item.children) {
      const found = named(child, name);
      if (found) return found;
    }
    return null;
  }
  function expect(actual, wanted, what) {
    if (JSON.stringify(actual) !== JSON.stringify(wanted))
      throw Error(what + ": " + JSON.stringify(actual) + ", expected " + JSON.stringify(wanted));
  }
  function spot() { const r = named(page, "arrange").rect; return [r.x, r.y]; }
  function arrangement() {
    const start = JSON.parse(JSON.stringify(shownRects));
    const editor = named(page, "arrange"), laptop = named(page, "screen-eDP-1");
    // A click selects without moving anything.
    hands.mouseClick(laptop, 9, 9);
    expect([current.name, editor.dirty], ["eDP-1", false], "Click");
    // Drag from the right side to the left: it lands touching, in a draft.
    hands.mousePress(laptop, 9, 9);
    hands.mouseMove(laptop, -60, 5);
    hands.mouseMove(laptop, 9 - (3072 + 1900) * editor.zoom, 9);
    hands.mouseRelease(laptop, 9 - (3072 + 1900) * editor.zoom, 9);
    expect([spot(), editor.dirty, sent], [[-1920, 648], true, null], "Drag");
    hands.keyClick(Qt.Key_Up);
    hands.keyClick(Qt.Key_Up, Qt.ShiftModifier);
    expect(spot(), [-1920, 637], "Nudge");
    const y = named(page, "position-y");
    y.forceActiveFocus();
    y.selectAll();
    for (const digit of "123") hands.keyClick(digit);
    expect([spot(), quick], [[-1920, 123], true], "Typing");
    // Overlaps can't be applied. Applying shifts the origin back to zero.
    editor.move("eDP-1", -1900, 123);
    expect(editor.problem, "overlap", "Overlap");
    press(page, strings.t("apply"));
    expect(sent, null, "Overlap applied");
    editor.move("eDP-1", -1920, 123);
    if (!press(page, strings.t("apply"))) throw Error("Missing Apply");
    expect(sent.map(r => [r.x, r.y]), [[1920, 0], [0, 123]], "Apply");
    if (!press(page, strings.t("undo"))) throw Error("Missing Undo");
    expect([shownRects, editor.dirty], [start, false], "Undo");
    // A size change drops a stale draft.
    editor.move("eDP-1", 5000, 0);
    shownRects = [start[0], Object.assign({}, start[1], {w: 1080, h: 1920})];
    expect(editor.dirty, false, "Stale draft");
    shownRects = start;
    // A new mode asks to be kept and locks everything else meanwhile.
    current = segments[0];
    page.details = false;
    if (!press(page, "2560×1440")) throw Error("Missing resolution");
    expect([attempted, trial?.previous], ["DP-1 2560x1440", "3840x2160@144.00"], "Mode");
    attempted = "";
    press(page, "1920×1080");
    expect(attempted, "", "Mode change during a trial");
    if (!press(page, strings.t("keep"))) throw Error("Missing Keep");
    expect(trial, null, "Keep");
    console.log("arrangement ok");
  }
  function press(item, text) {
    if (!item.enabled || !item.visible) return false;
    if (item.text === text && item.click) {
      item.click();
      return true;
    }
    return item.children.some(child => press(child, text));
  }
  property bool history: false
  property bool pairing: false
  FloatingWindow {
    visible: true
    implicitWidth: page.width + 40
    implicitHeight: page.height + 40
    color: C.Color.popups.background
    Rectangle {
      width: page.width + 40
      height: page.height + 40
      border.color: C.Color.popups.border
      border.width: 2
      color: C.Color.popups.background
      Dashboard {
        id: page
        host: mock
        width: preferredWidth
        height: implicitHeight
        x: 20
        y: 20
      }
    }
    TestCase { id: hands; when: false }
    Timer {
      id: timer
      interval: 420
      running: true
      onTriggered: {
        if (mock.idx === 4 && mock.dualLink) {
          if (mock.speedActive) throw Error("Speed test survived navigation");
          mock.quick = false;
          mock.dualLink = false;
          mock.idx++;
          mock.quick = true;
          timer.restart();
          return;
        }
        if (mock.idx >= 8 && !page.details) {
          if (!mock.press(page, strings.t(mock.kind + "More")) || !page.details)
            throw Error("Management tab did not switch: " + mock.kind);
          timer.restart();
          return;
        }
        if (mock.idx === 1 && !mock.pairing) {
          mock.pairing = mock.press(page, strings.t("scan"));
          if (!mock.pairing) throw Error("Missing discovery action");
          timer.restart();
          return;
        }
        if (mock.idx === 7 && !mock.history) {
          mock.history = mock.press(page, strings.t("tokens"));
          if (!mock.history) throw Error("Missing token tab");
          timer.restart();
          return;
        }
        page.parent.grabToImage(result => {
          result.saveToFile(Quickshell.env("SHOTS") + "/" + mock.shot + ".png");
          if (mock.idx === 4) {
            mock.dualLink = true;
            if (!mock.press(page, "Wi-Fi") || !mock.hasText(page, "73%"))
              throw Error("Secondary Wi-Fi strength missing");
            if (!mock.press(page, strings.t("speed")) || !mock.speedActive || !mock.press(page, strings.t("networkMore")))
              throw Error("Network tool controls unavailable");
            timer.restart();
            return;
          }
          if (mock.shot === "layout") mock.arrangement();
          if (mock.idx === 7) {
            if (!mock.press(page, "12/12") || !mock.press(page, strings.t("exact")))
              throw Error("Token controls unavailable");
          }
          if (mock.idx === 12) Qt.quit();
          else {
            mock.quick = false;
            mock.idx++;
            mock.quick = true;
            timer.restart();
          }
        });
      }
    }
  }
}
