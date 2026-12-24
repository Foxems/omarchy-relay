import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs.Commons
import qs.Commons as C
import qs.Ui
import "Forecast.js" as Forecast

Column {
  id: weather
  required property var page
  readonly property var api: page.api
  readonly property var relay: page.relay
  // A forecast for the last place never shows under the name of the next.
  readonly property var report: api.forecastFor === api.forecastUrl ? api.forecast : null
  readonly property var now: report?.now || null
  readonly property var basic: api.current
  readonly property var hours: report?.hours || []
  readonly property var days: report?.days || []
  readonly property var code: now ? now.code : basic?.openMeteoWeatherCode
  readonly property bool night: now ? now.night : Number(basic?.isDay ?? 1) === 0
  readonly property var locale: Qt.locale(C.I18n.formatLocale)
  readonly property bool clock24: !/a/i.test(locale.timeFormat(Locale.ShortFormat).replace(/'[^']*'/g, ""))
  spacing: Style.space(10)

  function degrees(celsius) {
    return celsius === null || celsius === undefined ? "—" : page.num(Math.round(api.useImperial ? celsius * 9 / 5 + 32 : celsius)) + "°";
  }
  function speed(kmh) {
    return kmh === null ? "—" : api.useImperial ? page.num(Math.round(kmh * .621371)) + " mph" : page.num(Math.round(kmh)) + " km/h";
  }
  function moment(stamp) {
    return new Date(2000, 0, 1, Number(stamp.slice(11, 13)), Number(stamp.slice(14, 16)));
  }
  // Monospaced fonts draw the narrow space before AM too narrow to see.
  function short(date) {
    return date.toLocaleTimeString(locale, Locale.ShortFormat).replace(/\u202f/g, " ");
  }
  function time(stamp) {
    return stamp ? short(moment(stamp)) : "—";
  }
  function hourOf(stamp) {
    return moment(stamp).toLocaleTimeString(locale, clock24 ? "HH" : "h AP");
  }
  function dayName(date, index) {
    const [y, m, d] = date.split("-").map(Number);
    const name = locale.standaloneDayName(new Date(y, m - 1, d).getDay(), Locale.LongFormat);
    return index === 0 ? page.t("todayShort") : name.charAt(0).toUpperCase() + name.slice(1);
  }
  function tone(code, night) {
    const kind = Forecast.kind(code);
    if (kind === "clear" || kind === "partly") return night ? page.purple : page.warning;
    return ({storm: page.purple, snow: page.download, sleet: page.download, drizzle: page.blue, rain: page.blue, pouring: page.blue})[kind] || page.dim;
  }
  readonly property string outlook: {
    const next = Forecast.outlook(hours);
    if (next.state === "rain" || next.state === "snow") return page.t("outlook." + next.state).arg(time(next.time)).arg(page.num(next.chance));
    if (next.state === "stops") return page.t("outlook.stops").arg(time(next.time));
    return next.state === "unknown" ? "" : page.t("outlook." + next.state);
  }
  function update(force) {
    if (force) api.refresh();
    api.loadForecast(force);
  }
  Component.onCompleted: update(false)
  Timer {
    interval: 900000
    running: true
    repeat: true
    onTriggered: weather.update(false)
  }

  component Fact: Column {
    property string label
    property string value
    property string note
    Layout.fillWidth: true
    Layout.preferredWidth: 1
    Layout.alignment: Qt.AlignTop
    Ink { width: parent.width; text: parent.label; color: page.dim; font.pixelSize: Style.font.bodySmall }
    Ink { width: parent.width; text: parent.value; font.pixelSize: Style.font.subtitle }
    Ink { width: parent.width; visible: !!text; text: parent.note; color: page.dim; font.pixelSize: Style.font.bodySmall }
  }

  // Overview
  RowLayout {
    visible: !page.details
    width: parent.width
    spacing: Style.space(14)
    Ink {
      text: weather.code !== undefined && weather.code !== null ? Forecast.icon(weather.code, weather.night) : api.label || "󰨹"
      color: weather.tone(weather.code, weather.night)
      font.pixelSize: Style.space(58)
      Layout.preferredWidth: Style.space(66)
      horizontalAlignment: Text.AlignHCenter
    }
    Ink {
      text: weather.now ? weather.degrees(weather.now.temp) : weather.basic ? api.reportTempNum + "°" : "—"
      font.pixelSize: Style.space(46)
      font.bold: true
    }
    Column {
      Layout.fillWidth: true
      spacing: Style.space(2)
      Ink {
        width: parent.width
        text: weather.code !== undefined && weather.code !== null ? page.t("sky." + Forecast.kind(weather.code)) : weather.basic ? "" : page.t("weatherWaiting")
        font.pixelSize: Style.font.subtitle
      }
      Ink {
        width: parent.width
        visible: !!weather.now || !!weather.basic
        text: page.t("feels").arg(weather.now ? weather.degrees(weather.now.feels) : api.reportFeels)
        color: page.dim
      }
      Ink {
        width: parent.width
        visible: weather.days.length > 0
        text: weather.days.length ? "↑ " + weather.degrees(weather.days[0].high) + "   ↓ " + weather.degrees(weather.days[0].low) : ""
        color: page.dim
      }
    }
    Key {
      Layout.alignment: Qt.AlignTop
      Layout.maximumWidth: Style.space(150)
      iconText: "󰍎"
      text: api.reportLocation || page.t("weatherMore")
      tip: page.t("changePlace")
      onClicked: page.details = true
    }
  }
  Rectangle {
    visible: !page.details && !!weather.outlook
    width: parent.width
    height: Style.space(34)
    radius: Style.cornerRadius
    readonly property string mood: Forecast.outlook(weather.hours).state
    readonly property color tint: mood === "dry" || mood === "stops" ? page.good : page.blue
    color: Qt.alpha(tint, .1)
    RowLayout {
      anchors.fill: parent
      anchors.leftMargin: Style.space(10)
      anchors.rightMargin: Style.space(10)
      spacing: Style.space(8)
      Ink { text: parent.parent.mood === "dry" ? "󰕋" : "󰕊"; color: parent.parent.tint; font.pixelSize: Style.font.iconLarge }
      Ink { Layout.fillWidth: true; text: weather.outlook }
    }
  }
  Section {
    visible: chart.visible
    title: page.t("nextDay")
    Ink {
      readonly property var hour: weather.hours[chart.active]
      visible: chart.selected >= 0 && !!hour
      text: hour ? [weather.time(hour.time), weather.degrees(hour.temp), page.t("sky." + Forecast.kind(hour.code)), hour.chance === null ? "" : page.num(hour.chance) + "%"].filter(Boolean).join("  ·  ") : ""
      color: page.accent
    }
    Ink {
      visible: chart.selected < 0
      text: page.t("rainChance")
      color: page.blue
      font.pixelSize: Style.font.bodySmall
    }
  }
  SkyChart {
    id: chart
    visible: !page.details && weather.hours.length > 1
    width: parent.width
    page: weather.page
    hours: weather.hours
    toneFor: weather.tone
    hourLabel: weather.hourOf
    degrees: weather.degrees
  }
  PanelSeparator { visible: facts.visible }
  GridLayout {
    id: facts
    readonly property var today: weather.days[0] || ({})
    visible: !page.details && !!weather.now
    width: parent.width
    columns: 3
    columnSpacing: Style.space(14)
    rowSpacing: Style.space(10)
    Fact {
      readonly property int from: Forecast.compass(weather.now?.direction)
      label: page.t("wind")
      value: weather.now ? weather.speed(weather.now.wind) + (from >= 0 ? "  " + page.t("compass." + from) : "") : ""
      note: weather.now && weather.now.gusts !== null ? page.t("gusts").arg(weather.speed(weather.now.gusts)) : ""
    }
    Fact {
      label: page.t("humidity")
      value: weather.now && weather.now.humidity !== null ? page.num(weather.now.humidity) + "%" : "—"
      note: weather.now && weather.now.pressure !== null ? page.num(Math.round(weather.now.pressure)) + " hPa" : ""
    }
    Fact {
      readonly property string level: Forecast.uvLevel(facts.today.uv)
      label: page.t("uv")
      value: level ? page.num(Math.round(facts.today.uv)) : "—"
      note: level ? page.t(level) : ""
    }
    Fact { label: page.t("sunrise"); value: weather.time(facts.today.sunrise) }
    Fact { label: page.t("sunset"); value: weather.time(facts.today.sunset) }
    Fact {
      label: page.t("rainToday")
      value: facts.today.chance === null || facts.today.chance === undefined ? "—" : page.num(facts.today.chance) + "%"
    }
  }
  Section { visible: week.visible; title: page.t("nextWeek") }
  Column {
    id: week
    readonly property var span: Forecast.range(weather.days, "low", "high")
    visible: !page.details && weather.days.length > 0
    width: parent.width
    Repeater {
      model: weather.days.length
      RowLayout {
        id: day
        required property int index
        readonly property var info: weather.days[index] || ({})
        width: parent.width
        height: Style.space(28)
        spacing: Style.space(8)
        Ink { Layout.preferredWidth: Style.space(92); text: day.info.date ? weather.dayName(day.info.date, day.index) : "" }
        Ink {
          Layout.preferredWidth: Style.space(24)
          horizontalAlignment: Text.AlignHCenter
          text: Forecast.icon(day.info.code, false)
          color: weather.tone(day.info.code, false)
          font.pixelSize: Style.font.iconLarge
        }
        Ink {
          Layout.preferredWidth: Style.space(42)
          horizontalAlignment: Text.AlignRight
          text: day.info.chance ? page.num(day.info.chance) + "%" : ""
          color: day.info.chance >= 50 ? page.blue : page.dim
          font.pixelSize: Style.font.bodySmall
        }
        Ink { Layout.preferredWidth: Style.space(36); horizontalAlignment: Text.AlignRight; text: weather.degrees(day.info.low); color: page.dim }
        Rectangle {
          Layout.fillWidth: true
          Layout.preferredHeight: Style.space(5)
          radius: Style.cornerRadius
          color: page.line
          Rectangle {
            x: parent.width * (day.info.low - week.span.min) / week.span.span
            width: Math.max(Style.space(5), parent.width * (day.info.high - day.info.low) / week.span.span)
            height: parent.height
            radius: parent.radius
            color: Qt.alpha(page.warning, .8)
          }
          Rectangle {
            visible: day.index === 0 && !!weather.now
            width: Style.space(9)
            height: width
            radius: width / 2
            anchors.verticalCenter: parent.verticalCenter
            x: Math.max(0, Math.min(1, ((weather.now?.temp ?? 0) - week.span.min) / week.span.span)) * (parent.width - width)
            color: page.ink
            border.color: C.Color.popups.background
          }
        }
        Ink { Layout.preferredWidth: Style.space(36); horizontalAlignment: Text.AlignRight; text: weather.degrees(day.info.high) }
      }
    }
  }
  RowLayout {
    visible: !page.details
    width: parent.width
    Ink {
      Layout.fillWidth: true
      text: api.forecastFailed ? page.t("weatherFailed") : weather.now ? "Open-Meteo  ·  " + weather.short(new Date(api.forecastAt)) : ""
      color: api.forecastFailed ? page.warning : page.dim
      font.pixelSize: Style.font.bodySmall
    }
    Key {
      iconText: "󰑐"
      text: api.loadingForecast ? "…" : page.t("refresh")
      enabled: !api.loadingForecast
      onClicked: weather.update(true)
    }
  }

  // Location
  property var results: []
  property int choice: 0
  function choose(place) {
    if (!place) return;
    api.pickSuggestion(place);
    page.details = false;
  }
  function find() {
    const query = search.text.trim().slice(0, 80);
    if (query.length < 2) {
      results = [];
      return;
    }
    if (finder.running) return;
    finder.asked = query;
    const language = /^[a-z]{2}/.exec(C.I18n.formatLocale || "")?.[0] || "en";
    finder.command = ["curl", "-fsS", "--proto", "=https", "--max-time", "6", "--max-filesize", "262144", "-A", api.openMeteoUserAgent,
      "https://geocoding-api.open-meteo.com/v1/search?count=6&format=json&language=" + language + "&name=" + encodeURIComponent(query)];
    finder.running = true;
  }
  Connections {
    target: page
    function onDetailsChanged() {
      search.text = "";
      weather.results = [];
      if (page.details) Qt.callLater(() => search.forceActiveFocus());
    }
  }
  Timer { id: pause; interval: 300; onTriggered: weather.find() }
  Process {
    id: finder
    property string asked
    stdout: StdioCollector { id: found }
    onExited: {
      if (asked !== search.text.trim().slice(0, 80)) {
        Qt.callLater(weather.find);
        return;
      }
      weather.results = Forecast.places(found.text);
      weather.choice = 0;
      weather.missing = !weather.results.length;
    }
  }
  property bool missing: false
  RowLayout {
    visible: page.details
    width: parent.width
    spacing: Style.space(10)
    Ink { text: api.autoLocation ? "󰆤" : "󰍎"; color: page.accent; font.pixelSize: Style.font.iconLarge }
    Column {
      Layout.fillWidth: true
      Ink { width: parent.width; text: api.reportLocation || "—"; font.pixelSize: Style.font.subtitle }
      Ink { width: parent.width; text: page.t(api.autoLocation ? "placeDetected" : "placeSaved"); color: page.dim; font.pixelSize: Style.font.bodySmall }
    }
    Key {
      visible: !api.autoLocation
      bordered: true
      iconText: "󰆤"
      text: page.t("placeDetect")
      onClicked: api.clearLocation()
    }
  }
  Entry {
    id: search
    visible: page.details
    placeholderText: page.t("placeSearch")
    maximumLength: 80
    onTextChanged: {
      weather.missing = false;
      pause.restart();
    }
    onAccepted: weather.choose(weather.results[weather.choice])
    Keys.onDownPressed: weather.choice = Math.min(weather.results.length - 1, weather.choice + 1)
    Keys.onUpPressed: weather.choice = Math.max(0, weather.choice - 1)
  }
  Column {
    visible: page.details && (weather.results.length > 0 || weather.missing)
    width: parent.width
    Repeater {
      model: weather.results
      Pick {
        required property var modelData
        required property int index
        name: modelData.name
        note: modelData.description
        current: index === weather.choice
        onClicked: weather.choose(modelData)
      }
    }
    Ink { visible: weather.missing; text: page.t("placeNone"); color: page.dim }
  }
  Section { visible: page.details; title: page.t("preferences") }
  RowLayout {
    visible: page.details
    width: parent.width
    Ink { Layout.fillWidth: true; text: page.t("units") }
    Segments {
      readonly property var units: ["", "metric", "imperial"]
      labels: [page.t("automatic"), "°C", "°F"]
      current: Math.max(0, units.indexOf(api.setting("unit", "")))
      onPicked: i => api.saveUnit(units[i])
    }
  }
  RowLayout {
    visible: page.details
    width: parent.width
    readonly property bool on: relay.options.weatherTemp !== false
    Ink { Layout.fillWidth: true; text: page.t("weatherTemp") }
    Lever { label: page.t("weatherTemp"); checked: parent.on; onToggled: relay.save("weatherTemp", !parent.on) }
  }
}
