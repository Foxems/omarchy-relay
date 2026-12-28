import QtQuick
import QtTest
import Quickshell
import qs.Commons as C
import qs.plugins.panels.elsewhen as Elsewhen
import "plugin"
import "plugin/Forecast.js" as Forecast

ShellRoot {
  id: mock
  C.Translations { id: strings; directory: Qt.resolvedUrl("plugin/i18n") }
  property var keys: ["bluetooth", "audio", "media", "network", "monitor", "agents", "weather", "elsewhen"]
  property var icons: ["󰂯", "󰕾", "󰎆", "󰖩", "󰍹", "󱚣", "󰖕", "󰇧"]
  property var options: ({})
  function uses(k) {
    return k !== "monitor" && !gone(k);
  }
  function gone(k) { return k === "elsewhen" && shot === "settings"; }
  function present(k) {
    return true;
  }
  property var relay: mock
  function on(k) { return options[k] ?? ["appIcons", "weatherTemp", "clockTime", "rainBar", "trackTitle", "agentLow"].includes(k); }
  readonly property double now: new Date(2026, 11, 24, 17, 30).getTime()
  property bool hour24: true
  function clockOf(hour, minute) { return String(hour).padStart(2, "0") + ":" + String(minute).padStart(2, "0"); }
  function hourOf(stamp, brief) { return stamp.slice(11, brief ? 13 : 16); }
  property string opened: ""
  function openPanel(key) { opened = key; }
  function opens(key) { return true; }
  function panelOf(key) { return key === "media" ? null : mock; }
  function backendOf(key) { return key === "weather" ? air : key === "elsewhen" ? world : key === "network" ? wires : key === "media" ? null : mock; }
  property bool enabled: false
  property bool doNotDisturb: false
  property bool stayAwake: true
  function setNightlight(v) { enabled = v; }
  function setDoNotDisturb(v) { doNotDisturb = v; }
  function setIdleEnabled(v) { stayAwake = !v; }
  function service(id) { return mock; }
  readonly property var sky: ({hours: air.forecast.hours, soon: Forecast.soon(air.forecast.hours, 6)})
  function toggleOutputMute() { outputMuted = !outputMuted; }
  function setOutputVolume(v) { outputVolume = v; }
  function setDisplayBrightness(name, v) { currentBrightness = v; }
  QtObject {
    id: trafficLog
    property int watchers: 0
    readonly property int span: 60000
    readonly property var history: {
      const log = {rx: 23948270010, tx: 3516812440, time: 60000, points: samples.map((p, i) => ({time: i * 60000 / 35, down: p[0], up: p[1]}))};
      return {enp4s0: log, wlan0: log};
    }
  }
  property alias traffic: trafficLog
  property var backend: kind === "relay" || kind === "media" ? null : kind === "weather" ? air : kind === "elsewhen" ? world : kind === "network" ? wires : mock
  readonly property var wires: ({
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
      wifiNetworks: [{ssid: "Studio 5G", signal: 92, known: true}, {ssid: "Garden", signal: 71}, {ssid: "Guest", signal: 47}],
      internetPingLatency: 12,
      internetPingPacketLoss: 0
    })
  property var media: mock
  property bool quick: true
  property int idx: Number(Quickshell.env("FIRST") || 0)
  readonly property int last: Number(Quickshell.env("LAST") || shots.length - 1)
  readonly property var shots: ["home", ...keys.slice(0, 6), "tokens", "accounts", "connections", "layout", "devices", "manage",
    "weather", "location", "clock", "cities", "globe", "settings"]
  property string kind: ({home: "relay", settings: "relay", tokens: "agents", accounts: "agents", connections: "network", layout: "monitor", devices: "audio", manage: "bluetooth",
    location: "weather", clock: "elsewhen", cities: "elsewhen", globe: "elsewhen"})[shot] || shot
  property string shot: shots[idx]
  readonly property bool wantsDetails: ["accounts", "connections", "layout", "devices", "manage", "location", "cities", "settings"].includes(shot)
  function save(key, value) { options = Object.assign({}, options, {[key]: value}); }
  QtObject {
    id: air
    readonly property var raw: {
      const hour = i => "2026-12-" + (24 + Math.floor((17 + i) / 24)) + "T" + String((17 + i) % 24).padStart(2, "0") + ":00";
      const list = Array.from({length: 25}, (_, i) => i);
      return {
        current: {time: "2026-12-24T17:30", temperature_2m: 7.5, apparent_temperature: 4.8, relative_humidity_2m: 82, wind_speed_10m: 9.3,
          wind_direction_10m: 254, wind_gusts_10m: 19.4, pressure_msl: 1017.2, weather_code: 1, is_day: 0},
        hourly: {
          time: list.map(hour), temperature_2m: list.map(i => 6.4 + 2.6 * Math.cos((i - 21) / 24 * 2 * Math.PI) + (i % 5) * .15),
          precipitation_probability: list.map(i => [0, 3, 8, 24, 55, 72, 84, 78, 61, 38, 20, 9, 4, 2, 0, 0, 5, 12, 18, 10, 4, 0, 0, 0, 0][i]),
          weather_code: list.map(i => i < 3 ? 2 : i < 9 ? 61 : i < 14 ? 3 : 1), is_day: list.map(i => i > 14 && i < 24 ? 1 : 0)
        },
        daily: {
          time: [24, 25, 26, 27, 28, 29, 30].map(d => "2026-12-" + d), weather_code: [80, 61, 3, 71, 73, 2, 0],
          temperature_2m_max: [8.7, 8.3, 6.1, 2.2, .8, 3.3, 5], temperature_2m_min: [4.3, 3.6, 1.3, -2.7, -5.1, -3.8, -1.3],
          precipitation_probability_max: [84, 78, 23, 67, 74, 8, 0], uv_index_max: [.95, .7, .35, .75, 1.2, 1.1, .9],
          sunrise: Array(7).fill("2026-12-24T07:59"), sunset: Array(7).fill("2026-12-24T16:03")
        }
      };
    }
    property var forecast: Forecast.parse(JSON.stringify(raw))
    property string forecastFor: "here"
    property string forecastUrl: "here"
    property double forecastAt: new Date(2026, 11, 24, 17, 32).getTime()
    property bool forecastFailed: false
    property bool loadingForecast: false
    property var current: null
    property string label: ""
    property bool useImperial: false
    property string reportLocation: "Prague"
    property bool autoLocation: false
    property string reportTempNum: "8"
    property string reportFeels: ""
    property string openMeteoUserAgent: "test"
    property var picked: null
    property string unit: ""
    function setting(name, fallback) { return name === "unit" ? unit : fallback; }
    function saveUnit(u) { unit = u; useImperial = u === "imperial"; }
    function refresh() {}
    function loadForecast(force) {}
    function pickSuggestion(place) { picked = place; }
    function clearLocation() { autoLocation = true; }
  }
  // The real panel's data on a clock that stands still.
  Elsewhen.Panel {
    id: world
    visible: false
    settings: ({hour24: true, units: "C", offsetMode: "home", cities: [
      {name: "Prague", zone: "Europe/Prague", lat: 50.09, lon: 14.42}, {name: "Dubai", zone: "Asia/Dubai", lat: 25.2, lon: 55.27, people: ["Amira"]},
      {name: "Tokyo", zone: "Asia/Tokyo", lat: 35.68, lon: 139.69}, {name: "Los Angeles", zone: "America/Los_Angeles", lat: 34.05, lon: -118.24},
      {name: "New York", zone: "America/New_York", lat: 40.71, lon: -74.01}]})
    function tick() {
      nowMs = Date.UTC(2026, 11, 24, 16, 30);
      localOffsetMinutes = 60;
    }
  }
  function clocks() {
    const start = world.zones.map(z => z.label);
    const middle = () => world.scrubMinutes;
    // Whole hours, the shared hour, and back to now with Escape.
    press(page, "+1 h");
    expect(middle(), 30, "Next hour");
    press(page, "+1 h");
    expect(middle(), 90, "Second hour");
    if (!press(page, strings.t("best").arg("13:00–14:00").arg("4").arg("5"))) throw Error("Missing best hour");
    expect(middle(), -270, "Best hour");
    if (!hasText(page, "16:00") || !hasText(page, "21:00")) throw Error("Shifted times missing");
    page.forceActiveFocus();
    hands.keyClick(Qt.Key_Escape);
    expect([middle(), quick], [0, true], "Escape");
    page.details = true;
    // Drag the first city past the third, and bring it back up with the keyboard.
    hands.wait(60);
    const grip = named(page, "grip-" + start[0]), y = grip.height / 2;
    hands.mousePress(grip, 9, y);
    hands.mouseMove(grip, 9, y + 20);
    hands.mouseMove(grip, 9, y + 75);
    hands.mouseRelease(grip, 9, y + 75);
    expect(world.zones.map(z => z.label), [start[1], start[2], start[0], ...start.slice(3)], "Drag");
    named(page, "grip-" + start[0]).forceActiveFocus();
    hands.keyClick(Qt.Key_Up);
    expect(world.zones.map(z => z.label), [start[1], start[0], ...start.slice(2)], "Reorder");
    tipped(page, strings.t("pin")).click();
    expect(options.clockPin, "Dubai|Asia/Dubai", "Pin");
    tipped(page, strings.t("unpin")).click();
    expect([options.clockTime, options.clockPin], [false, "Dubai|Asia/Dubai"], "Unpin");
    if (tipped(page, strings.t("unpin"))) throw Error("Pin still lit");
    labelled(page, strings.t("timeInBar")).toggled();
    expect(options.clockTime, true, "Time on");
    labelled(page, strings.t("timeInBar")).toggled();
    expect(options.clockTime, false, "Time off");
    tipped(page, strings.t("setHome")).click();
    expect([world.localZone, world.homeCity], ["Europe/Prague", "Prague"], "Home moved without asking");
    if (!hasText(page, strings.t("moveClock"))) throw Error("Missing time zone warning");
    const count = world.zones.length;
    tipped(page, strings.t("remove")).click();
    expect(world.zones.length, count - 1, "Remove");
    console.log("clocks ok");
  }
  function labelled(item, label) {
    if (item.visible && item.label === label && item.toggled) return item;
    for (const child of item.children) {
      const found = labelled(child, label);
      if (found) return found;
    }
    return null;
  }
  function tipped(item, tip) {
    if (item.visible && item.enabled && item.tip === tip && item.click) return item;
    for (const child of item.children) {
      const found = tipped(child, tip);
      if (found) return found;
    }
    return null;
  }
  // Errors in a screenshot callback vanish otherwise.
  function check(part) {
    try {
      part();
    } catch (e) {
      console.warn("Error: " + shot + ": " + e.message);
      Qt.exit(1);
    }
  }
  function rail(item, label) {
    if (item.visible && item.turn && item.Accessible.name === label) return item;
    for (const child of item.children) {
      const found = rail(child, label);
      if (found) return found;
    }
    return null;
  }
  // STATES=1 also saves what only shows up under the pointer or when unfolded.
  property bool posed: false
  function states() {
    if (posed) return posed = false;
    const at = {cities: () => hands.mouseMove(named(page, "grip-Tokyo"), 120, 22), weather: () => press(page, strings.t("moreWeather")),
      settings: () => labelled(page, "Relay").toggled(), media: () => sleepAfter(activePlayer, 30),
      network: () => hands.mouseMove(page, 200, 165)}[shot];
    if (!at) return false;
    at();
    hands.wait(300);
    page.parent.grabToImage(result => {
      result.saveToFile(Quickshell.env("SHOTS") + "/" + shot + "-state.png");
      posed = true;
      timer.restart();
    });
    return true;
  }
  function hub() {
    // The wheel moves a slider and leaves its binding alone.
    const loud = rail(page, strings.t("mute"));
    loud.turn(120);
    expect(Math.round(outputVolume * 100), 47, "Wheel");
    outputVolume = .3;
    expect(Math.round(loud.value), 30, "Slider binding");
    outputVolume = .42;
    press(page, strings.t("nightLight"));
    press(page, strings.t("stayAwake"));
    expect([enabled, stayAwake], [true, false], "Switches");
    press(page, strings.t("agents"));
    expect(opened, "agents", "Open panel");
    enabled = false;
    stayAwake = true;
    console.log("home ok");
  }
  property double pauseAt: 0
  property int pauseSpan: 0
  property var sleepyPlayer: null
  function sleepAfter(player, minutes) {
    sleepyPlayer = minutes ? player : null;
    pauseSpan = minutes;
    pauseAt = minutes ? Date.now() + minutes * 60000 : 0;
  }
  function tunes() {
    press(page, "30 min");
    expect([pauseSpan, sleepyPlayer?.identity], [30, "mpv"], "Sleep timer");
    if (!hasText(page, "mpv  ·  30 min")) throw Error("Missing time left");
    press(page, strings.t("off"));
    expect(pauseAt, 0, "Timer off");
    console.log("music ok");
  }
  function skies() {
    if (!hasText(page, strings.t("outlook.rain").arg("21:00").arg("84"))) throw Error("Missing outlook");
    air.forecastUrl = "elsewhere";
    if (hasText(page, strings.t("nextWeek"))) throw Error("Old place's forecast still shown");
    air.forecastUrl = "here";
    page.details = true;
    if (!press(page, "°F") || air.unit !== "imperial") throw Error("Units");
    page.details = false;
    if (!hasText(page, "46°")) throw Error("Fahrenheit");
    air.saveUnit("");
    console.log("skies ok");
  }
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
      limits: [w("Session", .27, 3.2), w("Weekly (7-day)", .61, 64)]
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
  property bool spun: false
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
    // A failed check stops the sequence. Say where, and leave at once.
    Timer {
      interval: 4000
      running: true
      repeat: true
      property int last: -1
      onTriggered: {
        if (last === mock.idx) {
          console.warn("Error: stuck at " + mock.shot);
          Qt.exit(1);
        }
        last = mock.idx;
      }
    }
    Timer {
      id: timer
      interval: 420
      running: true
      onTriggered: {
        if (mock.idx === 4 && mock.dualLink) {
          if (mock.speedActive) throw Error("Speed test survived navigation");
          mock.quick = false;
          page.held = false;
          mock.dualLink = false;
          mock.idx++;
          mock.quick = true;
          timer.restart();
          return;
        }
        if (mock.wantsDetails && !page.details) {
          if (!(mock.kind === "relay" ? tipped(page, strings.t("relayMore")).click() ?? true : mock.press(page, strings.t(mock.kind + "More"))) || !page.details)
            throw Error("Management tab did not switch: " + mock.kind);
          timer.restart();
          return;
        }
        if (mock.shot === "globe" && !mock.spun) {
          mock.spun = mock.press(page, strings.t("globe"));
          if (!mock.spun) throw Error("Missing globe");
          timer.interval = 1500;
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
          if (Quickshell.env("STATES") && mock.states()) return;
          if (mock.idx === 4) {
            mock.dualLink = true;
            if (!mock.press(page, strings.t("networkMore")) || !mock.press(page, "Wi-Fi") || !mock.hasText(page, "73%"))
              throw Error("Secondary Wi-Fi strength missing");
            if (!mock.press(page, strings.t("speed")) || !mock.speedActive || !mock.press(page, strings.t("overview")))
              throw Error("Network tool controls unavailable");
            timer.restart();
            return;
          }
          if (mock.shot === "home") mock.check(mock.hub);
          if (mock.shot === "media") mock.check(mock.tunes);
          if (mock.shot === "layout") mock.check(mock.arrangement);
          if (mock.idx === 7) {
            if (!mock.press(page, "12/12") || !mock.press(page, strings.t("exact")))
              throw Error("Token controls unavailable");
          }
          if (mock.shot === "weather") mock.check(mock.skies);
          if (mock.shot === "globe") {
            hands.keyClick(Qt.Key_Escape);
            mock.check(mock.clocks);
          }
          if (mock.idx >= mock.last) Qt.quit();
          else {
            mock.quick = false;
            page.held = false;
            mock.idx++;
            mock.quick = true;
            timer.restart();
          }
        });
      }
    }
  }
}
