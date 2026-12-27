import QtQuick
import qs.Commons
import qs.Commons as C
import "Traffic.js" as Counters

// Download as a filled line, upload as a quiet one, on the same scale.
Canvas {
  id: trace
  property var points: []
  property int span: 60000
  property color tone: C.Color.accent
  readonly property color second: Qt.alpha(C.Color.popups.text, .55)
  readonly property color grid: Qt.alpha(C.Color.popups.text, .1)
  onPointsChanged: requestPaint()
  onToneChanged: requestPaint()
  onGridChanged: requestPaint()
  onWidthChanged: requestPaint()
  onHeightChanged: requestPaint()
  onPaint: {
    const ctx = getContext("2d"), list = points || [];
    ctx.clearRect(0, 0, width, height);
    ctx.fillStyle = grid;
    ctx.fillRect(0, height - 1, width, 1);
    if (list.length < 2) return;
    // Below 10 KiB/s is background chatter. Drawn to scale it would look busy.
    const top = Math.max(10240, Counters.peak(list, "down"), Counters.peak(list, "up")), end = list[list.length - 1].time;
    const x = p => width - (end - p.time) / span * width, y = v => height - 2 - (height - 4) * v / top;
    const line = key => {
      ctx.beginPath();
      list.forEach((p, i) => i ? ctx.lineTo(x(p), y(p[key])) : ctx.moveTo(x(p), y(p[key])));
    };
    line("down");
    ctx.lineWidth = Style.spaceReal(1.5);
    ctx.lineJoin = "round";
    ctx.strokeStyle = tone;
    ctx.stroke();
    ctx.lineTo(width, height);
    ctx.lineTo(x(list[0]), height);
    ctx.closePath();
    ctx.fillStyle = Qt.alpha(tone, .14);
    ctx.fill();
    line("up");
    ctx.lineWidth = Style.spaceReal(1);
    ctx.strokeStyle = second;
    ctx.stroke();
  }
}
