import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import qs.Commons
import qs.Ui

Stack {
  id: player
  readonly property var relay: page.relay
  readonly property var service: page.host.media
  readonly property var p: service?.activePlayer || null
  spacing: Style.space(12)
  function t(key) { return page.t(key); }
  function time(sec) {
    const n = Math.max(Math.floor(sec || 0), 0), pad = v => String(v).padStart(2, "0");
    const hours = Math.floor(n / 3600), minutes = Math.floor(n / 60) % 60;
    return (hours ? hours + ":" + pad(minutes) : minutes) + ":" + pad(n % 60);
  }
  Timer {
    interval: 500
    repeat: true
    running: !!player.p?.isPlaying && !!player.p?.positionSupported
    onTriggered: player.p?.positionChanged()
  }

  // The next track's words come from the side its button points to.
  readonly property string track: p?.trackTitle || ""
  property int heading: 1
  property bool settled: false
  Component.onCompleted: settled = true
  onTrackChanged: if (settled) change.restart()
  ParallelAnimation {
    id: change
    NumberAnimation { target: words; property: "opacity"; from: 0; to: 1; duration: Style.duration(200); easing.type: Easing.OutCubic }
    NumberAnimation { target: slip; property: "x"; from: player.heading * (player.LayoutMirroring.enabled ? -1 : 1) * Style.space(14); to: 0; duration: Style.duration(240); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut }
    onFinished: player.heading = 1
  }

  Rectangle {
    id: stage
    width: parent.width
    height: Style.space(136)
    radius: Style.cornerRadius
    color: Qt.alpha(page.ink, .045)
    clip: true
    // The artwork's own light. It is blurred at a quarter of the size and drawn
    // again only when the artwork changes. Where the shell renders on the CPU
    // it simply stays away.
    Item {
      anchors.fill: parent
      visible: opacity > 0
      opacity: cover.pictured && GraphicsInfo.api !== GraphicsInfo.Software ? .34 : 0
      Behavior on opacity { NumberAnimation { duration: Style.duration(280); easing.type: Easing.OutCubic } }
      MultiEffect {
        id: glow
        width: Math.ceil(stage.width / 4)
        height: Math.ceil(stage.height / 4)
        source: cover
        autoPaddingEnabled: false
        blurEnabled: true
        blur: 1
        blurMax: 48
      }
      ShaderEffectSource {
        anchors.fill: parent
        sourceItem: glow
        hideSource: true
        smooth: true
      }
    }
    RowLayout {
      anchors.fill: parent
      spacing: Style.space(14)
      Cover {
        id: cover
        player: player.p
        // Square for an album, wider for a video's still.
        Layout.preferredWidth: Math.round(stage.height * (ratio > 1.2 ? Math.min(ratio, 1.5) : 1))
        Layout.fillHeight: true
        Behavior on Layout.preferredWidth { NumberAnimation { duration: Style.duration(240); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut } }
      }
      ColumnLayout {
        id: words
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.topMargin: Style.space(8)
        Layout.bottomMargin: Style.space(12)
        Layout.rightMargin: Style.space(8)
        spacing: Style.space(3)
        transform: Translate { id: slip }
        Line {
          Layout.preferredHeight: Style.space(24)
          Caption {
            Layout.fillWidth: true
            text: player.p ? player.p.identity : ""
          }
          Key {
            visible: !!player.p?.canRaise
            Layout.preferredHeight: Style.space(24)
            Layout.preferredWidth: Style.space(24)
            glyph: true
            quiet: true
            glyphSize: 13
            text: "󰏌"
            tip: player.t("openApp")
            onClicked: {
              player.p.raise();
              page.host.close();
            }
          }
        }
        Item { Layout.fillHeight: true }
        Ink {
          id: title
          Layout.fillWidth: true
          text: player.track || player.t("nothing")
          font.bold: true
          font.pixelSize: Style.space(17)
          wrapMode: Text.Wrap
          maximumLineCount: 2
          HoverHandler { id: over }
          Loader {
            active: over.hovered && title.truncated
            anchors.fill: parent
            sourceComponent: PanelToolTip { visible: true; text: title.text; width: Math.min(implicitWidth, Style.space(360)) }
          }
        }
        Ink {
          Layout.fillWidth: true
          visible: !!text
          text: player.p ? player.p.trackArtist || "" : player.t("startPlayer")
          wrapMode: Text.Wrap
          maximumLineCount: player.p ? 1 : 2
          color: player.p ? page.ink : page.dim
        }
        Detail {
          Layout.fillWidth: true
          visible: !!text
          text: player.p && player.p.trackAlbum !== player.p.trackTitle ? player.p.trackAlbum || "" : ""
        }
        Item { Layout.fillHeight: true }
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
      Detail { width: implicitWidth; text: player.time(seek.value); color: seek.pressed ? page.accent : page.ink }
      Item { Layout.fillWidth: true }
      Detail { width: implicitWidth; text: "−" + player.time(seek.to - seek.value) }
    }
  }

  // Play stays in the exact middle, whatever a player can or can't do.
  component Side: Key {
    anchors.verticalCenter: parent.verticalCenter
    width: Style.space(36)
    height: Style.space(36)
    glyph: true
    quiet: true
    glyphSize: 15
  }
  component Skip: Key {
    anchors.verticalCenter: parent.verticalCenter
    width: Style.space(44)
    height: Style.space(44)
    glyph: true
    glyphSize: 18
  }
  Item {
    visible: !!player.p
    width: parent.width
    height: Style.space(48)
    Row {
      anchors.left: parent.left
      height: parent.height
      spacing: Style.space(4)
      Side {
        visible: !!player.p?.shuffleSupported
        text: "󰒝"
        tip: player.t("shuffle")
        selected: !!player.p?.shuffle
        onClicked: player.p.shuffle = !selected
      }
      Side {
        visible: !!player.p?.canSeek
        text: "󰴪"
        tip: "−10 s"
        lean: -2
        onClicked: player.p.seek(-10)
      }
    }
    Row {
      anchors.horizontalCenter: parent.horizontalCenter
      height: parent.height
      spacing: Style.space(8)
      Skip {
        text: "󰒮"
        tip: player.t("previous")
        lean: -3
        enabled: !!player.p?.canGoPrevious
        onClicked: {
          player.heading = -1;
          player.p.previous();
        }
      }
      Key {
        width: Style.space(64)
        height: parent.height
        glyph: true
        glyphSize: 24
        primary: true
        text: player.p?.isPlaying ? "󰏤" : "󰐊"
        Accessible.name: player.t("play")
        enabled: !!player.p?.canTogglePlaying
        onClicked: player.p.togglePlaying()
      }
      Skip {
        text: "󰒭"
        tip: player.t("next")
        lean: 3
        enabled: !!player.p?.canGoNext
        onClicked: {
          player.heading = 1;
          player.p.next();
        }
      }
    }
    Row {
      anchors.right: parent.right
      height: parent.height
      spacing: Style.space(4)
      Side {
        visible: !!player.p?.canSeek
        text: "󰵱"
        tip: "+10 s"
        lean: 2
        onClicked: player.p.seek(10)
      }
      Side {
        visible: !!player.p?.loopSupported
        selected: !!player.p?.loopState
        text: ["󰑗", "󰑘", "󰑖"][player.p?.loopState || 0]
        tip: player.t(["repeat", "track", "playlist"][player.p?.loopState || 0])
        onClicked: player.p.loopState = (player.p.loopState + 1) % 3
      }
    }
  }

  PanelSeparator { visible: loud.visible || nap.visible }
  Line {
    id: loud
    visible: !!player.p?.volumeSupported
    Key {
      property real previous: .5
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
      Layout.fillWidth: true
      value: (player.p?.volume || 0) * 100
      Accessible.name: player.t("volume")
      onMoved: player.p.volume = value / 100
    }
    Ink {
      Layout.preferredWidth: Style.space(38)
      horizontalAlignment: Text.AlignRight
      text: page.pct(player.p?.volume || 0)
    }
  }
  Line {
    id: nap
    visible: !!player.p?.canPause || !!relay.pauseAt
    property double now: Date.now()
    readonly property var spans: [0, 15, 30, 60]
    Timer {
      interval: 10000
      repeat: true
      running: !!relay.pauseAt
      triggeredOnStart: true
      onTriggered: nap.now = Date.now()
    }
    Symbol {
      Layout.preferredWidth: Style.space(30)
      text: "󰒲"
      color: relay.pauseAt ? page.accent : page.dim
    }
    Ink {
      Layout.fillWidth: true
      text: relay.pauseAt ? (relay.sleepyPlayer?.identity || player.t("sleep")) + "  ·  " + page.num(Math.max(1, Math.ceil((relay.pauseAt - nap.now) / 60000))) + " min" : player.t("sleep")
      color: relay.pauseAt ? page.ink : page.dim
    }
    // A timer set for another player leaves every choice open for this one.
    Segments {
      labels: nap.spans.map(n => n ? page.num(n) + " min" : player.t("off"))
      current: !relay.pauseAt ? 0 : relay.sleepyPlayer === player.p ? nap.spans.indexOf(relay.pauseSpan) : -1
      onPicked: i => {
        nap.now = Date.now();
        relay.sleepAfter(player.p, nap.spans[i]);
      }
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
      Plate {
        id: source
        required property var modelData
        width: parent.width
        height: Style.space(40)
        padding: Style.space(6)
        selected: !!player.p && player.service.playerKey(player.p) === player.service.playerKey(modelData)
        text: [modelData.identity, modelData.trackTitle].filter(Boolean).join("  ·  ")
        onClicked: player.service.selectPlayer(player.service.playerKey(modelData))
        contentItem: RowLayout {
          spacing: Style.space(10)
          AppIcon { candidates: [source.modelData.desktopEntry, source.modelData.identity]; fallback: "󰎆" }
          Ink { text: source.modelData.identity || ""; color: source.selected ? page.accent : page.ink }
          Ink { Layout.fillWidth: true; text: source.modelData.trackTitle || ""; color: page.dim; font.pixelSize: Style.font.bodySmall }
          Symbol { visible: !!source.modelData.isPlaying; text: "󰎈"; color: source.selected ? page.accent : page.dim }
        }
      }
    }
  }
}
