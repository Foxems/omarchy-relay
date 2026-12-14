<p align="center">
  <img src="assets/hero.webp" width="100%" alt="Relay · Omarchy Plugins No. 04 by Foxems">
</p>

<p align="center">
  <b>Six panels for the Omarchy bar.</b><br>
  Turn down a browser tab’s audio stream, pair headphones, or see where today’s tokens went.<br>
  Click the three sliders to choose which panels to keep.
</p>

<p align="center">
  <a href="#install">Install</a> · <a href="#settings">Settings</a> · <a href="#audio-and-bluetooth">Audio &amp; Bluetooth</a> · <a href="#music">Music</a> · <a href="#network-and-displays">Network &amp; displays</a> · <a href="#agents">Agents</a> · <a href="#restore">Restore</a>
</p>

<p align="center">
  <a href="preview.webp"><img src="preview.webp" width="100%" alt="Relay app mixer, agent allowances and network throughput"></a><br>
  <sub>Rendered with sample data. Your panels follow your Omarchy theme.</sub>
</p>

## Install

Relay **1.3.1** targets **Omarchy 4.6.1**. Start with the **built-in Omarchy bar**. Relay uses the installed bar to draw your existing layout and substitutes individual panels in memory. It cannot run alongside another replacement bar.

**Dependencies:** Omarchy's installed Quickshell panels and CLI helpers, PipeWire for audio, BlueZ for Bluetooth, NetworkManager and `ip` (iproute2) for network controls, and Hyprland for display settings. Music needs an MPRIS player. Only optional extra quotas require Python 3 and provider API keys. No separate daemon or installer runs.

```sh
omarchy plugin install https://github.com/Foxems/omarchy-relay.git --enable
```

After an update, if the old panels still appear, run `omarchy restart shell` once. A plugin rescan alone can leave the previous bar in memory.

## Settings

Open the **three sliders** at the right end of the bar. Choose **Stock** or **Relay** beside each panel, or switch all six together. All six default to Relay. Upgrading from 1.1 keeps the previous five choices and enables Audio. Choose **Stock** beside Audio to keep the original mixer.

<p align="center">
  <a href="assets/relay.webp"><img src="assets/relay.webp" width="55%" alt="Six panel choices and five preferences under the sliders icon"></a>
</p>

- **Preferences** controls mixer icons, the initial network unit, Wi-Fi name privacy, exact token counts and extra quota checks. Settings live in `bar.relay` in `~/.config/omarchy/shell.json`.
- Bluetooth, Audio, Network, Displays and Agents use their original positions. If an icon is **Off bar**, put it back with e.g. `omarchy bar put omarchy.audio --section right`.
- Music uses the existing media slot or appears beside the sliders if there wasn't one. Without a configured media slot, switching off Relay Music removes the added icon.
- The two extra icons are temporary. To give Music a permanent position, place `omarchy.media` in your layout. Relay leaves other widgets and the dock in place.
- Use the tabs at the top to change pages without leaving Relay. **Esc** returns to the overview, then closes the panel. **Tab** moves between controls, **Space** activates, **← / →** switches adjacent panels or adjusts a focused slider, and **Page Up / Down** scrolls. English and Czech are included.

## Audio and Bluetooth

<p align="center">
  <a href="assets/audio.webp"><img width="48%" src="assets/audio.webp" alt="Output, microphone and three playback streams with volume and mute controls"></a>
  <a href="assets/bluetooth.webp"><img width="48%" src="assets/bluetooth.webp" alt="Connected accessories, batteries, audio output and saved devices"></a>
</p>

**Audio** shows the active output and microphone. Use the chevron to switch devices or the speaker and microphone buttons to mute them independently. Below them, each PipeWire playback stream has its own mute and volume controls. One app can expose several streams. Above 100% the slider turns amber; amplification can distort sound. Icons come from local desktop entries and the icon theme, with a speaker fallback. [**Devices**](assets/devices.webp) lists all available inputs and outputs in the same popup.

**Bluetooth** → **Find devices** starts a 30-second scan. Put your accessory in pairing mode, verify its name and address, then choose **Pair**. Relay uses Omarchy’s pairing command. Close the panel or choose **Stop scan** to finish early. Battery readings appear when BlueZ reports them. **Use for audio** selects a detected PipeWire output. [**Manage**](assets/manage.webp) shows device addresses and lets you forget a pairing after confirmation. Right-click the bar icon to toggle Bluetooth.

## Music

<p align="center"><a href="assets/media.webp"><img width="52%" src="assets/media.webp" alt="Player selection, seek, volume, shuffle, repeat and sleep timer"></a></p>

The record shows the active MPRIS player’s icon. Drag the timeline, check the remaining time, skip ten seconds or mute just this player. Shuffle, repeat and volume depend on the player. The source picker appears when there’s more than one player. Right-click the note to play or pause.

**Pause after** sets one timer across displays. The timer follows the player you chose even if you switch sources. Closing the panel keeps it running. Restarting the shell or disabling Relay clears it.

## Network and displays

<p align="center">
  <a href="assets/network.webp"><img width="48%" src="assets/network.webp" alt="Transfer rates, peak, average and totals with addresses hidden"></a>
  <a href="assets/monitor.webp"><img width="48%" src="assets/monitor.webp" alt="Two screens with presets for brightness, scale, refresh rate and text size"></a>
