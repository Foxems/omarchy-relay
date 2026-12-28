import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import qs.Commons
import qs.Commons as C
import qs.Ui
import "Forecast.js" as Forecast

FocusScope {
  id: page
  required property var host
  readonly property var api: host.backend
  readonly property var relay: host.relay
  readonly property string kind: host.showing ?? host.kind
  readonly property bool visiting: !!host.guest && kind !== host.kind
  readonly property bool live: host.quick
  readonly property color ink: C.Color.popups.text
  readonly property color dim: Qt.alpha(ink, .71)
  readonly property color accent: C.Color.accent
  readonly property color line: Qt.alpha(ink, .105)
  readonly property bool light: C.Color.popups.background.hslLightness > .55
  // Color means something here. The theme's accent marks what is on or moving,
  // amber asks for attention, and only the sky has colors of its own.
  readonly property color warning: light ? "#79600f" : "#e5bc5e"
  readonly property color sun: warning
  readonly property color rain: light ? "#255dac" : "#75aaff"
  readonly property color snow: light ? "#00717a" : "#60c5d2"
  readonly property color moon: light ? "#7644ad" : "#bd9bf3"
  property bool details: false
  readonly property bool separate: details && kind === "agents"
  readonly property bool settings: details && kind === "relay"
  readonly property int preferredWidth: Style.space(kind === "monitor" && details ? 600 : 440)
  implicitHeight: header.implicitHeight + 2 * body.spacing + 1 + scroll.contentHeight

  // What was open stays drawn until the card has faded, then lets go.
  property bool held: false
  Component.onCompleted: held = live
  onLiveChanged: {
    if (!live) {
      linger.restart();
      return;
    }
    if (linger.running) {
      linger.stop();
      held = false;
      host.leave?.();
    }
    details = false;
    held = true;
    settle.restart();
  }
  Timer {
    id: linger
    interval: Style.duration(140) + 10
    onTriggered: {
      page.held = false;
      page.details = false;
      page.host.leave?.();
    }
  }
  onDetailsChanged: {
    scroll.contentY = 0;
    page.forceActiveFocus();
    heading = details ? 1 : -1;
    if (live) turn.restart();
  }
  onKindChanged: {
    scroll.contentY = 0;
    page.forceActiveFocus();
    heading = visiting ? 1 : -1;
    if (live && held) turn.restart();
  }
  function back() {
    if (details) details = false;
    else host.leave();
  }
  ParallelAnimation {
    id: turn
    NumberAnimation { target: scroll; property: "opacity"; from: 0; to: 1; duration: Style.duration(160); easing.type: Easing.OutCubic }
    NumberAnimation { target: shift; property: "x"; from: page.heading * (page.LayoutMirroring.enabled ? -1 : 1) * Style.space(18); to: 0; duration: Style.duration(220); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut }
  }
  // A page further in comes from the side it leads to, and back from the other.
  property int heading: 1
  readonly property bool turning: turn.running
  // Opening, the page settles under the header while the card grows in.
  NumberAnimation { id: settle; target: shift; property: "y"; from: -Style.space(8); to: 0; duration: Style.duration(240); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut }

  C.Translations {
    id: strings
    directory: Qt.resolvedUrl("i18n")
  }
  function t(key) { return strings.t(key); }
  function num(v, d = 0) { return C.I18n.formatNumber(v, d); }
  function pct(v) { return num(Math.round(v * 100)) + "%"; }
  function bytes(v) {
    let n = Number(v), i = 0;
    if (!isFinite(n) || n < 0) return "—";
    while (n >= 1024 && i < 4) {
      n /= 1024;
      i++;
    }
    return num(n, n < 10 && i ? 1 : 0) + " " + ["B", "KiB", "MiB", "GiB", "TiB"][i];
  }
  function skyTone(code, night) {
    const sky = Forecast.kind(code);
    if (sky === "clear" || sky === "partly") return night ? moon : sun;
    return ({storm: moon, snow, sleet: snow, drizzle: rain, rain, pouring: rain})[sky] || dim;
  }

  Keys.onEscapePressed: {
    if (details || visiting) back();
    else if (!view.item?.back?.()) host.close();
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
  Column {
    id: body
    width: parent.width
    spacing: Style.space(10)
    Line {
      id: header
      Key {
        visible: page.settings || page.visiting
        Layout.preferredWidth: Style.space(24)
        glyph: true
        text: C.I18n.rightToLeft ? "󰁔" : "󰁍"
        lean: C.I18n.rightToLeft ? 3 : -3
        tip: page.t("back")
        onClicked: page.back()
      }
      Mark {
        visible: page.kind === "relay" && !page.settings
        lively: page.live
        Layout.preferredHeight: Style.space(18)
        Layout.preferredWidth: Style.space(18)
      }
      Symbol {
        visible: page.kind !== "relay" && !page.visiting
        text: page.kind === "network" && api?.kind === "ethernet" ? "󰈀" : relay.icons[relay.keys.indexOf(page.kind)] || ""
      }
      Ink {
        Layout.fillWidth: true
        text: page.t(page.settings ? "relayMore" : page.kind)
        font.pixelSize: Style.font.heading
        font.bold: true
      }
      Segments {
        visible: !!api && page.kind !== "relay"
        labels: [page.t(page.kind === "audio" ? "mixer" : "overview"), page.t(page.kind + "More")]
        current: page.details ? 1 : 0
        onPicked: i => page.details = i === 1
      }
      Key {
        visible: page.kind === "relay" && !page.settings
        glyph: true
        glyphSize: 16
        text: "󰒓"
        twist: 60
        tip: page.t("relayMore")
        onClicked: page.details = true
      }
      Key {
        text: "󰅖"
        glyph: true
        twist: 90
        tip: page.t("close")
        onClicked: page.host.close()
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
      interactive: contentHeight > height
      transform: Translate { id: shift }
      ScrollBar.vertical: ScrollBar {
        width: Style.space(4)
      }
      Loader {
        id: view
        visible: !page.separate
        width: parent.width
        active: page.held
        sourceComponent: ({
            relay: page.settings ? options : hub,
            audio: mixer,
            media: music,
            agents: agents,
            bluetooth: radio,
            network: network,
            monitor: monitor,
            weather: sky,
            elsewhen: clocks
          })[page.kind] || null
        onLoaded: scroll.contentY = 0
      }
      Loader {
        id: manager
        width: parent.width
        active: page.held && page.separate
        sourceComponent: accounts
      }
    }
  }
  Component { id: hub; Home { page: pageRoot } }
  Component { id: options; SettingsPage { page: pageRoot } }
  Component { id: accounts; Accounts { dashboard: pageRoot } }
  Component { id: mixer; Mixer { page: pageRoot } }
  Component { id: music; MusicPage { page: pageRoot } }
  Component { id: agents; AgentsPage { page: pageRoot } }
  Component { id: radio; BluetoothPage { page: pageRoot } }
  Component { id: network; NetworkPage { page: pageRoot } }
  Component { id: monitor; Screens { page: pageRoot } }
  Component { id: sky; WeatherPage { page: pageRoot } }
  Component { id: clocks; ClockPage { page: pageRoot } }
  readonly property var pageRoot: page
}
