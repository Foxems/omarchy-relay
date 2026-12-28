import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Networking
import qs.Commons
import qs.Commons as C
import "Forecast.js" as Forecast
import "Quota.js" as Quota
import "Words.js" as Words

// What you reach for many times a day. Everything opens its full panel.
Stack {
  id: home
  readonly property var relay: page.relay
  readonly property var slot: page.host
  readonly property var sound: relay.backendOf("audio", slot)
  readonly property var screens: relay.backendOf("monitor", slot)
  readonly property var air: relay.backendOf("weather", slot)
  readonly property var net: relay.backendOf("network", slot)
  readonly property var radio: relay.backendOf("bluetooth", slot)
  readonly property var player: relay.gone("media") ? null : slot.media?.activePlayer || null
  readonly property var night: relay.service("omarchy.nightlight")
  readonly property var quiet: relay.service("omarchy.notifications")
  readonly property var awake: relay.service("omarchy.idle")
  readonly property var limits: Quota.rows(relay.backendOf("agents", slot)?.providers, relay.now).slice(0, 3)
  readonly property var now: new Date(relay.now)
  spacing: Style.space(12)
  function t(key) { return page.t(key); }
  function show(key) { relay.openPanel(key, slot); }
  Component.onCompleted: {
    screens?.refresh?.();
    air?.loadForecast?.(false);
  }

  component Switch: Plate {
    id: tile
    property string glyph
    property string title
    property string status
    property string panel
    readonly property bool leads: !!panel && relay.opens(panel, home.slot)
    signal flipped()
    Layout.fillWidth: true
    Layout.preferredWidth: 1
    Layout.preferredHeight: Style.space(50)
    filled: true
    text: title
    Accessible.role: Accessible.CheckBox
    Accessible.checked: selected
    onClicked: flipped()
    contentItem: RowLayout {
      spacing: Style.space(8)
      Symbol { text: tile.glyph; color: tile.selected ? page.accent : page.dim }
      Column {
        Layout.fillWidth: true
        Ink { width: parent.width; text: tile.title }
        Detail { text: tile.status }
      }
      Key {
        visible: tile.leads
        Layout.preferredWidth: Style.space(26)
        glyph: true
        quiet: true
        glyphSize: 12
        text: C.I18n.rightToLeft ? "󰅁" : "󰅂"
        lean: C.I18n.rightToLeft ? -2 : 2
        tip: home.t("openPanel").arg(tile.title)
        onClicked: home.show(tile.panel)
      }
    }
  }
  component Level: Line {
    id: level
    property string glyph
    property string tip
    property bool muted: false
    property real share
    signal pressed()
    signal picked(real value)
    Key { glyph: true; text: level.glyph; tip: level.tip; selected: level.muted; onClicked: level.pressed() }
    Rail {
      Layout.fillWidth: true
      from: 1
      value: level.share
      opacity: level.muted ? .4 : 1
      Accessible.name: level.tip
      onMoved: level.picked(value)
    }
    Ink { Layout.preferredWidth: Style.space(38); horizontalAlignment: Text.AlignRight; text: page.num(Math.round(level.share)) + "%" }
  }

  Line {
    spacing: Style.space(4)
    Plate {
      Layout.fillWidth: true
      Layout.leftMargin: -padding
      enabled: !!relay.panelOf("elsewhen", home.slot)
      text: home.t("elsewhen")
      onClicked: home.show("elsewhen")
      contentItem: Column {
        Ink {
          text: relay.clockOf(home.now.getHours(), home.now.getMinutes())
          font.pixelSize: Style.space(34)
          font.bold: true
        }
        Detail {
          text: home.now.toLocaleDateString(Qt.locale(C.I18n.formatLocale), home.t("dateLong"))
          font.pixelSize: Style.font.body
        }
      }
    }
    Plate {
      id: sky
      readonly property var hour: relay.sky.hours[0] || null
      readonly property var code: hour?.code ?? home.air?.current?.openMeteoWeatherCode
      readonly property bool dark: hour ? hour.night : Number(home.air?.current?.isDay ?? 1) === 0
      visible: !!home.air?.reportTempNum
      Layout.rightMargin: -padding
      text: home.t("weather")
      onClicked: home.show("weather")
      contentItem: Column {
        Row {
          anchors.right: parent.right
          spacing: Style.space(8)
          Ink {
            height: degrees.height
            text: Forecast.icon(sky.code, sky.dark)
            color: page.skyTone(sky.code, sky.dark)
            font.pixelSize: Style.space(28)
          }
          Ink { id: degrees; text: (home.air?.reportTempNum ?? "") + "°"; font.pixelSize: Style.space(34); font.bold: true }
        }
        Ink {
          anchors.right: parent.right
          text: relay.sky.soon ? page.t("soon." + relay.sky.soon.state).arg(relay.hourOf(relay.sky.soon.time)) : page.t("sky." + Forecast.kind(sky.code))
          color: relay.sky.soon ? page.ink : page.dim
        }
      }
    }
  }
  GridLayout {
    width: parent.width
    columns: 2
    columnSpacing: Style.space(8)
    rowSpacing: Style.space(8)
    Switch {
      readonly property bool on: Networking.wifiEnabled
      visible: !!home.net?.wifiDevice
      glyph: on ? "󰖩" : "󰖪"
      title: "Wi-Fi"
      selected: on
      panel: "network"
      status: !on ? home.t("off") : relay.options.hideName ? home.t(home.net?.connectedWifiNetwork ? "online" : "on") : home.net?.connectedWifiNetwork?.name || home.t("on")
      onFlipped: home.net.toggleNetwork()
    }
    Switch {
      readonly property bool wired: home.net?.kind === "ethernet"
      visible: !!home.net && !home.net.wifiDevice
      glyph: "󰈀"
      title: home.t("network")
      selected: wired
      panel: "network"
      status: home.t(wired ? "online" : "offline")
      onFlipped: home.show("network")
    }
    Switch {
      readonly property var adapter: relay.gone("bluetooth") ? null : home.radio?.adapter ?? Bluetooth.defaultAdapter
      readonly property var linked: home.radio?.connectedDevices ?? Bluetooth.devices.values.filter(d => d.connected)
      visible: !!adapter
      glyph: selected ? "󰂯" : "󰂲"
      title: "Bluetooth"
      selected: !!adapter?.enabled
      panel: "bluetooth"
      status: !selected ? home.t("off") : linked.length === 1 ? linked[0].name || home.t("online") : linked.length ? home.t("connected").arg(page.num(linked.length)) : home.t("on")
      onFlipped: Quickshell.execDetached(["omarchy-bluetooth", selected ? "off" : "on"])
    }
    Switch {
      visible: !!home.night
      glyph: "󰖔"
      title: home.t("nightLight")
      selected: !!home.night?.enabled
      status: home.t(selected ? "on" : "off")
      onFlipped: home.night.setNightlight(!selected)
    }
    Switch {
      visible: !!home.quiet
      glyph: selected ? "󰂛" : "󰂚"
      title: home.t("doNotDisturb")
      selected: !!home.quiet?.doNotDisturb
      status: home.t(selected ? "on" : "off")
      onFlipped: home.quiet.setDoNotDisturb(!selected)
    }
    Switch {
      visible: !!home.sound?.hasInput
      glyph: selected ? "󰍬" : "󰍭"
      title: home.t("input")
      selected: !home.sound?.inputMuted
      status: home.t(selected ? "on" : "muted")
      onFlipped: home.sound.toggleInputMute()
    }
    Switch {
      visible: !!home.awake
      glyph: "󰅶"
      title: home.t("stayAwake")
      selected: !!home.awake?.stayAwake
      status: home.t(selected ? "on" : "off")
      onFlipped: home.awake.setIdleEnabled(selected)
    }
  }
  Column {
    width: parent.width
    visible: volume.visible || light.visible
    Level {
      id: volume
      visible: !!home.sound?.hasOutput
      glyph: muted ? "󰖁" : "󰕾"
      tip: home.t(muted ? "unmute" : "mute")
      muted: !!home.sound?.outputMuted
      share: (home.sound?.outputVolume || 0) * 100
      onPressed: home.sound.toggleOutputMute()
      onPicked: value => home.sound.setOutputVolume(value / 100)
    }
    Level {
      id: light
      visible: (home.screens?.currentBrightness ?? -1) >= 0
      glyph: "󰃠"
      tip: home.t("brightness")
      share: home.screens?.currentBrightness ?? 0
      onPressed: home.show("monitor")
      onPicked: value => home.screens.setDisplayBrightness(home.screens.current.name, value)
    }
  }
  Plate {
    visible: !!home.player?.trackTitle
    width: parent.width
    filled: true
    text: home.t("media")
    onClicked: home.show("media")
    contentItem: RowLayout {
      spacing: Style.space(10)
      Cover { player: home.player; Layout.preferredWidth: Style.space(48); Layout.preferredHeight: Style.space(48) }
      Column {
        Layout.fillWidth: true
        spacing: Style.space(2)
        Ink { width: parent.width; text: home.player?.trackTitle || ""; font.bold: true }
        Detail { text: home.player?.trackArtist || home.player?.identity || "" }
      }
      Key { glyph: true; text: "󰒮"; lean: -2; tip: home.t("previous"); visible: !!home.player?.canGoPrevious; onClicked: home.player.previous() }
      Key {
        Layout.preferredWidth: Style.space(38)
        Layout.preferredHeight: Style.space(38)
        glyph: true
        primary: true
        glyphSize: 18
        text: home.player?.isPlaying ? "󰏤" : "󰐊"
        Accessible.name: home.t("play")
        enabled: !!home.player?.canTogglePlaying
        onClicked: home.player.togglePlaying()
      }
      Key { glyph: true; text: "󰒭"; lean: 2; tip: home.t("next"); visible: !!home.player?.canGoNext; onClicked: home.player.next() }
    }
  }
  Plate {
    visible: home.limits.length > 0
    width: parent.width
    filled: true
    text: home.t("agents")
    onClicked: home.show("agents")
    contentItem: Column {
      spacing: Style.space(4)
      Repeater {
        model: home.limits
        Line {
          id: limit
          required property var modelData
          readonly property bool low: modelData.used >= .9
          height: Style.space(20)
          Ink { Layout.preferredWidth: Style.space(84); text: limit.modelData.name }
          Ink { Layout.preferredWidth: Style.space(92); text: Words.plain(limit.modelData.title); color: page.dim; font.pixelSize: Style.font.bodySmall }
          Meter { Layout.fillWidth: true; fraction: 1 - limit.modelData.used; tone: limit.low ? page.warning : page.accent }
          Ink {
            Layout.preferredWidth: Style.space(74)
            horizontalAlignment: Text.AlignRight
            text: home.t("leftShare").arg(page.pct(Math.max(0, 1 - limit.modelData.used)))
            color: limit.low ? page.warning : page.ink
            font.pixelSize: Style.font.bodySmall
          }
        }
      }
    }
  }
}
