import QtQuick
import Quickshell
import qs.Ui
import qs.Commons
import qs.plugins.panels.network as Network
import qs.plugins.panels.monitor as Monitor
import qs.plugins.panels.bluetooth as Bluetooth
import qs.plugins.agents as Agents

BarWidget {
  id: slot
  required property var relay
  readonly property string kind: moduleName.split(".").pop()
  readonly property var backend: source.item
  readonly property var media: relay.shell?.firstPartyServiceFor("omarchy.media") || null
  readonly property var samples: null
  readonly property int rx: 0
  readonly property int tx: 0
  property bool quick: false
  property bool popoutSwitching: false
  property bool popoutSwitchClosing: false
  readonly property bool opened: quick || !!backend?.opened
  implicitWidth: backend ? backend.implicitWidth : button.implicitWidth
  implicitHeight: backend ? backend.implicitHeight : button.implicitHeight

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
    if (backend?.opened)
      backend.close();
  }
  function closeForPopoutSwitch() {
    popoutSwitchClosing = true;
    close();
    Qt.callLater(() => popoutSwitchClosing = false);
  }
  function advanced() {
    quick = false;
    Qt.callLater(function () {
      if (backend)
        backend.controller.show();
    });
  }

  // Keep the installed panel's IPC, icon, wheel actions and native dialogs.
  // Only redirect its entry point. Advanced opens the original controller.
  Loader {
    id: source
    anchors.fill: parent
    sourceComponent: ({
        bluetooth: bt,
        network: net,
        monitor: display,
        agents: ai
      })[slot.kind] || null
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
  BarIconButton {
    id: button
    visible: slot.kind === "relay" || slot.kind === "media"
    anchors.fill: parent
    bar: slot.relay.surface
    iconComponent: slot.kind === "relay" ? mark : null
    Component {
      id: mark
      Mark {
        ink: button.foreground
      }
    }
    text: slot.kind === "relay" ? "" : (slot.media?.activePlayer?.isPlaying ? "󰎈" : "󰎆")
    tooltipText: slot.kind === "relay" ? "Relay" : "MPRIS"
    onPressed: function (b) {
      const p = slot.media?.activePlayer;
      if (slot.kind === "media" && b === Qt.RightButton && p?.canTogglePlaying)
        p.togglePlaying();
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
    contentWidth: popup.fittedContentWidth(Style.space(414))
    contentHeight: popup.fittedContentHeight(loadedContentHeight, Style.space(720))
    content: Dashboard {
      host: slot
    }
  }
}
