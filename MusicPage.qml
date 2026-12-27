import QtQuick
import QtQuick.Layouts
import qs.Commons

Column {
  id: player
  required property var page
  readonly property var relay: page.relay
  readonly property var service: page.host.media
  readonly property var p: service?.activePlayer || null
  spacing: Style.space(12)
  function t(key) { return page.t(key); }
  function time(sec) {
    const n = Math.max(Math.floor(sec || 0), 0);
    return Math.floor(n / 60) + ":" + String(n % 60).padStart(2, "0");
  }
  Timer {
    interval: 500
    repeat: true
    running: !!player.p?.isPlaying && !!player.p?.positionSupported
    onTriggered: player.p?.positionChanged()
  }
  Line {
    spacing: Style.space(16)
    Cover {
      player: player.p
      Layout.preferredWidth: Style.space(168)
      Layout.preferredHeight: Style.space(168)
    }
    ColumnLayout {
      Layout.fillWidth: true
      Layout.preferredHeight: Style.space(168)
      spacing: Style.space(4)
      Line {
        Caption {
          Layout.fillWidth: true
          text: player.p ? player.p.identity : ""
        }
        Key {
          visible: !!player.p?.canRaise
          Layout.preferredHeight: Style.space(24)
          glyph: true
          quiet: true
          text: "󰏌"
          tip: player.t("openApp")
          onClicked: {
            player.p.raise();
            page.host.close();
          }
        }
      }
      Ink {
        Layout.fillWidth: true
        text: player.p?.trackTitle || player.t("nothing")
        font.bold: true
        font.pixelSize: Style.space(20)
        wrapMode: Text.Wrap
        maximumLineCount: 2
      }
      Ink {
        Layout.fillWidth: true
        text: player.p ? player.p.trackArtist || "" : player.t("startPlayer")
        wrapMode: Text.Wrap
        maximumLineCount: 2
      }
      Ink {
        Layout.fillWidth: true
        visible: !!text
        text: player.p && player.p.trackAlbum !== player.p.trackTitle ? player.p.trackAlbum || "" : ""
        color: page.dim
        font.pixelSize: Style.font.bodySmall
      }
      Item { Layout.fillHeight: true }
      Line {
        Key {
          Layout.preferredWidth: Style.space(40)
          Layout.preferredHeight: Style.space(44)
          glyph: true
          glyphSize: 17
          text: "󰒮"
          tip: player.t("previous")
          enabled: !!player.p?.canGoPrevious
          onClicked: player.p.previous()
        }
        Key {
          Layout.fillWidth: true
          Layout.preferredHeight: Style.space(44)
          glyph: true
          glyphSize: 22
          primary: true
          text: player.p?.isPlaying ? "󰏤" : "󰐊"
          Accessible.name: player.t("play")
          enabled: !!player.p?.canTogglePlaying
          onClicked: player.p.togglePlaying()
        }
        Key {
          Layout.preferredWidth: Style.space(40)
          Layout.preferredHeight: Style.space(44)
          glyph: true
          glyphSize: 17
          text: "󰒭"
          tip: player.t("next")
          enabled: !!player.p?.canGoNext
          onClicked: player.p.next()
        }
      }
    }
  }
  Column {
    width: parent.width
    visible: seek.visible
    Rail {
      id: seek
      visible: !!player.p?.lengthSupported && !!player.p?.positionSupported && to > 0
      width: parent.width
      to: player.p?.length || 0
      enabled: !!player.p?.canSeek
      value: player.p?.position || 0
      Accessible.name: player.t("position")
      onPressedChanged: if (!pressed && player.p?.canSeek) player.p.position = value
      onMoved: if (!pressed && player.p?.canSeek) player.p.position = value
    }
    Line {
      Ink { text: player.time(seek.value); font.pixelSize: Style.font.bodySmall }
      Item { Layout.fillWidth: true }
      Key {
        glyph: true
        quiet: true
        text: "󰴪"
        tip: "−10 s"
        enabled: !!player.p?.canSeek
        onClicked: player.p.seek(-10)
      }
      Key {
        glyph: true
        quiet: true
        text: "󰵱"
        tip: "+10 s"
        enabled: !!player.p?.canSeek
        onClicked: player.p.seek(10)
      }
      Item { Layout.fillWidth: true }
      Ink { text: "−" + player.time(seek.to - seek.value); color: page.dim; font.pixelSize: Style.font.bodySmall }
    }
  }
  Line {
    visible: !!player.p && (!!player.p.volumeSupported || !!player.p.shuffleSupported || !!player.p.loopSupported)
    Key {
      property real previous: .5
      visible: !!player.p?.volumeSupported
      glyph: true
      text: player.p?.volume ? "󰕾" : "󰖁"
      selected: !player.p?.volume
      tip: player.t(player.p?.volume ? "mute" : "unmute")
      onClicked: {
        if (player.p.volume) {
          previous = player.p.volume;
          player.p.volume = 0;
        } else {
          player.p.volume = previous;
        }
      }
    }
    Rail {
      visible: !!player.p?.volumeSupported
      Layout.fillWidth: true
      value: (player.p?.volume || 0) * 100
      Accessible.name: player.t("volume")
      onMoved: player.p.volume = value / 100
    }
    Ink {
      visible: !!player.p?.volumeSupported
      Layout.preferredWidth: Style.space(38)
      horizontalAlignment: Text.AlignRight
      text: page.pct(player.p?.volume || 0)
    }
    Item { visible: !player.p?.volumeSupported; Layout.fillWidth: true }
    Key {
      visible: !!player.p?.shuffleSupported
      glyph: true
      quiet: true
      text: "󰒝"
      tip: player.t("shuffle")
      selected: !!player.p?.shuffle
      onClicked: player.p.shuffle = !selected
    }
    Key {
      visible: !!player.p?.loopSupported
      glyph: true
      quiet: true
      selected: !!player.p?.loopState
      text: ["󰑗", "󰑘", "󰑖"][player.p?.loopState || 0]
      tip: player.t(["repeat", "track", "playlist"][player.p?.loopState || 0])
      onClicked: player.p.loopState = (player.p.loopState + 1) % 3
    }
  }
  Line {
    id: nap
    visible: !!player.p?.canPause || !!relay.pauseAt
    property double now: Date.now()
    spacing: Style.space(2)
    Timer {
      interval: 10000
      repeat: true
      running: !!relay.pauseAt
      onTriggered: nap.now = Date.now()
    }
    Ink {
      text: relay.pauseAt ? relay.sleepyPlayer?.identity || player.t("sleep") : player.t("sleep")
      Layout.fillWidth: true
      color: page.dim
    }
    Repeater {
      model: relay.pauseAt ? [] : [15, 30, 60]
      Key {
        required property int modelData
        text: page.num(modelData) + " min"
        onClicked: {
          nap.now = Date.now();
          relay.sleepAfter(player.p, modelData);
        }
      }
    }
    Key {
      visible: !!relay.pauseAt
      selected: true
      text: player.t("cancel") + " · " + page.num(Math.max(1, Math.ceil(((relay.pauseAt || 0) - nap.now) / 60000))) + " min"
      onClicked: relay.sleepAfter(null, 0)
    }
  }
  Section {
    visible: sources.count > 1
    title: player.t("sources")
  }
  Column {
    visible: sources.count > 1
    width: parent.width
    spacing: Style.space(2)
    Repeater {
      id: sources
      model: player.service?.sourcePlayers || []
      Key {
        required property var modelData
        leftAlign: true
        selected: !!player.p && player.service.playerKey(player.p) === player.service.playerKey(modelData)
        width: parent.width
        iconText: selected ? "󰄬" : "󰎆"
        text: [modelData.identity, modelData.trackTitle].filter(Boolean).join("  ·  ")
        onClicked: player.service.selectPlayer(player.service.playerKey(modelData))
      }
    }
  }
}
