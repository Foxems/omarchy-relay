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
          right: ["omarchy.bluetooth", "omarchy.agents", "omarchy.monitor", "omarchy.network"].map(id => ({
                id
              }))
        }
      };
      checks.start();
    }
  }
  property int step: 0
  Timer {
    id: checks
    repeat: true
    interval: 420
    onTriggered: {
      const ids = ["foxems.relay", "omarchy.media", "omarchy.network", "omarchy.bluetooth", "omarchy.monitor", "omarchy.agents"];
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
        bar.hideBarWidget(last);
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
      if (app.step === 6)
        bar.save("network", false);
      if (app.step === 7) {
        if (bar.uses("network") || bar.surface.findPanelWidget("omarchy.network") instanceof Slot)
          console.warn("toggle failed");
        bar.save("all", true);
      }
      if (app.step === 8) {
        const target = bar.surface.findPanelWidget("omarchy.network");
        target.open();
        target.advanced();
      }
      if (app.step === 9) {
        const target = bar.surface.findPanelWidget("omarchy.network");
        if (!target.backend.opened || target.quick)
          console.warn("Advanced failed");
        target.close();

        console.log("final", JSON.stringify(bar.debugBarGeometry()));
        Qt.quit();
      }
      app.step++;
    }
  }
}
