import QtQuick
import Quickshell
import Quickshell.Io
import qs.plugins.bar as Stock
import qs.Commons

// Keep the host's catalogue and stored layout untouched. The bar only sees
// the substituted components in this instance's registry snapshot.
Item {
  id: host
  property var shell
  property var manifest
  property var pluginRegistry
  property var barWidgetRegistry
  property var barConfig: ({})
  readonly property var options: barConfig.relay || {}
  readonly property var keys: ["bluetooth", "audio", "media", "network", "monitor", "agents", "weather", "elsewhen"]
  readonly property var icons: ["󰂯", "󰕾", "󰎆", "󰖩", "󰍹", "󱚣", "󰖕", "󰇧"]
  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }
  function t(key) { return strings.t(key); }
  function uses(key) {
    return options[key] !== false;
  }
  function save(key, value) {
    shell.mutateShellConfig(function (c) {
      const next = Object.assign({}, c.bar.relay || {});
      if (key === "all")
        keys.forEach(id => next[id] = value);
      else
        next[key] = value;
      c.bar.relay = next;
    });
  }
  function present(key) {
    const layout = barConfig.layout || {};
    return Object.keys(layout).some(k => Array.isArray(layout[k]) && layout[k].some(e => (e.id || e) === "omarchy." + key));
  }
  readonly property var view: {
    const config = JSON.parse(JSON.stringify(barConfig));
    if (!config.layout)
      return config;
    const right = config.layout.right || [];
    if (uses("media") && !present("media"))
      right.push({
        id: "omarchy.media"
      });
    right.push({
      id: "foxems.relay"
    });
    config.layout.right = right;
    return config;
  }
  // Share one sleep timer across outputs. Bind it to the selected player,
  // so switching to another app never pauses the wrong stream.
  property var sleepyPlayer: null
  property double pauseAt: 0
  function sleepAfter(player, minutes) {
    sleepTimer.stop();
    sleepyPlayer = minutes ? player : null;
    pauseAt = minutes ? Date.now() + minutes * 60000 : 0;
    if (minutes) {
      sleepTimer.interval = minutes * 60000;
      sleepTimer.start();
    }
  }
  Timer {
    id: sleepTimer
    onTriggered: {
      if (host.sleepyPlayer?.isPlaying && host.sleepyPlayer.canPause)
        host.sleepyPlayer.pause();
      host.sleepAfter(null, 0);
    }
  }
  property var previousLayout: null
  // A mode the screen can't show would hide the button that undoes it. The
  // countdown lives here, so it outlives the popup and the changed output.
  property var trial: null
  property int trialLeft: 0
  function tryMode(name, mode, previous, scale, rects) {
    trialLeft = 15;
    trial = {name, mode, previous, scale: String(scale || 1), places: Array.from(rects, r => r.name + "=" + r.x + "x" + r.y)};
  }
  function endTrial(keep) {
    const last = trial;
    trial = null;
    if (!last || keep)
      return;
    restoring = true;
    // Its own session, so unloading Relay can't stop it halfway.
    restore.command = ["setsid", "--fork", "--wait", ...revertCommand(last)];
    restore.running = true;
  }
  function revertCommand(last) {
    return ["bash", "-c", 'omarchy-hyprland-monitor-resolution --monitor "$1" "$2"; omarchy-hyprland-monitor-scaling --monitor "$1" "$3"; omarchy-hyprland-monitor-layout "${@:4}"', "relay", last.name, last.previous, last.scale, ...last.places];
  }
  // Open panels re-read the screens on restored. Until they have, a new
  // choice would remember the rejected mode as the one to go back to.
  property bool restoring: false
  signal restored()
  Process {
    id: restore
    onExited: {
      host.restored();
      restoredTimer.restart();
    }
  }
  Timer { id: restoredTimer; interval: 700; onTriggered: host.restoring = false }
  Component.onDestruction: if (trial) Quickshell.execDetached(revertCommand(trial))
  Timer {
    interval: 1000
    repeat: true
    running: !!host.trial
    onTriggered: if (--host.trialLeft <= 0) host.endTrial(false)
  }
  property var identified: []
  function identify(displays) {
    identified = displays;
    identifyTimer.restart();
  }
  Timer { id: identifyTimer; interval: 3000; onTriggered: host.identified = [] }
  Variants {
    model: host.identified.length ? Quickshell.screens : []
    Identify { displays: host.identified }
  }
  Component {
    id: replacement
    Slot {
      relay: host
    }
  }
  QtObject {
    id: catalog
    readonly property var widgets: {
      // The initial shell snapshot can be a Qt map. Look entries up by ID
      // directly, including entries that aren't enumerable at injection.
      const source = host.barWidgetRegistry?.widgets || {};
      const result = {};
      const layout = host.barConfig.layout || {};
      for (const section of Object.keys(layout)) {
        const entries = layout[section];
        if (!Array.isArray(entries))
          continue;
        for (const entry of entries) {
          const id = entry?.id || entry;
          if (source[id])
            result[id] = source[id];
        }
      }
      for (const key of host.keys) {
        const name = "omarchy." + key;
        if (host.uses(key))
          result[name] = {
            component: replacement,
            metadata: {
              firstParty: false
            }
          };
      }
      result["foxems.relay"] = {
        component: replacement,
        metadata: {
          firstParty: false
        }
      };
      return result;
    }
    function metadataFor(id) {
      return widgets[id]?.metadata || null;
    }
  }
  // The host creates bar plugins asynchronously and injects the registry,
  // then the layout. Construct the stock widget pool only after both exist.
  // Switching bars can hand the new instance an incomplete detached
  // catalogue. Ask the shell to republish it once, without rewriting the
  // layout or cycling the background. Never poll or reload the shell.
  Timer {
    id: verifyMount
    interval: 120
    onTriggered: {
      if (!host.stock || !host.barWidgetRegistry)
        return;
      const slots = host.debugBarGeometry();
      const other = slots.filter(w => w.id !== "foxems.relay" && !host.keys.some(k => host.uses(k) && w.id === "omarchy." + k));
      if (other.length && !other.some(w => w.itemWidth > 0 && w.itemVisible)) {
        console.log("Relay: requesting initial widget registry refresh");
        Quickshell.execDetached(["omarchy-shell", "shell", "rescanPlugins"]);
      }
    }
  }
  Loader {
    id: mount
    onLoaded: verifyMount.start()
    active: !!host.shell && !!host.barWidgetRegistry && !!host.barConfig.layout
    sourceComponent: Stock.Bar {
      id: surfaceBar
      // Native discovery hands scan ownership between actual panel instances
      // on different outputs. An overview must never inherit an active scan.
      function moduleWidgets(pluginId) {
        const items = [];
        for (const widget of widgetHosts) {
          if (!widget || widget.moduleName !== pluginId || !widget.activeItem)
            continue;
          const item = widget.activeItem;
          if (item instanceof Slot) {
            if (item.backend)
              items.push(item.backend);
          } else
            items.push(item);
        }
        return items;
      }
      barConfig: host.view
      barWidgetRegistry: catalog
      shell: host.shell || null
      manifest: host.manifest || null
      pluginRegistry: host.pluginRegistry || null
    }
  }
  readonly property var stock: mount.item
  // Forward the shell's bar entry points, including focused-output routing.
  readonly property var surface: stock
  readonly property var activePopout: stock ? stock.activePopout : null
  readonly property var barSize: stock ? stock.barSize : Style.bar.sizeHorizontal
  readonly property var barHidden: stock ? stock.barHidden : false
  readonly property var screenBarSizes: stock ? stock.screenBarSizes : ({})
  readonly property var fontFamily: stock ? stock.fontFamily : Style.font.family
  readonly property var position: stock ? stock.position : "top"
  function barSizeFor(name) {
    return stock ? stock.barSizeFor(name) : barSize;
  }
  function summonBarWidget(id) {
    return !!stock && stock.summonBarWidget(id);
  }
  function hideBarWidget(id) {
    return !!stock && stock.hideBarWidget(id);
  }
  function isBarWidgetOpen(id) {
    return !!stock && stock.isBarWidgetOpen(id);
  }
  function panelWidgetIdAt(section, index) {
    return stock ? stock.panelWidgetIdAt(section, index) : "";
  }
  function drawn() {
    return !!stock && stock.drawn();
  }
  function cycleBackground() {
    if (stock)
      stock.cycleBackground();
  }
  function debugBarGeometry() {
    return stock ? stock.debugBarGeometry() : [];
  }
  function widgetSpans() {
    return stock ? stock.widgetSpans() : "";
  }
}
