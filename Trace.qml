import QtQuick
import qs.Commons
import qs.Commons as C

Canvas {
  id: trace
  property var samples: []
  property int channel: 0
  property int capacity: 36
  property color tone: C.Color.accent
  readonly property color grid: Qt.alpha(C.Color.popups.text, .1)
  onSamplesChanged: requestPaint()
  onToneChanged: requestPaint()
  onGridChanged: requestPaint()
  onWidthChanged: requestPaint()
  onHeightChanged: requestPaint()
  onPaint: {
    const ctx = getContext("2d"), points = samples || [];
    ctx.clearRect(0, 0, width, height);
    ctx.lineWidth = 1;
    ctx.strokeStyle = grid;
    ctx.beginPath();
    for (let i = 0; i < 4; i++) {
      const y = Math.floor((height - 1) * i / 3) + .5;
      ctx.moveTo(0, y);
      ctx.lineTo(width, y);
    }
    ctx.stroke();
    if (points.length < 2) return;
    const top = Math.max(1, ...points.map(p => p[channel])), step = width / (capacity - 1);
    const x = i => width - (points.length - 1 - i) * step;
    ctx.beginPath();
    points.forEach((p, i) => ctx.lineTo(x(i), height - 2 - (height - 4) * p[channel] / top));
    ctx.strokeStyle = tone;
    ctx.lineWidth = 1.5;
    ctx.stroke();
    ctx.lineTo(width, height);
    ctx.lineTo(x(0), height);
    ctx.closePath();
    ctx.fillStyle = Qt.alpha(tone, .16);
    ctx.fill();
  }
}
