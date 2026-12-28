import QtQuick
import QtQuick.Controls
import qs.Commons
import qs.Commons as C

// A slider that also answers the wheel. A page scrolling past under a resting
// pointer must not change it, so it listens only once the wheel has been still.
Slider {
  id: slider
  property color tone: C.Color.accent
  property int notch: 5
  readonly property bool hot: hovered || pressed || visualFocus
  from: 0
  to: 100
  stepSize: 1
  hoverEnabled: true
  implicitHeight: Style.space(24)
  leftPadding: 0
  rightPadding: leftPadding
  // Follows a drag exactly, and glides when the value jumps on its own.
  property real drawn: position
  Behavior on drawn {
    id: glide
    enabled: !slider.pressed && Math.abs(glide.targetValue - slider.drawn) * slider.width > 4
    NumberAnimation { duration: Style.duration(160); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut }
  }
  background: Rectangle {
    x: slider.leftPadding
    y: (slider.height - height) / 2
    width: slider.availableWidth
    height: Style.space(4)
    radius: Style.cornerRadius
    color: Qt.alpha(C.Color.popups.text, slider.hot ? .2 : .12)
    Behavior on color { ColorAnimation { duration: Style.duration(120); easing.type: Easing.OutCubic } }
    Rectangle {
      width: slider.drawn * parent.width
      height: parent.height
      radius: parent.radius
      color: slider.tone
    }
  }
  handle: Rectangle {
    x: slider.leftPadding + (slider.mirrored ? 1 - slider.drawn : slider.drawn) * (slider.availableWidth - width)
    y: (slider.height - height) / 2
    width: Style.space(slider.hot ? 9 : 7)
    height: Style.space(slider.hot ? 16 : 14)
    radius: Style.cornerRadius
    color: C.Color.popups.text
    Behavior on width { NumberAnimation { duration: Style.duration(100); easing.type: Easing.OutCubic } }
    Behavior on height { NumberAnimation { duration: Style.duration(100); easing.type: Easing.OutCubic } }
  }
  property bool armed: false
  property real wheelRest: 0
  function turn(delta) {
    const wheel = Util.wheelSteps(wheelRest, delta);
    wheelRest = wheel.remainder;
    if (!wheel.steps) return;
    // increase() moves the slider without replacing the binding on its value.
    for (let i = 0; i < Math.abs(wheel.steps) * notch; i++)
      wheel.steps > 0 ? increase() : decrease();
    moved();
  }
  onHoveredChanged: {
    armed = false;
    wheelRest = 0;
    hovered ? arm.restart() : arm.stop();
  }
  Timer { id: arm; interval: 220; onTriggered: slider.armed = true }
  WheelHandler {
    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
    target: null
    onWheel: event => {
      if (!slider.armed || !event.angleDelta.y) {
        if (!slider.armed) arm.restart();
        event.accepted = false;
        return;
      }
      slider.turn(event.angleDelta.y);
    }
  }
}
