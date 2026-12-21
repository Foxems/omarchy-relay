import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.Commons
import qs.Commons as C
import "Geometry.js" as Geometry

// Edits a draft. Nothing reaches Hyprland until Apply.
Column {
  id: arrange
  objectName: "arrange"
  readonly property alias zoom: map.zoom
  required property var page
  property bool locked: false
  readonly property var api: page.api
  readonly property var relay: page.relay
  readonly property var actual: api.shownRects
  readonly property string chosen: api.current?.name || ""
  property var draft: null
  readonly property var rects: draft || actual
  readonly property bool dirty: !!draft && !Geometry.same(draft, actual)
  readonly property string problem: Geometry.problem(rects)
  readonly property var rect: Geometry.find(rects, chosen)
  readonly property var next: Geometry.neighbor(rects, chosen)
  readonly property bool movable: !!api.layoutMovable && !locked
  readonly property var before: relay.previousLayout
  readonly property bool undoable: !dirty && !!before && Geometry.sameSizes(before, actual) && !Geometry.same(before, actual)
  spacing: Style.space(10)
  // A rotated, rescaled or unplugged screen changes what the draft was made for.
  onActualChanged: if (draft && !Geometry.sameSizes(draft, actual)) draft = null
  function move(name, x, y) {
    if (movable) draft = Geometry.move(rects, name, x, y);
  }
  function send(target) {
    relay.previousLayout = Geometry.copy(actual);
    draft = null;
    api.applyLayout(() => target);
  }
  component Coordinate: RowLayout {
    id: coordinate
    property string axis
    readonly property int value: arrange.rect ? arrange.rect[axis] : 0
    spacing: Style.space(6)
    onValueChanged: if (!field.acceptableInput || Number(field.text) !== value) field.text = value
    function set(v) {
      if (arrange.rect) arrange.move(arrange.chosen, axis === "x" ? v : arrange.rect.x, axis === "y" ? v : arrange.rect.y);
    }
    Ink { text: coordinate.axis.toUpperCase(); color: arrange.page.dim }
    Entry {
      id: field
      objectName: "position-" + coordinate.axis
      Layout.preferredWidth: Style.space(76)
      Layout.preferredHeight: Style.space(30)
      topPadding: 0
      bottomPadding: 0
      verticalAlignment: TextInput.AlignVCenter
      horizontalAlignment: TextInput.AlignRight
      enabled: arrange.movable
      inputMethodHints: Qt.ImhFormattedNumbersOnly
      validator: RegularExpressionValidator { regularExpression: /-?\d{1,5}/ }
      Accessible.name: coordinate.axis.toUpperCase()
      Component.onCompleted: text = coordinate.value
      onTextEdited: if (acceptableInput) coordinate.set(Number(text))
      onActiveFocusChanged: if (!activeFocus) text = coordinate.value
      Keys.onUpPressed: event => coordinate.set(coordinate.value + (event.modifiers & Qt.ShiftModifier ? 10 : 1))
      Keys.onDownPressed: event => coordinate.set(coordinate.value - (event.modifiers & Qt.ShiftModifier ? 10 : 1))
      Keys.onReturnPressed: if (apply.enabled) apply.click()
    }
  }
  Section {
    title: page.t("arrangement")
    Key {
      iconText: "󰎠"
      text: page.t("identify")
      tip: page.t("identifyHint")
      onClicked: relay.identify(api.segments)
    }
  }
  Rectangle {
    id: map
    width: parent.width
    height: Style.space(214)
    radius: Style.cornerRadius
    color: Qt.alpha(page.ink, .035)
    border.color: page.line
    clip: true
    property bool dragging: false
    property var lines: null
    property var frame: Geometry.bounds(arrange.rects)
    // Hold the view still while a screen is moving under the pointer.
    Binding on frame { when: !map.dragging; value: Geometry.bounds(arrange.rects); restoreMode: Binding.RestoreNone }
    readonly property real zoom: Math.min(width * .74 / frame.w, height * .74 / frame.h)
    readonly property real originX: (width - frame.w * zoom) / 2 - frame.x * zoom
    readonly property real originY: (height - frame.h * zoom) / 2 - frame.y * zoom
    Repeater {
      model: arrange.rects.length
      Rectangle {
        id: tile
        required property int index
        readonly property var box: arrange.rects[index] || ({ name: "", x: 0, y: 0, w: 1, h: 1 })
        readonly property bool selected: box.name === arrange.chosen
        readonly property int number: api.segments.findIndex(d => d.name === box.name) + 1
        objectName: "screen-" + box.name
        x: Math.round(map.originX + box.x * map.zoom)
        y: Math.round(map.originY + box.y * map.zoom)
        width: Math.max(4, Math.round((box.x + box.w) * map.zoom + map.originX) - x)
        height: Math.max(4, Math.round((box.y + box.h) * map.zoom + map.originY) - y)
        z: selected ? 1 : 0
        color: C.Color.popups.background
        border.width: activeFocus ? 2 : 1
        border.color: arrange.problem === "overlap" && selected ? page.warning : selected ? page.accent : Qt.alpha(page.ink, .4)
        activeFocusOnTab: true
        Accessible.role: Accessible.Button
        Accessible.name: box.name + " " + box.x + ", " + box.y
        onActiveFocusChanged: if (activeFocus) api.selectDisplay(box.name)
        Keys.onPressed: event => {
          const step = event.modifiers & Qt.ShiftModifier ? 10 : 1;
          const by = ({ [Qt.Key_Left]: [-1, 0], [Qt.Key_Right]: [1, 0], [Qt.Key_Up]: [0, -1], [Qt.Key_Down]: [0, 1] })[event.key];
          if (by) arrange.move(box.name, box.x + by[0] * step, box.y + by[1] * step);
          else if (event.key === Qt.Key_Return && apply.enabled) apply.click();
          else return;
          event.accepted = true;
        }
        Rectangle {
          anchors.fill: parent
          anchors.margins: 1
          color: tile.selected ? Qt.alpha(page.accent, .16) : grab.containsMouse ? Qt.alpha(page.ink, .1) : Qt.alpha(page.ink, .05)
        }
        Column {
          anchors.centerIn: parent
          width: parent.width - Style.space(8)
          Ink {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: page.num(tile.number)
            font.pixelSize: Style.font.heading
            color: tile.selected ? page.accent : page.ink
          }
          Ink {
            width: parent.width
            visible: tile.height > Style.space(46)
            horizontalAlignment: Text.AlignHCenter
            text: [tile.box.name].concat(api.mirroredBy?.[tile.box.name] || []).join(" + ")
            font.pixelSize: Style.font.bodySmall
          }
          Ink {
            width: parent.width
            visible: tile.height > Style.space(64)
            horizontalAlignment: Text.AlignHCenter
            text: tile.box.x + ", " + tile.box.y
            font.pixelSize: Style.font.bodySmall
            color: page.dim
          }
        }
        MouseArea {
          id: grab
          property point origin
          property point from
          property bool moved: false
          anchors.fill: parent
          hoverEnabled: true
          preventStealing: true
          cursorShape: !arrange.movable ? Qt.PointingHandCursor : pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
          onPressed: mouse => {
            tile.forceActiveFocus();
            origin = mapToItem(map, mouse.x, mouse.y);
            from = Qt.point(tile.box.x, tile.box.y);
            moved = false;
          }
          onPositionChanged: mouse => {
            if (!pressed || !arrange.movable) return;
            const at = mapToItem(map, mouse.x, mouse.y), dx = at.x - origin.x, dy = at.y - origin.y;
            if (!moved && Math.abs(dx) + Math.abs(dy) < 4) return;
            moved = map.dragging = true;
            const reach = mouse.modifiers & Qt.AltModifier ? 0 : Style.space(8) / map.zoom;
            const spot = Geometry.snap(arrange.rects, tile.box.name, from.x + dx / map.zoom, from.y + dy / map.zoom, reach);
            arrange.move(tile.box.name, spot.x, spot.y);
            map.lines = spot;
          }
          onReleased: mouse => {
            if (moved && arrange.draft && !(mouse.modifiers & Qt.AltModifier))
              arrange.draft = Geometry.attach(arrange.draft, tile.box.name);
            finish();
          }
          onCanceled: {
            if (moved) arrange.move(tile.box.name, from.x, from.y);
            finish();
          }
          function finish() {
            moved = map.dragging = false;
            map.lines = null;
          }
        }
      }
    }
    Rectangle {
      visible: map.lines?.lineX != null
      x: Math.round(map.originX + (map.lines?.lineX || 0) * map.zoom)
      width: 1
      height: parent.height
      z: 2
      color: page.download
    }
    Rectangle {
      visible: map.lines?.lineY != null
      y: Math.round(map.originY + (map.lines?.lineY || 0) * map.zoom)
      height: 1
      width: parent.width
      z: 2
      color: page.download
    }
  }
  Ink {
    width: parent.width
    visible: !!api.layoutMovable
    text: arrange.problem ? "󰀪  " + page.t(arrange.problem) : page.t("arrangeHint")
    color: arrange.problem ? page.warning : page.dim
    font.pixelSize: Style.font.bodySmall
    wrapMode: Text.Wrap
  }
  RowLayout {
    visible: !!api.layoutMovable && !!arrange.rect
    width: parent.width
    spacing: Style.space(4)
    Coordinate { axis: "x" }
    Coordinate { axis: "y"; Layout.leftMargin: Style.space(6) }
    Item { Layout.fillWidth: true }
    Repeater {
      model: ["left", "above", "below", "right"]
      Key {
        required property string modelData
        required property int index
        glyph: true
        text: ["󰁍", "󰁝", "󰁅", "󰁔"][index]
        tip: page.t(["leftSide", "above", "below", "rightSide"][index])
        enabled: arrange.movable
        onClicked: arrange.draft = Geometry.place(arrange.rects, arrange.chosen, modelData)
      }
    }
    Rectangle {
      Layout.preferredWidth: 1
      Layout.preferredHeight: Style.space(18)
      Layout.leftMargin: Style.space(4)
      Layout.rightMargin: Style.space(4)
      color: Qt.alpha(page.ink, .2)
    }
    Repeater {
      model: 3
      Key {
        required property int index
        readonly property bool beside: arrange.next?.beside ?? true
        glyph: true
        text: (beside ? ["󱇇", "󱇆", "󱇅"] : ["󱇂", "󱇃", "󱇄"])[index]
        tip: page.t((beside ? ["alignTop", "alignMiddle", "alignBottom"] : ["alignLeft", "alignCenter", "alignRight"])[index]).arg(arrange.next?.rect.name || "")
        enabled: arrange.movable && !!arrange.next
        onClicked: arrange.draft = Geometry.align(arrange.rects, arrange.chosen, index)
      }
    }
  }
  RowLayout {
    visible: arrange.dirty || arrange.undoable
    width: parent.width
    spacing: Style.space(6)
    Ink {
      Layout.fillWidth: true
      text: arrange.dirty ? page.t("unapplied") : page.t("applied")
      color: arrange.dirty ? page.accent : page.dim
    }
    Key {
      iconText: "󰕌"
      text: page.t(arrange.dirty ? "discard" : "undo")
      enabled: !arrange.locked
      onClicked: arrange.dirty ? arrange.draft = null : arrange.send(Geometry.copy(arrange.before))
    }
    Key {
      id: apply
      visible: arrange.dirty
      enabled: arrange.dirty && arrange.movable && arrange.problem !== "overlap"
      iconText: "󰄬"
      text: page.t("apply")
      bordered: true
      onClicked: arrange.send(Geometry.normalize(arrange.draft))
    }
  }
}
