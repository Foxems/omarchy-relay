import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs.Commons
import Quickshell.Services.Pipewire

Stack {
  id: mixer
  readonly property var api: page.api
  spacing: Style.space(10)

  // Never give a Repeater live PwNodes: removal can race delegate teardown.
  property var outputs: []
  property var inputs: []
  property var streams: []
  // The stock panel only polls port availability while its own popup is open.
  component Ports: Process {
    property bool input: false
    command: input ? ["omarchy-audio-sink-availability", "sources"] : ["omarchy-audio-sink-availability"]
    stdout: StdioCollector {
      onStreamFinished: {
        const available = {};
        for (const line of text.split("\n")) {
          const fields = line.split("\t");
          if (fields.length >= 2)
            available[fields[0]] = fields[1] !== "0";
        }
        if (input) mixer.api.sourceAvailability = available;
        else mixer.api.sinkAvailability = available;
      }
    }
  }
  Ports { id: sinks }
  Ports { id: sources; input: true }
  Timer {
    interval: 5000
    triggeredOnStart: true
    repeat: true
    running: mixer.api.sinkAvailability !== undefined
    onTriggered: {
      if (!sinks.running) sinks.running = true;
      if (!sources.running) sources.running = true;
    }
  }
  Connections {
    target: mixer.api
    function onAudioSinksChanged() { settle.restart(); }
    function onAudioSourcesChanged() { settle.restart(); }
    function onAudioStreamsChanged() { settle.restart(); }
  }
  Timer {
    id: settle
    interval: 75
    running: true
    onTriggered: {
      mixer.outputs = api.rowSnapshot(api.audioSinks);
      mixer.inputs = api.rowSnapshot(api.audioSources);
      mixer.streams = api.rowSnapshot(api.audioStreams);
    }
  }
  PwNodePeakMonitor {
    id: mic
    node: api.inputPeakNode || null
    enabled: !!node
  }
  Repeater {
    model: 2
    Column {
      id: section
      required property int index
      readonly property bool input: index === 1
      readonly property var rows: input ? mixer.inputs : mixer.outputs
      readonly property var current: input ? api.source : api.volumeSink
      readonly property bool muted: input ? api.inputMuted : api.outputMuted
      readonly property bool available: input ? api.hasInput : api.hasOutput
      readonly property real level: input ? api.inputVolume : api.outputVolume
      property bool expanded: false
      width: parent.width
      spacing: Style.space(4)
      RowLayout {
        width: parent.width
        Key {
          glyph: true
          enabled: section.available
          selected: section.muted
          text: section.input ? (selected ? "󰍭" : "󰍬") : (selected ? "󰖁" : "󰕾")
          Accessible.name: page.t(selected ? "unmute" : "mute")
          onClicked: section.input ? api.toggleInputMute() : api.toggleOutputMute()
        }
        Column {
          Layout.fillWidth: true
          Ink {
            text: page.t(section.input ? "input" : "playback")
            color: page.dim
            font.pixelSize: Style.font.bodySmall
          }
          Ink {
            width: parent.width
            text: section.current ? api.nodeLabel(section.current) : "—"
          }
        }
        Ink {
          text: !section.available ? "—" : section.muted ? page.t("muted") : page.pct(section.level)
          color: section.muted ? page.dim : page.ink
        }
        Key {
          visible: !page.details && section.rows.length > 1
          text: section.expanded ? "󰅃" : "󰅀"
          glyph: true
          Accessible.name: page.t("devices")
          onClicked: section.expanded = !section.expanded
        }
      }
      Rail {
        width: parent.width
        enabled: section.available
        opacity: section.muted ? .4 : 1
        value: section.level * 100
        onMoved: section.input ? api.setInputVolume(value / 100) : api.setOutputVolume(value / 100)
      }
      Rectangle {
        visible: section.input && mic.enabled
        width: parent.width
        height: Style.space(3)
        color: page.line
        Rectangle {
          color: Qt.alpha(page.accent, .6)
          height: parent.height
          width: parent.width * Math.min(1, mic.peak)
        }
      }
      Fold {
        id: choices
        open: section.rows.length > 0 && (page.details || section.expanded || !section.current)
        spacing: Style.space(4)
        Repeater {
          model: choices.open ? section.rows : []
          Key {
            required property var modelData
            readonly property var device: api.nodeFor(modelData)
            width: parent.width
            enabled: !!device
            leftAlign: true
            selected: !!device && section.current?.id === device.id
            iconText: !device ? "" : selected ? "󰄬" : section.input ? api.sourceGlyph(device) : api.sinkGlyph(device)
            text: device ? api.nodeLabel(device) : ""
            onClicked: {
              section.input ? api.setDefaultSource(device) : api.setDefaultSink(device);
              section.expanded = false;
            }
          }
        }
      }
      Rectangle { visible: page.details && !section.input; width: parent.width; height: 1; color: page.line }
    }
  }
  Section {
    visible: !page.details
    title: page.t("apps")
    note: page.num(mixer.streams.length)
  }
  Ink {
    visible: !page.details && !mixer.streams.length
    text: page.t("silent")
    color: page.dim
    width: parent.width
    wrapMode: Text.Wrap
  }
  Repeater {
    model: page.details ? [] : mixer.streams
    Column {
      id: stream
      required property var modelData
      readonly property var node: api.nodeFor(modelData)
      readonly property var audio: node?.audio || null
      readonly property var props: node ? api.nodeProps(node) : ({})
      readonly property string label: node ? api.streamLabel(node) : ""
      width: parent.width
      visible: !!audio
      RowLayout {
        width: parent.width
        AppIcon {
          visible: page.relay.options.appIcons !== false
          candidates: visible ? [stream.props["application.icon-name"], stream.props["application.process.binary"], stream.label] : []
        }
        Ink {
          Layout.fillWidth: true
          text: stream.label
        }
        Key {
          quiet: Math.round((stream.audio?.volume || 0) * 100) === 100
          text: page.pct(stream.audio?.volume || 0)
          tip: page.t("resetVolume")
          onClicked: if (stream.audio) stream.audio.volume = 1
        }
        Key {
          glyph: true
          selected: !!stream.audio?.muted
          text: selected ? "󰖁" : "󰕾"
          Accessible.name: page.t(selected ? "unmute" : "mute") + " " + stream.label
          onClicked: if (stream.audio) stream.audio.muted = !stream.audio.muted
        }
      }
      Rail {
        width: parent.width
        to: 150
        opacity: stream.audio?.muted ? .4 : 1
        value: (stream.audio?.volume || 0) * 100
        tone: Math.round(value) > 100 ? page.warning : page.accent
        onMoved: if (stream.audio) stream.audio.volume = value / 100
      }
    }
  }
}