</p>

**Network** samples Linux interface counters once a second while open. Choose Ethernet or Wi-Fi when both are connected. Click **B/s** or **Mbps** to switch units. Download and upload are scaled **independently** to their own peaks over the last 36 samples. **Since open** starts at the first sample for the selected interface. **Interface totals** include earlier traffic and may reset when the interface restarts. Both include LAN transfers.

**Wi-Fi &amp; IP** shows the default route, latency, packet loss, DNS presets and nearby Wi-Fi networks. Join, disconnect or forget a network here. Custom DNS opens Omarchy’s terminal editor. **Reveal IP** shows addresses until you switch pages or close the panel. Copying sends them to your clipboard and possibly its history. Wi-Fi QR can expose credentials. Turn on **Hide Wi-Fi name** before sharing your screen. Speed tests run inline on the default route and use network data. Omarchy’s own network checks still run.

**Displays** starts on the focused screen. Select an output on the scaled map or in the list. The list shows physical resolution, refresh rate and pixel density when available. **Workspace** is the logical size after scaling and rotation. Position is in desktop coordinates. Diagonal is calculated from the reported physical dimensions. Choose brightness, resolution, scale or refresh rate from the supported options. Text size applies across the desktop. Open **Layout** to reposition screens.

<p align="center">
  <a href="assets/connections.webp"><img width="48%" src="assets/connections.webp" alt="Wi-Fi networks, latency, packet loss and DNS"></a>
  <a href="assets/layout.webp"><img width="48%" src="assets/layout.webp" alt="Screen positioning, rotation and physical details"></a>
</p>

## Agents

<p align="center">
  <a href="assets/agents.webp"><img width="48%" src="assets/agents.webp" alt="Provider quota windows with reset countdowns"></a>
  <a href="assets/tokens.webp"><img width="48%" src="assets/tokens.webp" alt="Seven days of token usage and each provider’s share of a selected day"></a>
</p>

**Tokens** shows up to seven days from Omarchy’s local usage records. Click a bar or date to see that day’s breakdown. Click it again to return to today. **Exact counts** switches between compact and grouped numbers. Provider-wide totals count once even when multiple accounts have separate quota windows. Token share is not a percentage of subscription allowance.

Choose **Remaining** or **Used** to change all meters together. The arrow shows time to reset. A warning color marks windows at 90% usage or more. [**Accounts**](assets/accounts.webp) lets you choose the default, launch a specific agent, add a provider, switch accounts or sign out. Provider authentication can open a browser or terminal. Relay reads the same provider records as Omarchy and keeps its normal collector schedule.

Three extra integrations are built in. They need **Python 3** and API keys in the environment inherited by the Omarchy shell.

| Provider | Environment variable | Reading |
| --- | --- | --- |
| Factory / Droid | `FACTORY_API_KEY` | Standard, Core and Premium rate windows when available, or legacy subscription allowances |
| Tavily | `TAVILY_API_KEY` | Account plan usage and limit |
| Firecrawl | `FIRECRAWL_API_KEY` | Team credits relative to the plan and the billing period end |

Use your session's secret manager to supply keys to the shell. A variable exported only in a terminal after the shell started won't reach it. Keep keys out of shell.json, screenshots and this checkout.

**Extra quotas** queries only configured services. **Refresh** also asks Omarchy to update its own providers. Automatic checks on opening Agents are off by default. Extra readings are discarded when the overview closes. Relay sends each key only to its corresponding HTTPS API, refuses redirects, caps responses at 256 KiB and never imports browser cookies. Factory's endpoints are unofficial and may change. A missing reading is not a zero balance.

See [Factory API notes](https://github.com/steipete/CodexBar/blob/main/docs/factory.md), [Tavily usage](https://docs.tavily.com/documentation/api-reference/endpoint/usage) and [Firecrawl credits](https://docs.firecrawl.dev/api-reference/endpoint/credit-usage).

## Restore

| Action | Command |
| --- | --- |
| Update | `omarchy plugin update foxems.relay` |
| Restore the built-in bar | `omarchy plugin disable foxems.relay` |
| Re-enable | `omarchy plugin enable foxems.relay` |
| Uninstall | `omarchy plugin remove foxems.relay` |

The per-panel preferences remain in `bar.relay`. A full bar replacement depends on Omarchy's installed QML interfaces. After an incompatible shell update, disable Relay to return to the stock bar.

## Development

Run `omarchy plugin validate .` and `python3 -B -m unittest discover tests`. Run `bash tests/render.sh` for thirteen offscreen sample views. The script prints the temporary output directory. `bash tests/artwork.sh` regenerates the WebP images with ImageMagick and librsvg. With Sway installed, `bash tests/bar.sh` uses a separate headless compositor to exercise icon clicks, verify management stays in Relay and test stock restoration. Set `LATE=1` to simulate a missing initial registry and verify that Relay requests exactly one rescan. The harness does not enable Relay on your desktop.

<p align="center"><sub><a href="https://github.com/Foxems/omarchy-plugins">Omarchy Plugins by Foxems</a> · MIT · Built on Omarchy</sub></p>
