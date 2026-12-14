import QtQuick
import Quickshell
import qs.Commons
import qs.Commons as C

Item {
  id: root
  required property var candidates
  property string fallback: "󰕾"
  implicitWidth: Style.space(24)
  implicitHeight: implicitWidth
  Image {
    id: icon
    anchors.fill: parent
    fillMode: Image.PreserveAspectFit
    sourceSize: Qt.size(width, height)
    source: {
      const aliases = {"brave": "brave-desktop", "brave-browser": "brave-desktop", "steamwebhelper": "steam", "firefox-bin": "firefox", "chrome": "google-chrome"};
      for (const name of root.candidates) {
        if (!name || !/^[\w. +()-]{1,100}$/.test(name))
          continue;
        const key = name.toLowerCase();
        const entry = DesktopEntries.byId(key) || DesktopEntries.heuristicLookup(name);
        const alias = Object.hasOwnProperty.call(aliases, key) ? aliases[key] : key;
        const path = Quickshell.iconPath(alias, true) || (entry?.icon ? Quickshell.iconPath(entry.icon, true) : "");
        if (path)
          return path;
      }
      return "";
    }
  }
  Ink {
    anchors.centerIn: parent
    text: root.fallback
    font.pixelSize: parent.height * .82
    color: C.Color.accent
    visible: icon.status !== Image.Ready
  }
}
