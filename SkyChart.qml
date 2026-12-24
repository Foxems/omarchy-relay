import QtQuick
import qs.Commons
import qs.Commons as C
import "Forecast.js" as Forecast

// A day ahead: the temperature as a line, the chance of rain as bars. Point at
// an hour, or focus the chart and use the arrow keys, to read it.
FocusScope {
  id: chart
  required property var page
  property var hours: []
  property int selected: -1
  property var toneFor: () => page.accent
  property var hourLabel: time => time.slice(11, 13)
  property var degrees: v => page.num(Math.round(v)) + "°"
  readonly property var span: Forecast.range(hours, "temp", "temp")
  readonly property real inset: Style.space(12)
  readonly property real step: hours.length > 1 ? (width - 2 * inset) / (hours.length - 1) : 0
  readonly property int active: selected >= 0 && selected < hours.length ? selected : 0
  function xOf(i) { return inset + i * step; }
  function yOf(i) { return plot.height * (.82 - .6 * (hours[i].temp - span.min) / span.span); }
  implicitHeight: plot.height + marks.height
  activeFocusOnTab: hours.length > 1
  Accessible.role: Accessible.Chart
  Accessible.name: page.t("nextDay")
  onActiveFocusChanged: if (!activeFocus) selected = -1
  Keys.onPressed: event => {
    const key = Util.readingKey(event);
    if (key !== Qt.Key_Left && key !== Qt.Key_Right) return;
    selected = Math.max(0, Math.min(hours.length - 1, active + (key === Qt.Key_Left ? -1 : 1)));
    event.accepted = true;
  }
  Canvas {
    id: plot
    width: parent.width
    height: Style.space(84)
    readonly property color tone: page.warning
    readonly property color rain: page.blue
    readonly property color grid: page.line
    readonly property var source: chart.hours
    onSourceChanged: requestPaint()
    onToneChanged: requestPaint()
    onRainChanged: requestPaint()
    onGridChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    onPaint: {
      const ctx = getContext("2d"), list = chart.hours;
      ctx.clearRect(0, 0, width, height);
      ctx.fillStyle = grid;
      ctx.fillRect(0, height - 1, width, 1);
      if (list.length < 2) return;
      const bar = Math.max(2, chart.step * .62);
      ctx.fillStyle = Qt.alpha(rain, .34);
      list.forEach((h, i) => {
        const tall = (height - 2) * .62 * (h.chance || 0) / 100;
        ctx.fillRect(chart.xOf(i) - bar / 2, height - 1 - tall, bar, tall);
      });
      ctx.beginPath();
      list.forEach((h, i) => {
        const x = chart.xOf(i), y = chart.yOf(i);
        if (!i) return ctx.moveTo(x, y);
        const before = chart.xOf(i - 1), half = (x + before) / 2;
        ctx.bezierCurveTo(half, chart.yOf(i - 1), half, y, x, y);
      });
      ctx.lineWidth = Style.spaceReal(2);
      ctx.strokeStyle = tone;
      ctx.stroke();
    }
    Rectangle {
      x: Math.round(chart.xOf(chart.active))
      width: 1
      height: parent.height
      color: Qt.alpha(page.ink, .35)
      visible: chart.selected >= 0
    }
    Rectangle {
      visible: chart.hours.length > 0
      width: Style.space(8)
      height: width
      radius: width / 2
      color: page.warning
      border.color: C.Color.popups.background
      border.width: Math.max(1, Style.space(1))
      x: chart.xOf(chart.active) - width / 2
      y: (chart.hours.length ? chart.yOf(chart.active) : 0) - height / 2
    }
    Repeater {
      model: chart.hours.length
      Ink {
        required property int index
        visible: index % 3 === 0
        text: visible ? chart.degrees(chart.hours[index]?.temp ?? 0) : ""
        font.pixelSize: Style.font.bodySmall
        x: Math.max(0, Math.min(plot.width - width, chart.xOf(index) - width / 2))
        y: visible && chart.hours[index] ? Math.max(0, chart.yOf(index) - height - Style.space(5)) : 0
      }
    }
  }
  Item {
    id: marks
    y: plot.height + Style.space(4)
    width: parent.width
    height: Style.space(42)
    Repeater {
      model: chart.hours.length
      Column {
        id: mark
        required property int index
        readonly property var hour: chart.hours[index] || ({})
        visible: index % 3 === 0
        x: Math.max(0, Math.min(marks.width - width, chart.xOf(index) - width / 2))
        Ink {
          anchors.horizontalCenter: parent.horizontalCenter
          text: Forecast.icon(mark.hour.code, mark.hour.night)
          color: chart.toneFor(mark.hour.code, mark.hour.night)
          font.pixelSize: Style.font.iconLarge
        }
        Ink {
          anchors.horizontalCenter: parent.horizontalCenter
          text: mark.hour.time ? chart.hourLabel(mark.hour.time) : ""
          color: page.dim
          font.pixelSize: Style.font.bodySmall
        }
      }
    }
  }
  Rectangle {
    anchors.fill: parent
    anchors.margins: -Style.space(3)
    visible: chart.activeFocus
    color: "transparent"
    border.color: page.accent
    radius: Style.cornerRadius
  }
  MouseArea {
    anchors.fill: parent
    hoverEnabled: true
    acceptedButtons: Qt.NoButton
    onPositionChanged: mouse => chart.selected = Math.max(0, Math.min(chart.hours.length - 1, Math.round((mouse.x - chart.inset) / Math.max(1, chart.step))))
    onExited: chart.selected = -1
  }
}
