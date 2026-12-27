import QtQuick
import Quickshell.Io
import "Traffic.js" as Counters

// The last minute of every interface, kept while no panel is open so a graph
// starts with a past. One small file read every two seconds, no processes.
Item {
  id: traffic
  property bool active: false
  property int watchers: 0
  readonly property int span: 60000
  property var history: ({})
  onActiveChanged: if (!active) history = {}
  FileView {
    id: counters
    path: traffic.active ? "/proc/net/dev" : ""
    printErrors: false
    onLoaded: traffic.history = Counters.push(traffic.history, Date.now(), Counters.parse(text()), traffic.span)
  }
  Timer {
    interval: traffic.watchers > 0 ? 1000 : 2000
    running: traffic.active
    repeat: true
    onTriggered: counters.reload()
  }
}
