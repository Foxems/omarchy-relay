import QtQuick
import Quickshell
import qs.Ui
import qs.Commons
import qs.Commons as C
import qs.plugins.panels.network as Network
import qs.plugins.panels.monitor as Monitor
import qs.plugins.panels.bluetooth as Bluetooth
import qs.plugins.agents as Agents
import qs.plugins.panels.audio as Audio
import qs.plugins.panels.speedtest as Speed
import qs.plugins.panels.wifiqr as Share
import qs.plugins.panels.weather as Weather
import qs.plugins.panels.elsewhen as Elsewhen
import "Forecast.js" as Forecast
import "Hours.js" as Hours
import "Quota.js" as Quota
import "Words.js" as Words

BarWidget {
  id: slot
  required property var relay
  readonly property string kind: moduleName.split(".").pop()
  readonly property var backend: source.item
  readonly property var media: relay.shell?.firstPartyServiceFor("omarchy.media") || null
  readonly property var samples: null
  property bool quick: false
  property bool popoutSwitching: false
  property bool popoutSwitchClosing: false
  readonly property bool opened: quick
  readonly property var dashboard: popup.loadedContent
  readonly property Component speedBackend: Speed.Panel {
    Component.onCompleted: runSpeedTest()
    Component.onDestruction: close()
  }
  readonly property Component shareBackend: Share.Panel {
    Component.onDestruction: close()
  }
  // These keep their native data but get Relay's icon, which can carry a word.
  readonly property bool drawn: ["relay", "media", "weather", "elsewhen", "agents"].includes(kind)
  implicitWidth: drawn ? button.implicitWidth : backend?.implicitWidth ?? 0
  implicitHeight: drawn ? button.implicitHeight : backend?.implicitHeight ?? 0

  // Home can show another panel in its own popup. The guest's data outlives
  // its page a little, so nothing on it reads from a backend already gone.
  property string guest: ""
  property string showing: kind
  function visit(key) {
    parting.stop();
    guest = key;
    showing = key;
  }
  function leave() {
    if (!guest) return;
    showing = kind;
    parting.restart();
  }
  Timer { id: parting; interval: 500; onTriggered: slot.guest = "" }
  function open() {
    if (!opened)
      quick = true;
  }
  function toggle() {
    if (opened)
      close();
    else
      open();
  }
  function close() {
    quick = false;
    if (kind === "network")
      backend?.cancelPasswordPrompt();
  }
  function openDetails() {
    popup.ensureContent();
    open();
    Qt.callLater(() => { if (dashboard) dashboard.details = true; });
  }
  function closeForPopoutSwitch() {
    popoutSwitchClosing = true;
    close();
    Qt.callLater(() => popoutSwitchClosing = false);
  }
  // Keep the installed IPC, data models and bar gestures. Only Relay owns a popup.
  Loader {
    id: source
    anchors.fill: parent
    visible: !slot.drawn
    sourceComponent: ({
        weather: sky,
        elsewhen: clocks,
        bluetooth: bt,
        audio: mixer,
        network: net,
        monitor: display,
        agents: ai
      })[slot.guest || slot.kind] || null
  }
  Component {
    id: mixer
    Audio.Panel {
      bar: slot.relay.surface
      settings: slot.settings
      function open() { slot.open(); }
      function toggle() { slot.toggle(); }
      function close() {
        slot.quick = false;
        controller.hide();
      }
    }
  }
  Component {
    id: bt
    Bluetooth.Panel {
      bar: slot.relay.surface
      settings: slot.settings
      function open() {
        slot.open();
      }
      function toggle() {
        slot.toggle();
      }
      function close() {
        slot.quick = false;
        controller.hide();
      }
    }
  }
  Component {
    id: net
    Network.Panel {
      bar: slot.relay.surface
      settings: slot.settings
      function open() {
        slot.toggle();
      }
      function toggle() {
        slot.toggle();
      }
      function close() {
        slot.quick = false;
        controller.hide();
        cancelPasswordPrompt();
      }
    }
  }
  Component {
    id: display
    Monitor.Panel {
      bar: slot.relay.surface
      settings: slot.settings
      function open() {
        slot.open();
      }
      function toggle() {
        slot.toggle();
      }
      function close() {
        slot.quick = false;
        controller.hide();
      }
    }
  }
  Component {
    id: ai
    Agents.Panel {
      bar: slot.relay.surface
      settings: slot.settings
      function open() {
        slot.open();
      }
      function toggle() {
        slot.toggle();
      }
      function close() {
        slot.quick = false;
        controller.hide();
      }
    }
  }
  Component {
    id: sky
    Weather.Panel {
      id: air
      bar: slot.relay.surface
      hostWidget: slot
      anchorItem: slot
      settings: slot.settings
      // The richer forecast is shared by every monitor.
      readonly property var sky: slot.relay.sky
      readonly property var forecast: sky.report
      readonly property string forecastFor: sky.reportFor
      readonly property double forecastAt: sky.readAt
      readonly property bool forecastFailed: sky.failed
      readonly property bool loadingForecast: sky.loading
      readonly property string forecastUrl: Forecast.url(locationState.latitude ?? areaInfo?.latitude, locationState.longitude ?? areaInfo?.longitude)
      onForecastUrlChanged: {
        if (!forecastUrl) return;
        sky.agent = openMeteoUserAgent;
        sky.url = forecastUrl;
        if (slot.quick) loadForecast(false);
      }
      function loadForecast(force) { sky.load(force); }
      function saveUnit(unit) {
        const entry = Object.assign({}, slot.settings, {unit});
        if (!unit) delete entry.unit;
        slot.relay.surface.shell?.updateEntryInline("omarchy.weather", entry);
      }
      function open() { slot.open(); }
      function openFromHotkey() { slot.open(); }
      function startEditingLocation() { slot.openDetails(); }
      function toggle() { slot.toggle(); }
      function close() {
        slot.quick = false;
        controller.hide();
      }
    }
  }
  Component {
    id: clocks
    Elsewhen.Panel {
      id: world
      bar: slot.relay.surface
      settings: slot.settings
      // Saving replaces the binding above, so follow later changes by hand.
      readonly property var given: slot.settings
      onGivenChanged: settings = given
      function open() { slot.open(); }
      function toggle() { slot.toggle(); }
      function close() {
        slot.quick = false;
        controller.hide();
      }
    }
  }
  readonly property var pinned: {
    if (kind !== "elsewhen" || !backend || !relay.options.clockPin || relay.options.clockTime === false) return null;
    const at = backend.zones.findIndex(z => Hours.key(z) === relay.options.clockPin);
    return at < 0 ? null : backend.clockRows[at];
  }
  function clockText(offset) {
    const p = Hours.at(backend.nowMs, offset);
    return relay.clockOf(p.hour, p.minute);
  }
  // Only a pinned city needs a clock running behind a closed panel.
  Timer {
    id: minute
    function next() {
      if (!needed) return;
      slot.backend?.tick();
      interval = 60050 - Date.now() % 60000;
      restart();
    }
    readonly property bool needed: !!slot.pinned && !slot.quick
    // Later, since a tick changes what pinned itself is reading.
    onNeededChanged: needed ? Qt.callLater(next) : stop()
    onTriggered: {
      // A half-hourly probe follows zones that change to summer time.
      if (new Date().getMinutes() % 30 === 0) slot.backend.refresh();
      next();
    }
  }
  readonly property var weather: kind === "weather" ? backend?.current : null
  readonly property string face: {
    if (kind === "relay") return "";
    if (kind === "media") return media?.activePlayer?.isPlaying ? "󰎈" : "󰎆";
    if (kind === "elsewhen") return "󰇧";
    if (kind === "agents") return "󱚣";
    if (kind !== "weather") return "";
    const code = weather?.openMeteoWeatherCode;
    return code != null ? Forecast.icon(code, Number(weather.isDay) === 0) : backend?.label || "󰨹";
  }
  readonly property string sideLabel: {
    if (relay.surface?.vertical) return "";
    if (kind === "weather" && weather) {
      const soon = relay.on("rainBar") ? relay.sky.soon : null;
      return [relay.on("weatherTemp") ? backend.reportTempNum + "°" : "", soon ? "󰕊 " + relay.hourOf(soon.time) : ""].filter(Boolean).join("  ");
    }
    if (kind === "media") {
      if (level) return level;
      const p = media?.activePlayer;
      return p?.isPlaying && relay.on("trackTitle") ? Words.brief(p.trackTitle, 20) : "";
    }
    if (kind === "agents")
      return relay.on("agentLow") && lowest?.used >= .9 ? C.I18n.formatNumber(Math.max(0, Math.round((1 - lowest.used) * 100))) + "%" : "";
    return pinned?.ready ? clockText(pinned.offsetMinutes) : "";
  }
  readonly property var lowest: kind === "agents" ? Quota.rows(backend?.providers, relay.now)[0] || null : null
  // Turning the wheel over the note shows the player's volume for a moment.
  property string level: ""
  property real wheelRest: 0
  Timer { id: levelTimer; interval: 1200; onTriggered: slot.level = "" }
  function turn(delta) {
    const wheel = Util.wheelSteps(wheelRest, delta), p = media?.activePlayer;
    wheelRest = wheel.remainder;
    if (kind !== "media" || !wheel.steps) return;
    if (!p?.volumeSupported) {
      const sound = relay.backendOf("audio", slot);
      if (sound?.hasOutput) sound.showVolumeOsd(sound.setOutputVolume(sound.outputVolume + wheel.steps * .05));
      return;
    }
    const volume = Math.max(0, Math.min(1, p.volume + wheel.steps * .05));
    p.volume = volume;
    level = C.I18n.formatNumber(Math.round(volume * 100)) + "%";
    levelTimer.restart();
  }
  readonly property string hint: {
    if (kind === "relay") return "Relay";
    if (kind === "media") {
      const p = media?.activePlayer;
      return [p?.trackTitle, p?.trackArtist].filter(Boolean).join("  ·  ") || relay.t("nothing");
    }
    if (kind === "agents") return lowest ? [lowest.name, Words.plain(lowest.title), relay.t("leftShare").arg(C.I18n.formatNumber(Math.max(0, Math.round((1 - lowest.used) * 100))) + "%")].filter(Boolean).join("  ·  ") : relay.t("agents");
    if (kind === "weather") {
      if (!weather) return relay.t("weather");
      const code = weather.openMeteoWeatherCode;
      return [backend.reportLocation, backend.reportTempNum + " " + backend.tempUnit, code != null ? relay.t("sky." + Forecast.kind(code)) : ""].filter(Boolean).join("  ·  ");
    }
    if (kind === "elsewhen" && backend)
      return backend.clockRows.filter(r => r.ready).slice(0, 8).map(r => clockText(r.offsetMinutes) + "  " + r.label).join("\n") || relay.t("elsewhen");
    return "";
  }
  BarIconButton {
    id: button
    visible: slot.drawn
    labelText: slot.sideLabel
    slotSize: slot.kind === "weather" || slot.kind === "elsewhen" ? Style.bar.statusSlot : Style.bar.iconSlot
    // The clocks rest while closed. Catch up before the tooltip shows them.
    HoverHandler { onHoveredChanged: if (hovered && slot.kind === "elsewhen") slot.backend?.tick() }
    anchors.fill: parent
    bar: slot.relay.surface
    iconComponent: slot.kind === "relay" ? mark : null
    Component {
      id: mark
      Mark {
        ink: button.foreground
        lively: slot.opened
      }
    }
    text: slot.face
    tooltipText: slot.hint
    active: slot.kind === "agents" && !!slot.backend?.alarming
    onWheelMoved: delta => slot.turn(delta)
    onPressed: function (b) {
      const p = slot.media?.activePlayer;
      if (slot.kind === "media" && b === Qt.RightButton && p?.canTogglePlaying)
        p.togglePlaying();
      else if (slot.kind === "agents" && b === Qt.RightButton)
        slot.backend?.launchAgent();
      else if (slot.kind === "agents" && b === Qt.MiddleButton)
        slot.backend?.refreshNow();
      else if ((slot.kind === "weather" || slot.kind === "elsewhen") && b !== Qt.LeftButton)
        slot.backend?.refresh();
      else
        slot.toggle();
    }
  }
  KeyboardPanel {
    id: popup
    anchorItem: slot
    owner: slot
    bar: slot.relay.surface
    open: slot.quick
    focusTarget: popup.loadedContent
    contentWidth: popup.fittedContentWidth(dashboard?.preferredWidth ?? Style.space(440))
    contentHeight: popup.fittedContentHeight(loadedContentHeight, Style.space(790))
    content: Dashboard {
      host: slot
    }
  }
}
