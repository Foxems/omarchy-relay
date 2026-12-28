import QtQuick
import Quickshell
import "plugin"
import qs.plugins.panels.network as Native

ShellRoot {
  id: app
  property bool sessionLocked: false
  Component {
    id: original
    Native.Panel {}
  }
  Component {
    id: fixture
    Item {
      implicitWidth: 24
      implicitHeight: 24
    }
  }
  // Simulate a detached registry that initially lacks all stock widgets.
  property bool ready: Quickshell.env("LATE") !== "1"
  Timer {
    running: !app.ready && loader.status === Loader.Ready
    interval: 270
    onTriggered: app.ready = true
  }
  property var widgets: !ready ? ({}) : ({
      "omarchy.fixture": {
        component: fixture,
        metadata: {
          firstParty: true
        }
      },
      "omarchy.network": {
        component: original,
        metadata: {
          firstParty: true
        }
      }
    })
  function pluginShellForBarEntry(key, id) {
    return app;
  }
  function firstPartyServiceFor(id) {
    return null;
  }
  function updateEntryInline(id, settings) {
    mutateShellConfig(c => c.bar.layout.centerEnd = c.bar.layout.centerEnd.map(e => e.id === id ? Object.assign({}, settings, {id}) : e));
    return true;
  }
  function mutateShellConfig(cb) {
    const next = {
      bar: JSON.parse(JSON.stringify(bar.barConfig))
    };
    cb(next);
    bar.barConfig = next.bar;
  }
  readonly property var bar: loader.item
  Loader {
    id: loader
    source: "plugin/Relay.qml"
    asynchronous: true
    onLoaded: {
      item.shell = app;
      item.barWidgetRegistry = app;
      item.barConfig = {
        background: Quickshell.env("LOOK") || "opaque",
        position: "top",
        layout: {
          left: [
            {
              id: "omarchy.fixture"
            }
          ],
          centerEnd: [
            {id: "omarchy.elsewhen", hour24: true, cities: [
              {name: "Tokyo", zone: "Asia/Tokyo", lat: 35.68, lon: 139.69}, {name: "Dubai", zone: "Asia/Dubai", lat: 25.2, lon: 55.27}]},
            {id: "omarchy.weather"}
          ],
          right: ["omarchy.bluetooth", "omarchy.agents", "omarchy.monitor", "omarchy.network", "omarchy.audio"].map(id => ({
                id
              }))
        }
      };
      (Quickshell.env("REVERT") === "1" ? revert : checks).start();
    }
  }
  function find(item, text) {
    if (item.visible && item.text === text && item.click) return item;
    for (const child of item.children) {
      const found = find(child, text);
      if (found) return found;
    }
    return null;
  }
  function lever(item, label) {
    if (item.visible && item.label === label && item.toggled) return item;
    for (const child of item.children) {
      const found = lever(child, label);
      if (found) return found;
    }
    return null;
  }
  function chooser(item, key) {
    if (item.objectName === "choice-" + key) return item;
    for (const child of item.children) {
      const found = chooser(child, key);
      if (found) return found;
    }
    return null;
  }
  function rateShown() {
    const rates = ["60", "120", "180"].filter(r => find(slotOf("omarchy.monitor").dashboard, r)?.selected);
    return rates.join();
  }
  function slotOf(id) { return bar.surface.findPanelWidget(id); }
  property int beat: 0
  // Reject a mode and the panel must show the old one well before its poll.
  Timer {
    id: revert
    repeat: true
    interval: 1200
    onTriggered: {
      const slot = slotOf("omarchy.monitor");
      if (app.beat === 0) slot.toggle();
      if (app.beat === 1) {
        if (app.rateShown() !== "180") console.warn("Initial rate:", app.rateShown());
        app.find(slot.dashboard, "120").click();
      }
      if (app.beat === 2) {
        if (app.rateShown() !== "120" || !bar.trial) console.warn("Trial rate:", app.rateShown());
        app.find(slot.dashboard, "Revert").click();
        if (!bar.restoring) console.warn("Unlocked while restoring");
      }
      if (app.beat === 3) {
        if (app.rateShown() !== "180" || bar.restoring) console.warn("Rate after revert:", app.rateShown());
        app.find(slot.dashboard, "120").click();
        if (bar.trial?.previous !== "2560x1440@180.08") console.warn("Wrong previous mode:", bar.trial?.previous);
        console.log("final");
        Qt.quit();
      }
      app.beat++;
    }
  }
  property int step: 0
  Timer {
    id: checks
    repeat: true
    interval: 420
    onTriggered: {
      const ids = ["foxems.relay", "omarchy.media", "omarchy.network", "omarchy.bluetooth", "omarchy.monitor", "omarchy.agents", "omarchy.audio", "omarchy.weather", "omarchy.elsewhen"];
      if (app.step === 0) {
        const geometry = bar.debugBarGeometry();
        console.log("geometry", JSON.stringify(geometry));
        if (["omarchy.fixture", ...ids].some(id => !geometry.some(w => w.id === id && w.visible))) {
          console.warn("Missing initial widgets");
          Qt.quit();
          return;
        }
      }
      if (app.step > 0 && app.step <= ids.length) {
        const last = ids[app.step - 1];
        if (!bar.isBarWidgetOpen(last))
          console.warn("Not open:", last);
        const slot = bar.surface.findPanelWidget(last);
        if (last === "foxems.relay" && app.visit < 2) {
          if (app.visit === 0) slot.visit("bluetooth");
          else {
            if (slot.dashboard.kind !== "bluetooth" || !slot.dashboard.api || !app.find(slot.dashboard, slot.dashboard.t("bluetoothMore")))
              console.warn("Bluetooth didn't open inside Home");
            slot.dashboard.back();
            if (slot.dashboard.kind !== "relay" || !slot.quick) console.warn("Back didn't return to Home");
            if (app.find(slot.dashboard, slot.dashboard.t("overview"))) console.warn("Bluetooth's tabs stayed on Home");
          }
          app.visit++;
          return;
        }
        if (hasPages(last) && slot.backend && !slot.dashboard?.details && !app.checking) {
          app.checking = true;
          slot.dashboard.details = true;
          return;
        }
        if (hasPages(last) && slot.backend && (!slot.dashboard?.details || slot.backend.opened || !slot.quick))
          console.warn("Escaped Relay:", last);
        app.checking = false;
        bar.hideBarWidget(last);
        if (slot.dashboard && !slot.dashboard.held) console.warn("Content gone before the panel faded:", last);
      }
      if (app.step < ids.length) {
        const id = ids[app.step];
        const target = bar.surface.findPanelWidget(id);
        const button = bar.surface.clickTargets.find(b => b.visible && b.mapToItem(target, 0, 0).x === 0 && b.width === target.width);
        if (!button)
          console.warn("Missing button", id);
        else
          button.triggerPress(Qt.LeftButton);
        if (target.backend && !bar.surface.moduleWidgets(id).includes(target.backend))
          console.warn("Missing native panel", id);
        if (!target.quick)
          console.warn("Wrong popup", id);
      }
      if (app.step === 2) {
        bar.tryMode("HEADLESS-1", "1280x720", "1920x1080@60.00", 1.25, [{name: "HEADLESS-1", x: 0, y: 0}, {name: "DP-9", x: 1536, y: 144}]);
        bar.trialLeft = 1;
        bar.identify([{name: "HEADLESS-1", title: "Studio Display"}]);
      }
      if (app.step === 9) {
        if (!Object.values(bar.traffic.history).some(i => i.points.length > 1)) console.warn("No traffic history");
        const sky = slotOf("omarchy.weather"), world = slotOf("omarchy.elsewhen");
        if (!sky.sideLabel.startsWith("8°"))
          console.warn("Bar temperature:", sky.sideLabel);
        if (!sky.hint.includes("Prague") || !world.hint.includes("Tokyo"))
          console.warn("Bar hints:", sky.hint, world.hint);
        bar.save("clockPin", "Tokyo|Asia/Tokyo");
        if (!/^\d\d:\d\d$/.test(world.sideLabel)) console.warn("Pinned city:", world.sideLabel);
        bar.save("clockTime", false);
        if (world.sideLabel || world.pinned) console.warn("Time still in the bar:", world.sideLabel);
        bar.save("clockTime", true);
        if (!world.sideLabel) console.warn("Time didn't come back");
        sky.backend.saveUnit("imperial");
        world.backend.setZones(world.backend.zones.slice().reverse());
      }
      if (app.step === 10) {
        const sky = slotOf("omarchy.weather"), world = slotOf("omarchy.elsewhen");
        if (!sky.backend.forecast?.hours.length) console.warn("Forecast didn't load");
        if (!sky.sideLabel.includes("18:00")) console.warn("Coming rain not in the bar:", sky.sideLabel);
        if (sky.dashboard.held || sky.dashboard.details) console.warn("Closed panel kept its content");
        if (!sky.sideLabel.startsWith("46°")) console.warn("Units not saved:", sky.sideLabel);
        if (bar.barConfig.layout.centerEnd[0].cities[0].name !== "Dubai" || world.backend.zones[0].label !== "Dubai")
          console.warn("City order not saved");
      }
      if (app.step === 9) {
        if (bar.trial)
          console.warn("Unconfirmed mode was kept");
        bar.save("network", false);
      }
      if (app.step === 10) {
        if (bar.uses("network") || bar.surface.findPanelWidget("omarchy.network") instanceof Slot)
          console.warn("toggle failed");
        bar.save("all", true);
        slotOf("foxems.relay").open();
      }
      if (app.step === 11) slotOf("foxems.relay").dashboard.details = true;
      if (app.step === 12) {
        // Turning Relay off asks first, then closes the panel and goes.
        const slot = slotOf("foxems.relay"), page = slot.dashboard, off = page.t("turnOff");
        if (find(page, off)) console.warn("Turning off didn't ask");
        lever(page, "Relay").toggled();
        find(page, page.t("cancel")).click();
        if (find(page, off)) console.warn("Cancel didn't stay on");
        lever(page, "Relay").toggled();
        find(page, off).click();
        if (slot.quick) console.warn("Panel stayed open after turning off");
        // Off takes a panel out of the bar and Home, with Settings still open.
        slot.open();
        page.details = true;
        for (const key of ["elsewhen", "audio", "bluetooth"]) chooser(page, key).picked(2);
      }
      if (app.step === 13) {
        const slot = slotOf("foxems.relay"), left = bar.debugBarGeometry().map(w => w.id);
        if (["elsewhen", "audio", "bluetooth"].some(k => left.includes("omarchy." + k))) console.warn("Still in the bar:", left.join());
        if (!left.includes("omarchy.weather") || !left.includes("omarchy.media")) console.warn("Others went too:", left.join());
        if (bar.opens("bluetooth", slot) || bar.backendOf("audio", slot)) console.warn("Still on Home");
        if (!slot.quick || chooser(slot.dashboard, "audio").current !== 2) console.warn("Settings closed on the way");
        const kept = bar.barConfig.layout;
        if (kept.centerEnd[0].cities.length !== 2 || !kept.right.some(e => e.id === "omarchy.audio")) console.warn("Stored layout changed");
        chooser(slot.dashboard, "elsewhen").picked(0);
        chooser(slot.dashboard, "audio").picked(1);
      }
      if (app.step === 14) {
        const world = slotOf("omarchy.elsewhen");
        if (world?.backend?.zones.length !== 2) console.warn("World clock didn't come back with its cities");
        if (bar.debugBarGeometry().some(w => w.id === "omarchy.bluetooth")) console.warn("Bluetooth came back unasked");
      }
      if (app.step === 14) {
        console.log("final", JSON.stringify(bar.debugBarGeometry()));
        Qt.quit();
      }
      app.step++;
    }
  }
  property int visit: 0
  function hasPages(id) { return id !== "foxems.relay"; }
  property bool checking: false
}
