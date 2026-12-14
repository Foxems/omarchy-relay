import QtQuick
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
  readonly property var keys: ["bluetooth", "media", "network", "monitor", "agents"]
  readonly property var icons: ["󰂯", "󰎆", "󰖩", "󰍹", "󱚣"]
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
  Component {
    id: replacement
    Slot {
      relay: host
    }
  }
  QtObject {
    id: catalog
    readonly property var widgets: {
      const result = Object.assign({}, host.barWidgetRegistry?.widgets || {});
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
  Stock.Bar {
    id: stock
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
  // Forward the shell's bar entry points, including focused-output routing.
  readonly property alias surface: stock
  readonly property alias activePopout: stock.activePopout
  readonly property alias barSize: stock.barSize
  readonly property alias barHidden: stock.barHidden
  readonly property alias screenBarSizes: stock.screenBarSizes
  readonly property alias fontFamily: stock.fontFamily
  readonly property alias position: stock.position
  function barSizeFor(name) {
    return stock.barSizeFor(name);
  }
  function summonBarWidget(id) {
    return stock.summonBarWidget(id);
  }
  function hideBarWidget(id) {
    return stock.hideBarWidget(id);
  }
  function isBarWidgetOpen(id) {
    return stock.isBarWidgetOpen(id);
  }
  function panelWidgetIdAt(section, index) {
    return stock.panelWidgetIdAt(section, index);
  }
  function drawn() {
    return stock.drawn();
  }
  function cycleBackground() {
    stock.cycleBackground();
  }
  function debugBarGeometry() {
    return stock.debugBarGeometry();
  }
  function widgetSpans() {
    return stock.widgetSpans();
  }
}
