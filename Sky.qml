import QtQuick
import Quickshell.Io
import "Forecast.js" as Forecast

// One detailed forecast for every monitor's weather panel, Home and the bar.
Item {
  id: sky
  property string url: ""
  property string agent: ""
  property bool background: false
  property double now: Date.now()
  property var report: null
  property string reportFor: ""
  property double readAt: 0
  property bool failed: false
  readonly property bool loading: reader.running
  readonly property var hours: report && reportFor === url ? Forecast.upcoming(report, now) : []
  readonly property var soon: Forecast.soon(hours, 6)
  function load(force, age = 600000) {
    if (!url || reader.running) return;
    if (!force && reportFor === url && Date.now() - readAt < age) return;
    reader.asked = url;
    reader.command = ["curl", "-fsS", "--proto", "=https", "--max-time", "8", "--max-filesize", "262144", "-A", agent, url];
    reader.running = true;
  }
  Timer {
    interval: 300000
    running: sky.background && !!sky.url
    repeat: true
    triggeredOnStart: true
    onTriggered: sky.load(false, 1800000)
  }
  Process {
    id: reader
    property string asked
    stdout: StdioCollector { id: answer }
    onExited: {
      const parsed = Forecast.parse(answer.text);
      sky.failed = !parsed;
      if (parsed) {
        sky.report = parsed;
        sky.reportFor = asked;
        sky.readAt = Date.now();
      }
      // The place changed while this was on its way.
      if (asked !== sky.url) Qt.callLater(sky.load, false);
    }
  }
}
