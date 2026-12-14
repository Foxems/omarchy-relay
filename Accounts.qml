import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Ui

Column {
  id: accounts
  required property var dashboard
  readonly property var api: dashboard.api
  readonly property string stage: api.addStage || ""
  property string removing: ""
  spacing: Style.space(10)
  function t(key) { return dashboard.t(key); }
  component RowBar: RowLayout {
    width: parent.width
    spacing: Style.space(6)
  }
  Timer { id: reset; interval: 5000; onTriggered: accounts.removing = "" }
  RowBar {
    Ink {
      Layout.fillWidth: true
      text: accounts.stage ? api.addProviderEntry?.providerName || t("add") : t("subscriptions")
      font.bold: true
      font.pixelSize: Style.font.subtitle
    }
    Key {
      visible: !accounts.stage
      text: t("instructions")
      onClicked: api.editInstructions()
    }
    Key {
      text: accounts.stage ? t("cancel") : "+  " + t("add")
      bordered: true
      onClicked: {
        accounts.removing = "";
        if (accounts.stage) api.cancelAdd();
        else api.addAccount();
      }
    }
  }
  Repeater {
    model: accounts.stage ? [] : api.providers
    Column {
      id: account
      required property var modelData
      required property int index
      readonly property var provider: modelData
      readonly property var login: provider.account || null
      readonly property string key: provider.lineId || provider.providerId || provider.providerName
      readonly property bool starred: api.starred(provider, login)
      width: accounts.width
      spacing: Style.space(6)
      PanelSeparator {}
      RowBar {
        Key {
          glyph: true
          selected: account.starred
          text: selected ? "󰓎" : "󰓏"
          Accessible.name: t("defaultAgent")
          enabled: !!api.defaultIdFor(account.provider)
          onClicked: api.makeDefault(account.provider, account.login)
        }
        Column {
          Layout.fillWidth: true
          Ink {
            width: parent.width
            font.bold: true
            text: account.provider.providerName + (account.login ? "  ·  " + (account.login.label || "#" + dashboard.num(account.index + 1)) : "")
          }
          Ink {
            width: parent.width
            color: account.starred ? dashboard.good : dashboard.dim
            font.pixelSize: Style.font.bodySmall
            text: [account.provider.tierLabel, account.starred ? t("defaultAgent") : "", account.provider.limitsStale ? t("stale") : ""].filter(Boolean).join("  ·  ")
          }
        }
        Key {
          visible: api.launches(account.provider)
          text: "  " + t("run")
          bordered: true
          onClicked: api.runLine(account.provider)
        }
      }
      Flow {
        width: parent.width
        spacing: Style.space(4)
        Key {
          visible: !!account.login && !account.login.active
          text: t("use")
          onClicked: api.useAccount(account.provider, account.login)
        }
        Key {
          visible: api.supportsSignIn(account.provider)
          text: t("signIn")
          onClicked: api.signInAgain(account.provider, account.login)
        }
        Key {
          visible: !account.provider.localModel && api.forgets(account.provider)
          selected: accounts.removing === account.key
          text: t(selected ? "confirm" : "signOut")
          onClicked: {
            if (selected) {
              accounts.removing = "";
              api.deleteTarget = account.provider;
              api.confirmDelete();
            } else {
              accounts.removing = account.key;
              reset.restart();
            }
          }
        }
      }
    }
  }
  Ink {
    visible: !accounts.stage
    text: t(api.providers.length ? "starHint" : "addHint")
    color: dashboard.dim
    font.pixelSize: Style.font.bodySmall
    width: parent.width
    wrapMode: Text.Wrap
  }
  Flow {
    visible: accounts.stage === "pick"
    width: parent.width
    spacing: Style.space(6)
    Repeater {
      model: accounts.stage === "pick" ? api.addGroup("subscription").concat(api.addGroup("moreSubscriptions"), api.addGroup("provider"), api.addGroup("moreProviders")).filter(p => !p.more && !p.signsInAs) : []
      Key {
        required property var modelData
        text: modelData.providerName
        bordered: true
        enabled: !!api.addChecks[modelData.providerId] || !!modelData.terminalLogin
        onClicked: api.chooseAddProvider(modelData.providerId)
      }
    }
  }
  Ink {
    visible: accounts.stage === "running" || accounts.stage === "error"
    text: (accounts.stage === "error" ? api.addResult : api.addStatus) || ""
    color: accounts.stage === "error" ? dashboard.accent : dashboard.dim
    width: parent.width
    wrapMode: Text.Wrap
  }
  Ink {
    visible: accounts.stage === "running" && !!api.addCode
    text: api.addCode || ""
    font.pixelSize: Style.font.heading
    font.bold: true
  }
  Entry {
    id: entry
    visible: accounts.stage === "name" || (accounts.stage === "running" && !!api.addNeedsPaste)
    placeholderText: t(accounts.stage === "name" ? "label" : "paste")
    echoMode: accounts.stage === "name" ? TextInput.Normal : TextInput.Password
    onVisibleChanged: {
      clear();
      if (visible) forceActiveFocus();
    }
    onAccepted: if (submit.enabled) submit.click()
  }
  RowBar {
    visible: entry.visible || accounts.stage === "running"
    Key {
      id: submit
      visible: entry.visible
      enabled: !!entry.text.trim()
      text: t("continue")
      bordered: true
      onClicked: {
        if (accounts.stage === "name") api.startAdd(entry.text.trim());
        else api.submitPaste(entry.text);
        entry.clear();
      }
    }
    Key {
      visible: !!api.pasteLinkShown
      text: t("paste")
      onClicked: api.openPasteField()
    }
    Key {
      visible: !!api.addUrl && accounts.stage === "running"
      text: t("browser")
      onClicked: api.reopenSignIn()
    }
  }
}
