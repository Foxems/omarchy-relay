import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs.Commons
import qs.Commons as C
import qs.Ui

Column {
  id: quota
  required property var page
  readonly property var api: page.api
  readonly property var relay: page.relay
  function t(key) { return page.t(key); }
  function s(n) { return Style.space(n); }
  function num(v, d = 0) { return page.num(v, d); }
  function pct(v) { return page.pct(v); }
  spacing: s(9)
  property var extras: []
  property bool remaining: true
  property bool history: false
  readonly property bool exact: !!relay.options.exact
  property string day: ""
  property double now: Date.now()
  readonly property var rows: [...api.providers, ...extras]
  // Omarchy splits subscriptions by account but copies provider-wide stats.
  readonly property var tracked: rows.filter((p, i) =>
    (p.todayTotalTokens != null || p.recentDays?.length) &&
    (!p.providerId || rows.findIndex(other => other.providerId === p.providerId) === i))
  readonly property var days: {
    const totals = {};
    for (const provider of tracked)
      for (const d of provider.recentDays || [])
        totals[d.date] = (totals[d.date] || 0) + Number(d.messageCount || 0);
    return Object.keys(totals).sort().slice(-7).map(date => ({date, count: totals[date]}));
  }
  readonly property real today: tracked.reduce((n, p) => n + Number(p.todayTotalTokens || 0), 0)
  readonly property real week: days.reduce((n, d) => n + d.count, 0)
  readonly property real high: Math.max(1, ...days.map(d => d.count))
  readonly property real selectedTotal: day ? days.find(d => d.date === day)?.count || 0 : today
  function tokens(n) {
    if (exact)
      return Number(n).toLocaleString(Qt.locale(C.I18n.formatLocale), "f", 0);
    if (n < 1000)
      return num(n);
    const i = Math.min(3, Math.floor(Math.log10(n) / 3));
    return num(n / Math.pow(1000, i), 2) + ["", "K", "M", "B"][i];
  }
  function daily(p) {
    return day ? p.recentDays?.find(d => d.date === day)?.messageCount : p.todayTotalTokens;
  }
  function reset(stamp) {
    const d = Date.parse(stamp);
    if (!isFinite(d))
      return "";
    const mins = Math.ceil((d - now) / 60000);
    if (mins <= 0)
      return t("stale");
    return (mins >= 1440 ? num(Math.floor(mins / 1440)) + "d " + num(Math.floor(mins / 60) % 24) + "h" : mins >= 60 ? num(Math.floor(mins / 60)) + "h " + num(mins % 60) + "m" : num(mins) + "m");
  }
  Timer {
    interval: 30000
    repeat: true
    running: true
    onTriggered: quota.now = Date.now()
  }
  Process {
    id: check
    command: ["timeout", "15", "python3", "-I", decodeURIComponent(String(Qt.resolvedUrl("quotas.py")).replace(/^file:\/\//, ""))]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          quota.extras = JSON.parse(text);
        } catch (e) {
          quota.extras = [
            {
              providerName: "Relay",
              problem: "unavailable"
            }
          ];
        }
      }
    }
  }
  Component.onCompleted: if (relay.options.autoQuota)
    check.running = true
  Stats {
    visible: quota.tracked.length > 0
    labels: [t("today"), t("week"), t("prompts")]
    values: [quota.tokens(quota.today), quota.days.length ? quota.tokens(quota.week) : "—",
      quota.tracked.some(p => p.hasPromptStats !== false && p.todayPrompts != null)
        ? num(quota.tracked.reduce((n,p) => n + (p.hasPromptStats === false ? 0 : Number(p.todayPrompts || 0)), 0)) : "—"]
  }
  Line {
    Segments {
      labels: [t("left"), t("used")].concat(quota.tracked.length ? [t("tokens")] : [])
      current: quota.history ? 2 : quota.remaining ? 0 : 1
      onPicked: i => {
        quota.history = i === 2;
        if (i < 2) quota.remaining = i === 0;
      }
    }
    Item {
      Layout.fillWidth: true
    }
    Key {
      iconText: "󰑐"
      text: check.running ? "…" : t("refresh")
      enabled: !check.running
      onClicked: {
        api.refreshNow();
        check.running = true;
      }
    }
  }
  component Pair: Line {
    property string label
    property string value
    Ink { text: parent.label; color: page.dim }
    Ink { text: parent.value; Layout.fillWidth: true; horizontalAlignment: Text.AlignRight }
  }
  Column {
    width: parent.width
    spacing: s(6)
    visible: quota.history
    Line {
      Repeater {
        model: quota.days
        Column {
          required property var modelData
          Layout.preferredWidth: 1
          Layout.fillWidth: true
          Rectangle {
            width: parent.width
            height: s(68)
            color: Qt.alpha(page.ink, .04)
            TapHandler { onTapped: dateButton.click() }
            HoverHandler { cursorShape: Qt.PointingHandCursor }
            Rectangle {
              anchors.bottom: parent.bottom
              width: parent.width
              height: parent.height * modelData.count / quota.high
              color: modelData.date === quota.day ? page.accent : Qt.alpha(page.accent, .4)
            }
          }
          Key {
            id: dateButton
            width: parent.width
            text: modelData.date.slice(5).replace("-", "/")
            selected: modelData.date === quota.day
            onClicked: quota.day = selected ? "" : modelData.date
          }
        }
      }
    }
    Line {
      Ink {
 Layout.fillWidth: true; text: (quota.day || t("today")) + "  ·  " + quota.tokens(quota.selectedTotal) }
      Key {
        text: t("exact")
        selected: quota.exact
        onClicked: relay.save("exact", !quota.exact)
      }
    }
    Repeater {
      model: quota.tracked
      Column {
        width: parent.width
        spacing: s(6)
        required property var modelData
        required property int index
        readonly property var count: quota.daily(modelData)
        Pair {
          label: modelData.providerName
          value: count == null ? "—" : quota.tokens(count) + (quota.selectedTotal ? "  ·  " + pct(count / quota.selectedTotal) : "")
        }
        Meter {
          width: parent.width
          fraction: quota.selectedTotal ? (count || 0) / quota.selectedTotal : 0
        }
      }
    }
  }
  Repeater {
    model: quota.history ? [] : quota.rows
    Column {
      width: parent.width
      spacing: s(6)
      required property var modelData
      required property int index
      readonly property var provider: modelData
      readonly property var windows: provider.limits || []
      PanelSeparator {}
      Line {
        Ink {
          Layout.fillWidth: true
          text: provider.providerName + (provider.account ? "  #" + num(quota.rows.slice(0, index + 1).filter(p => p.providerId === provider.providerId).length) : "")
          font.pixelSize: Style.font.subtitle
        }
        Ink {
          visible: provider.todayTotalTokens != null && !provider.account
          text: quota.tokens(provider.todayTotalTokens || 0) + " " + t("tokens").toLowerCase()
          font.pixelSize: Style.font.bodySmall
        }
        Ink {
          text: provider.limitsStale ? t("stale") : (provider.tierLabel || "")
          color: page.dim
          font.pixelSize: Style.font.bodySmall
          Layout.maximumWidth: parent.width * .45
        }
      }
      Repeater {
        model: windows
        Column {
          required property var modelData
          readonly property real used: Number(modelData.percent)
          readonly property bool valid: isFinite(used) && used >= 0 && !(Date.parse(modelData.resetsAt) <= quota.now)
          readonly property real shown: quota.remaining ? Math.max(0, 1 - used) : used
          width: parent.width
          spacing: s(5)
          Line {
            Ink {
              text: modelData.title || modelData.label || t("quota")
              Layout.fillWidth: true
              font.pixelSize: Style.font.body
            }
            Ink {
              text: quota.reset(modelData.resetsAt)
              color: page.dim
              font.pixelSize: Style.font.bodySmall
            }
            Ink {
              Layout.preferredWidth: s(44)
              horizontalAlignment: Text.AlignRight
              text: valid ? pct(shown) : "—"
              color: gauge.tone
            }
          }
          Meter {
            width: parent.width
            id: gauge
            fraction: valid ? shown : 0
            tone: used >= .9 ? page.warning : page.accent
          }
        }
      }
      Pair {
        visible: !!provider.balance
        label: t("balance")
        value: provider.balance ? api.formatMoney(provider.balance.remaining, provider.balance.currency) : ""
      }
      Detail {
        visible: !windows.length && !provider.balance
        text: t(provider.problem || "noQuota")
        wrapMode: Text.Wrap
      }
    }
  }
  Detail {
    visible: !quota.rows.length
    text: t("noAgents")
    wrapMode: Text.Wrap
  }
}
