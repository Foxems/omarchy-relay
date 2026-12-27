import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Commons
import qs.Commons as C
import qs.Ui
import qs.plugins.panels.elsewhen as Elsewhen
import "Forecast.js" as Forecast
import "Hours.js" as Hours

Column {
  id: clock
  required property var page
  readonly property var api: page.api
  readonly property var relay: page.relay
  readonly property int home: api.localOffsetMinutes
  readonly property var rows: api.clockRows
  readonly property bool shifted: Math.round(api.scrubMinutes) !== 0
  readonly property var locale: Qt.locale(C.I18n.formatLocale)
  readonly property var here: Hours.at(api.effectiveMs, home)
  // The home city is already at the top, so its own row would only repeat it.
  readonly property var others: {
    const own = Hours.key(api.homeZone), list = [];
    api.zones.forEach((z, i) => { if (Hours.key(z) !== own) list.push(i); });
    return list;
  }
  readonly property string offsets: others.map(i => rows[i]?.ready ? rows[i].offsetMinutes : "").join()
  readonly property var best: Hours.best(home, [home].concat(offsets.split(",").filter(Boolean).map(Number)))
  property bool globe: false
  property bool copied: false
  spacing: Style.space(10)

  function back() {
    if (globe) globe = false;
    else if (shifted) api.scrubMinutes = 0;
    else return false;
    page.forceActiveFocus();
    return true;
  }
  function clockOf(hour, minute) {
    return new Date(2000, 0, 1, hour, minute).toLocaleTimeString(locale, api.hour24 ? "HH:mm" : "h:mm AP");
  }
  function shiftTo(hour) { api.scrubMinutes = Hours.shiftTo(hour, api.nowMs, home); }
  function step(hours) {
    // The first step lands on a full hour, and the next ones stay there.
    const now = Hours.minuteOfDay(api.effectiveMs, home) / 60;
    const target = hours > 0 ? Math.floor(now) + hours : Math.ceil(now) + hours;
    api.scrubMinutes = Math.round(api.scrubMinutes + (target - now) * 60);
  }
  function dayText(p) {
    return new Date(p.year, p.month, p.day, 12).toLocaleDateString(locale, page.t("dateShort"));
  }
  function copy() {
    const line = (offset, name) => {
      const p = Hours.at(api.effectiveMs, offset);
      return clockOf(p.hour, p.minute) + "  " + name + "  (" + dayText(p) + ")";
    };
    const list = [line(home, api.homeCity || page.t("here"))];
    others.forEach(i => { if (rows[i]?.ready) list.push(line(rows[i].offsetMinutes, rows[i].label)); });
    Quickshell.clipboardText = list.join("\n");
    copied = true;
    copiedTimer.restart();
  }
  Component.onCompleted: {
    api.scrubMinutes = 0;
    api.focusOn(-1);
    api.tick();
    api.refresh();
    api.refreshFacts();
    api.loadCatalog();
    api.fetchProfiles();
  }
  Component.onDestruction: if (api) api.scrubMinutes = 0
  Timer { id: copiedTimer; interval: 1600; onTriggered: clock.copied = false }
  Timer { interval: 1000; running: true; repeat: true; onTriggered: api.tick() }
  Timer { interval: 300000; running: true; repeat: true; onTriggered: api.refresh() }
  Timer { interval: 900000; running: true; repeat: true; onTriggered: api.refreshFacts() }

  // 24 hours of the home day, in one city's own hours. Drag to try a time.
  component Strip: Item {
    id: strip
    property int offset: 0
    readonly property var cells: Hours.phases(clock.home, offset)
    readonly property real at: Hours.minuteOfDay(api.effectiveMs, clock.home) / 1440
    readonly property color tone: clock.shifted ? page.accent : page.ink
    width: parent.width
    height: Style.space(20)
    Row {
      anchors.fill: parent
      Repeater {
        model: 24
        Rectangle {
          required property int index
          readonly property var cell: strip.cells[index]
          readonly property bool current: Math.floor(strip.at * 24) === index
          width: strip.width / 24
          height: strip.height
          color: Qt.alpha(cell.phase === "night" ? page.ink : page.sun, cell.phase === "work" ? .34 : cell.phase === "awake" ? .15 : .05)
          Rectangle {
            visible: parent.current
            anchors.fill: parent
            color: Qt.alpha(strip.tone, .12)
            border.color: strip.tone
          }
          Rectangle {
            // Midnight, where the city's date changes.
            visible: parent.cell.hour === 0 && parent.index > 0
            width: 1
            height: parent.height
            color: Qt.alpha(page.ink, .5)
          }
          Ink {
            anchors.centerIn: parent
            text: page.num(api.hour24 ? parent.cell.hour : parent.cell.hour % 12 || 12)
            font.pixelSize: Style.font.caption
            font.bold: parent.current
            color: parent.current ? strip.tone : parent.cell.phase === "night" ? Qt.alpha(page.ink, .45) : page.dim
          }
        }
      }
    }
    // The minute, just above and below the hour so its number stays readable.
    Repeater {
      model: 2
      Rectangle {
        required property int index
        x: Math.round(strip.at * strip.width - width / 2)
        y: index ? strip.height - Style.space(1) : -Style.space(2)
        width: Style.space(2)
        height: Style.space(3)
        color: strip.tone
      }
    }
    MouseArea {
      anchors.fill: parent
      cursorShape: Qt.PointingHandCursor
      preventStealing: true
      function pick(x) { clock.shiftTo(Math.max(0, Math.min(23.5, Math.floor(x / width * 48) / 2))); }
      onPressed: mouse => pick(mouse.x)
      onPositionChanged: mouse => pick(mouse.x)
    }
  }

  // Overview
  RowLayout {
    visible: !page.details
    width: parent.width
    spacing: Style.space(14)
    Elsewhen.MiniGlobe {
      id: ball
      Layout.preferredWidth: Style.space(62)
      Layout.preferredHeight: Style.space(62)
      color: globeArea.containsMouse || activeFocus ? page.accent : page.ink
      bold: true
      spin: api.focusLon
      showMarker: api.focusKnown
      markerLat: api.focusLat
      markerLon: api.focusLon
      activeFocusOnTab: true
      Accessible.role: Accessible.Button
      Accessible.name: page.t("globe")
      Accessible.onPressAction: clock.globe = !clock.globe
      Keys.onReturnPressed: clock.globe = !clock.globe
      Keys.onSpacePressed: clock.globe = !clock.globe
      Behavior on spin { NumberAnimation { duration: Style.duration(280); easing.type: Easing.OutCubic } }
      MouseArea {
        id: globeArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: clock.globe = !clock.globe
        PanelToolTip { visible: globeArea.containsMouse; text: page.t(clock.globe ? "planner" : "globe") }
      }
    }
    Column {
      Layout.fillWidth: true
      Ink {
        width: parent.width
        text: clock.clockOf(clock.here.hour, clock.here.minute)
        font.pixelSize: Style.space(38)
        font.bold: true
        color: clock.shifted ? page.accent : page.ink
      }
      Ink {
        width: parent.width
        text: [api.homeCity, new Date(clock.here.year, clock.here.month, clock.here.day, 12).toLocaleDateString(clock.locale, page.t("dateLong"))].filter(Boolean).join("  ·  ")
        color: page.dim
      }
    }
    Key {
      visible: clock.shifted
      bordered: true
      iconText: "󰑐"
      text: page.t("now")
      tip: api.scrubLabel
      onClicked: api.scrubMinutes = 0
    }
  }
  Section {
    visible: !page.details
    title: page.t(clock.globe ? "globe" : "planner")
    note: clock.shifted && !clock.globe ? api.scrubLabel : ""
    Key { text: page.t(clock.globe ? "planner" : "globe"); onClicked: clock.globe = !clock.globe }
  }
  Strip { visible: !page.details && !clock.globe; offset: clock.home }
  Repeater {
    model: clock.others.length
    Column {
      id: row
      required property int index
      readonly property int at: clock.others[index] ?? -1
      readonly property var zone: api.zones[at] || ({label: "", id: ""})
      readonly property var info: clock.rows[at] || ({ready: false})
      readonly property var facts: api.facts[Hours.key(zone)] || ({})
      readonly property string people: (zone.people || []).map(p => api.profiles[p.slice(1).toLowerCase()]?.name || p).join(", ")
      visible: !page.details && !clock.globe
      width: parent.width
      spacing: Style.space(4)
      RowLayout {
        width: parent.width
        spacing: Style.space(8)
        Ink {
          readonly property bool day: !!row.info.daytime
          Layout.preferredWidth: Style.space(20)
          horizontalAlignment: Text.AlignHCenter
          text: day ? "󰖙" : "󰖔"
          color: day ? page.sun : page.moon
          font.pixelSize: Style.font.iconLarge
        }
        Ink { Layout.maximumWidth: Style.space(150); text: row.zone.label; font.pixelSize: Style.font.subtitle }
        Ink {
          Layout.fillWidth: true
          text: [row.info.dayLabel, api.offsetTextFor(row.info), row.people].filter(Boolean).join("  ·  ")
          color: page.dim
          font.pixelSize: Style.font.bodySmall
        }
        Ink {
          visible: row.facts.c !== undefined && !clock.shifted
          text: row.facts.c === undefined ? "" : Forecast.icon(row.facts.w, !row.info.daytime) + " " + page.num(Math.round(api.units === "F" ? row.facts.c * 9 / 5 + 32 : row.facts.c)) + "°"
          color: page.dim
        }
        Ink {
          Layout.preferredWidth: Style.space(api.hour24 ? 58 : 92)
          horizontalAlignment: Text.AlignRight
          text: {
            if (!row.info.ready) return "—";
            const p = Hours.at(api.effectiveMs, row.info.offsetMinutes);
            return clock.clockOf(p.hour, p.minute);
          }
          font.pixelSize: Style.font.heading
          color: clock.shifted ? page.accent : page.ink
        }
      }
      Strip { offset: row.info.offsetMinutes ?? clock.home; opacity: row.info.ready ? 1 : .4 }
    }
  }
  RowLayout {
    visible: !page.details && !clock.globe
    width: parent.width
    spacing: Style.space(6)
    Key { text: "−1 h"; bordered: true; tip: page.t("hourBack"); onClicked: clock.step(-1) }
    Key { text: "+1 h"; bordered: true; tip: page.t("hourAhead"); onClicked: clock.step(1) }
    Key {
      visible: !!clock.best && clock.others.length > 0
      Layout.fillWidth: true
      bordered: true
      iconText: "󱡢"
      tip: page.t("bestHint")
      text: clock.best ? page.t("best").arg(clock.clockOf(clock.best.from, 0) + "–" + clock.clockOf(clock.best.to % 24, 0)).arg(page.num(clock.best.awake)).arg(page.num(clock.best.total)) : ""
      onClicked: clock.shiftTo(clock.best.from)
    }
    Key {
      bordered: true
      selected: clock.copied
      iconText: clock.copied ? "󰄬" : "󰆏"
      tip: page.t("copyTimes")
      onClicked: clock.copy()
    }
  }
  RowLayout {
    visible: !page.details && !clock.globe
    width: parent.width
    spacing: Style.space(14)
    Repeater {
      model: [["work", .34], ["awake", .15], ["night", .05]]
      Row {
        required property var modelData
        spacing: Style.space(5)
        Rectangle {
          anchors.verticalCenter: parent.verticalCenter
          width: Style.space(10)
          height: width
          color: Qt.alpha(modelData[0] === "night" ? page.ink : page.sun, modelData[1])
          border.color: page.line
        }
        Ink { text: page.t("phase." + modelData[0]); color: page.dim; font.pixelSize: Style.font.bodySmall }
      }
    }
    Item { Layout.fillWidth: true }
  }
  Loader {
    active: clock.globe && !page.details
    visible: active
    width: parent.width
    height: Style.space(400)
    sourceComponent: Elsewhen.Globe {
      foreground: page.ink
      dim: page.dim
      fainter: Qt.alpha(page.ink, .5)
      daylightMarker: page.sun
      moonPhase: api.moonPhase
      hour24: api.hour24
      words: api.words
      trackedNames: api.trackedNames
      trackedCities: api.trackedCities
      sessionCities: api.sessionPlaces
      homeRow: api.homePlace ? [api.homeCity, api.localZone, api.homePlace.lat, api.homePlace.lon, 0] : []
      offsetMode: api.offsetMode
      homeOffsetMinutes: clock.home
      smoothMotion: api.smoothMotion
      jumpOptions: api.allZoneOptions
      placesFor: text => api.placesFor(text)
      placesPending: text => api.placesPending(text)
      onPlaceSearchRequested: text => api.requestPlaces(text)
      onOffsetModeToggleRequested: api.toggleOffsetMode()
      onJumpRequested: (label, zone, place) => api.addSessionCity(label, zone, place)
      onExitRequested: clock.back()
      onJumpDismissed: Qt.callLater(() => page.forceActiveFocus())
      onCitySelected: (label, zone) => api.focusFromGlobe(label, zone)
      onCityTapped: (label, zone) => api.claimHome(label, zone)
      Component.onCompleted: showHome()
    }
  }

  // Cities
  property int choice: 0
  property string editing: ""
  property string moving: ""
  readonly property bool timeShown: relay.options.clockTime !== false && api.zones.some(z => Hours.key(z) === relay.options.clockPin)
  // Switching the time off remembers its city for the next time.
  function showTime(on, key) {
    if (key) relay.save("clockPin", key);
    relay.save("clockTime", on);
  }
  readonly property var matches: page.details ? Hours.search(api.zoneOptions, api.placesFor(search.text), search.text, 7) : []
  function add(match) {
    if (!match) return;
    api.addCity(match.value, match.label, match.lat === undefined ? null : {lat: match.lat, lon: match.lon, region: match.region || ""});
    search.text = "";
  }
  function setHome(zone) {
    const key = Hours.key(zone);
    // Another zone moves this computer's own clock, so ask first.
    if (zone.id !== api.localZone && moving !== key) {
      moving = key;
      movingTimer.restart();
      return;
    }
    moving = "";
    api.setHere(zone);
  }
  Timer { id: movingTimer; interval: 6000; onTriggered: clock.moving = "" }
  Connections {
    target: page
    function onDetailsChanged() {
      search.text = "";
      clock.editing = clock.moving = "";
      clock.globe = false;
    }
  }
  Entry {
    id: search
    visible: page.details
    placeholderText: page.t("addCity")
    maximumLength: 80
    onTextChanged: {
      clock.choice = 0;
      if (text) api.requestPlaces(text);
    }
    onAccepted: clock.add(clock.matches[clock.choice])
    Keys.onDownPressed: clock.choice = Math.min(clock.matches.length - 1, clock.choice + 1)
    Keys.onUpPressed: clock.choice = Math.max(0, clock.choice - 1)
  }
  Column {
    visible: page.details && !!search.text.trim()
    width: parent.width
    Repeater {
      model: clock.matches
      Pick {
        required property var modelData
        required property int index
        name: modelData.label
        note: modelData.region || modelData.value
        current: index === clock.choice
        onClicked: clock.add(modelData)
      }
    }
    Ink {
      visible: !clock.matches.length
      text: page.t(api.placesPending(search.text) ? "searching" : "placeNone")
      color: page.dim
    }
  }
  Section { visible: page.details; title: page.t("cities"); note: page.num(api.zones.length) }
  // Rows are reordered by their handle. While one moves, the others make room.
  property int dragFrom: -1
  property int dragTo: -1
  property real dragBy: 0
  function drop() {
    const from = dragFrom, to = dragTo;
    dragFrom = dragTo = -1;
    dragBy = 0;
    if (from >= 0 && to !== from) api.setZones(Hours.move(api.zones, from, to));
  }
  Detail { visible: page.details && api.zones.length > 1; text: page.t("reorderHint"); wrapMode: Text.Wrap }
  Column {
    id: list
    visible: page.details
    width: parent.width
    spacing: Style.space(2)
    Repeater {
      id: cities
      model: api.zones.length
      Column {
        id: city
        required property int index
        readonly property var zone: api.zones[index] || ({label: "", id: ""})
        readonly property string key: Hours.key(zone)
        readonly property bool isHome: key === Hours.key(api.homeZone)
        readonly property bool pinned: clock.timeShown && relay.options.clockPin === key
        readonly property bool dragged: clock.dragFrom === index
        readonly property int pitch: bed.height + list.spacing
        readonly property bool near: clock.dragFrom < 0 && (over.hovered || grip.activeFocus || pinKey.visualFocus || homeKey.visualFocus || editKey.visualFocus || dropKey.visualFocus)
        width: parent.width
        spacing: Style.space(4)
        z: dragged ? 1 : 0
        transform: Translate {
          y: city.dragged ? clock.dragBy : clock.dragFrom < 0 ? 0
            : clock.dragFrom < city.index && city.index <= clock.dragTo ? -city.pitch
            : clock.dragTo <= city.index && city.index < clock.dragFrom ? city.pitch : 0
          Behavior on y {
            enabled: clock.dragFrom >= 0 && !city.dragged
            NumberAnimation { duration: Style.duration(160); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut }
          }
        }
        Rectangle {
          id: bed
          width: parent.width
          height: Style.space(44)
          radius: Style.cornerRadius
          color: city.dragged ? C.Color.popups.background : city.near ? Qt.alpha(page.ink, .05) : "transparent"
          border.width: city.dragged ? 1 : 0
          border.color: page.accent
          HoverHandler { id: over }
          RowLayout {
            anchors.fill: parent
            spacing: 0
            Item {
              id: grip
              objectName: "grip-" + city.zone.label
              readonly property string tip: page.t("reorder")
              Layout.preferredWidth: Style.space(26)
              Layout.fillHeight: true
              activeFocusOnTab: api.zones.length > 1
              Accessible.role: Accessible.Button
              Accessible.name: tip + " " + city.zone.label
              function shift(by) {
                const to = city.index + by;
                if (to < 0 || to >= api.zones.length) return;
                api.setZones(Hours.move(api.zones, city.index, to));
                // Rows stay and their cities move, so follow this one.
                cities.itemAt(to)?.focusGrip();
              }
              Keys.onUpPressed: shift(-1)
              Keys.onDownPressed: shift(1)
              Ink {
                anchors.centerIn: parent
                text: "󰇙"
                font.pixelSize: Style.font.iconLarge
                color: grip.activeFocus || city.dragged ? page.accent : Qt.alpha(page.ink, city.near ? .7 : .25)
              }
              MouseArea {
                anchors.fill: parent
                enabled: api.zones.length > 1
                preventStealing: true
                cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                property real from
                onPressed: mouse => {
                  clock.editing = "";
                  from = mapToItem(list, 0, mouse.y).y;
                  clock.dragTo = clock.dragFrom = city.index;
                }
                onPositionChanged: mouse => {
                  if (clock.dragFrom < 0) return;
                  // The row moves with the pointer, so measure against the list.
                  const by = mapToItem(list, 0, mouse.y).y - from;
                  clock.dragBy = Math.max(-city.index * city.pitch, Math.min((api.zones.length - 1 - city.index) * city.pitch, by));
                  clock.dragTo = city.index + Math.round(clock.dragBy / city.pitch);
                }
                onReleased: clock.drop()
                onCanceled: { clock.dragTo = clock.dragFrom; clock.drop(); }
              }
            }
            Column {
              Layout.fillWidth: true
              Ink { width: parent.width; text: city.zone.label }
              Detail {
                text: clock.moving === city.key ? page.t("moveClock") : [city.isHome ? page.t("homeCity") : "", (city.zone.people || []).join(", ") || city.zone.id].filter(Boolean).join("  ·  ")
                color: clock.moving === city.key ? page.warning : page.dim
              }
            }
            Key { id: pinKey; opacity: city.near || selected ? 1 : 0; glyph: true; text: city.pinned ? "󰐃" : "󰤱"; selected: city.pinned; tip: page.t(city.pinned ? "unpin" : "pin"); onClicked: clock.showTime(!city.pinned, city.key) }
            Key { id: homeKey; opacity: city.near || selected ? 1 : 0; glyph: true; text: "󰗸"; selected: city.isHome || clock.moving === city.key; tip: page.t("setHome"); enabled: !city.isHome; onClicked: clock.setHome(city.zone) }
            Key { id: editKey; opacity: city.near || selected ? 1 : 0; glyph: true; text: "󰏫"; selected: clock.editing === city.key; tip: page.t("people"); onClicked: clock.editing = selected ? "" : city.key }
            Key { id: dropKey; opacity: !city.near ? 0 : enabled ? 1 : .45; glyph: true; text: "󰅖"; tip: page.t("remove"); enabled: api.zones.length > 1; onClicked: api.removeCityAt(city.index) }
          }
        }
        function focusGrip() { grip.forceActiveFocus(); }
        Entry {
          visible: clock.editing === city.key
          placeholderText: page.t("peopleHint")
          maximumLength: 200
          onVisibleChanged: if (visible) {
            text = (city.zone.people || []).join(", ");
            forceActiveFocus();
          }
          onAccepted: {
            api.finishPeopleEdit(city.index, text);
            clock.editing = "";
            page.forceActiveFocus();
          }
        }
      }
    }
  }
  Section { visible: page.details; title: page.t("preferences") }
  RowLayout {
    visible: page.details
    width: parent.width
    Ink { Layout.fillWidth: true; text: page.t("timeInBar") }
    Lever {
      label: page.t("timeInBar")
      checked: clock.timeShown
      onToggled: {
        const known = api.zones.some(z => Hours.key(z) === relay.options.clockPin);
        clock.showTime(!clock.timeShown, known ? "" : Hours.key(api.zones[0]));
      }
    }
  }
  component Choice: RowLayout {
    id: choice
    property string label
    property var labels
    property bool second
    signal flipped()
    visible: page.details
    width: parent?.width ?? 0
    Ink { Layout.fillWidth: true; text: choice.label }
    Segments { labels: choice.labels; current: choice.second ? 1 : 0; onPicked: choice.flipped() }
  }
  Choice { label: page.t("timeFormat"); labels: ["24 h", "12 h"]; second: !api.hour24; onFlipped: api.toggleHour24() }
  Choice { label: page.t("offsetFrom"); labels: [page.t("fromHere"), "UTC"]; second: api.offsetMode === "utc"; onFlipped: api.toggleOffsetMode() }
  Choice { label: page.t("units"); labels: ["°C", "°F"]; second: api.units === "F"; onFlipped: api.toggleUnits() }
}
