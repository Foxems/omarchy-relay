<p align="center">
  <img src="assets/hero.webp" width="100%" alt="Relay · Omarchy Plugins No. 04 by Foxems">
</p>

<p align="center">
  <b>Eight panels for the Omarchy bar.</b><br>
  See when the rain starts, find an hour that suits Tokyo, or turn down a browser tab’s audio stream.<br>
  Click the three sliders to choose which panels to keep.
</p>

<p align="center">
  <a href="#install">Install</a> · <a href="#settings">Settings</a> · <a href="#audio-and-bluetooth">Audio &amp; Bluetooth</a> · <a href="#music">Music</a> · <a href="#network-and-displays">Network &amp; displays</a> · <a href="#agents">Agents</a> · <a href="#weather-and-world-clock">Weather &amp; world clock</a> · <a href="#restore">Restore</a>
</p>

<p align="center">
  <a href="preview.webp"><img src="preview.webp" width="100%" alt="Relay hourly forecast, world clock planner and app mixer"></a><br>
  <sub>Rendered with sample data. Your panels follow your Omarchy theme.</sub>
</p>

## Install

Relay **1.5.0** targets **Omarchy 4.6.1**. Start with the **built-in Omarchy bar**. Relay uses the installed bar to draw your existing layout and substitutes individual panels in memory. It cannot run alongside another replacement bar.

**Dependencies:** Omarchy's installed Quickshell panels and CLI helpers, PipeWire for audio, BlueZ for Bluetooth, NetworkManager and `ip` (iproute2) for network controls, and Hyprland for display settings. Music needs an MPRIS player. Only optional extra quotas require Python 3 and provider API keys. No separate daemon or installer runs.

```sh
omarchy plugin install https://github.com/Foxems/omarchy-relay.git --enable
```

After an update, if the old panels still appear, run `omarchy restart shell` once. A plugin rescan alone can leave the previous bar in memory.

## Settings

Open the **three sliders** at the right end of the bar. Use the switch beside each panel to choose Relay or Omarchy’s own panel, or change all eight together. All eight default to Relay. Upgrading from 1.4 keeps your choices and turns on Weather and World clock. Switch either one off to keep Omarchy’s own.

<p align="center">
  <a href="assets/relay.webp"><img src="assets/relay.webp" width="55%" alt="Eight panel choices and six preferences under the sliders icon"></a>
</p>

- **Preferences** controls the temperature and world clock time in the bar, mixer icons, the initial network unit, Wi-Fi name privacy, exact token counts and extra quota checks. Settings live in `bar.relay` in `~/.config/omarchy/shell.json`.
- Bluetooth, Audio, Network, Displays, Agents, Weather and World clock use their original positions. If an icon is **Off bar**, put it back with e.g. `omarchy bar put omarchy.audio --section right`.
- Music uses the existing media slot or appears beside the sliders if there wasn't one. Without a configured media slot, switching off Relay Music removes the added icon.
- The two extra icons are temporary. To give Music a permanent position, place `omarchy.media` in your layout. Relay leaves other widgets and the dock in place.
- Use the tabs at the top to change pages without leaving Relay. **Esc** returns to the overview, then closes the panel. **Tab** moves between controls, **Space** activates, **← / →** switches adjacent panels or adjusts a focused slider, and **Page Up / Down** scrolls. English and Czech are included.

## Audio and Bluetooth

<p align="center">
  <a href="assets/audio.webp"><img width="48%" src="assets/audio.webp" alt="Output, microphone and three playback streams with volume and mute controls"></a>
  <a href="assets/bluetooth.webp"><img width="48%" src="assets/bluetooth.webp" alt="Connected accessories, batteries, audio output and saved devices"></a>
</p>

**Audio** shows the active output and microphone. Use the chevron to switch devices or the speaker and microphone buttons to mute them independently. Below them, each PipeWire playback stream has its own mute and volume controls. One app can expose several streams. Click a stream’s percentage to set it to 100%. Above that the slider turns amber; amplification can distort sound. Icons come from local desktop entries and the icon theme, with a speaker fallback. [**Devices**](assets/devices.webp) lists all available inputs and outputs in the same popup.

**Bluetooth** → **Find devices** starts a 30-second scan. Put your accessory in pairing mode, verify its name and address, then choose **Pair**. Relay uses Omarchy’s pairing command. Close the panel or choose **Stop scan** to finish early. Battery readings appear when BlueZ reports them. **Use for audio** selects a detected PipeWire output. [**Manage**](assets/manage.webp) shows device addresses and lets you forget a pairing after confirmation. Right-click the bar icon to toggle Bluetooth.

## Music

<p align="center"><a href="assets/media.webp"><img width="52%" src="assets/media.webp" alt="Player selection, seek, volume, shuffle, repeat and sleep timer"></a></p>

The active track’s artwork appears when the player provides it, otherwise a record with the player’s icon. Artwork addresses can be remote, so showing one may fetch it from the player’s service. Drag the timeline, check the remaining time, skip ten seconds or mute just this player. Shuffle, repeat and volume depend on the player. The source picker appears when there’s more than one player. Right-click the note to play or pause.

**Pause after** sets one timer across displays. The timer follows the player you chose even if you switch sources. Closing the panel keeps it running. Restarting the shell or disabling Relay clears it.

## Network and displays

<p align="center">
  <a href="assets/network.webp"><img width="48%" src="assets/network.webp" alt="Transfer rates, peak, average and totals with addresses hidden"></a>
  <a href="assets/monitor.webp"><img width="48%" src="assets/monitor.webp" alt="Two screens with presets for brightness, scale, refresh rate and text size"></a>
</p>

**Network** samples Linux interface counters once a second while open. Choose Ethernet or Wi-Fi when both are connected. Click **B/s** or **Mbps** to switch units. Download and upload are scaled **independently** to their own peaks over the last 36 samples. **Since open** starts at the first sample for the selected interface. **Interface totals** include earlier traffic and may reset when the interface restarts. Both include LAN transfers.

**Wi-Fi &amp; IP** shows the default route, latency, packet loss, DNS presets and nearby Wi-Fi networks. Join, disconnect or forget a network here. Custom DNS opens Omarchy’s terminal editor. **Reveal IP** shows addresses until you switch pages or close the panel. Copying sends them to your clipboard and possibly its history. Wi-Fi QR can expose credentials. Turn on **Hide Wi-Fi name** before sharing your screen. Speed tests run inline on the default route and use network data. Omarchy’s own network checks still run.

**Displays** starts on the focused screen. Select an output in the list, then choose brightness, resolution, refresh rate or scale from the supported options. Text size applies across the desktop. After a resolution or refresh rate change, choose **Keep** within 15 seconds or Relay restores the previous mode, scale and positions, even if the panel has closed.

**Layout** edits a draft of the arrangement. Nothing moves until you choose **Apply**, and **Undo** brings the previous arrangement back.

- Drag a screen. It snaps to the edges and centers of the others and always lands touching one. Hold **Alt** to place it freely.
- Type exact **X** and **Y** coordinates, or nudge the selected screen with the arrow keys: 1 px, or 10 px with **Shift**.
- Use the arrows to move a screen to one side of the others, and the align buttons to line up its edges or center with its neighbor.
- **Identify** shows each number on its screen for three seconds.

Coordinates are logical pixels, after scaling and rotation. Overlapping screens can’t be applied, and a gap shows a warning. Applying shifts the whole layout to start at 0, 0. Arrangements are saved by Omarchy’s own monitor command.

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

## Weather and world clock

<p align="center">
  <a href="assets/weather.webp"><img width="48%" src="assets/weather.webp" alt="Current conditions, a 24-hour temperature and rain chart, and seven days"></a>
  <a href="assets/clock.webp"><img width="48%" src="assets/clock.webp" alt="Five cities lined up against the hours of one day"></a>
</p>

**Weather** shows the conditions and temperature in the bar. Open it to see when rain or snow is likely to start or stop, the next 24 hours, wind, humidity, UV, sunrise and seven days. Point at the chart to read an hour, or focus it and use **← / →**. Times are local to the place shown. [**Location**](assets/location.webp) searches for a city, returns to automatic detection and switches between °C and °F. Middle- or right-click the icon to refresh.

The place is Omarchy’s own weather location. The bar icon keeps Omarchy’s refresh schedule. Opening the panel sends the coordinates to [Open-Meteo](https://open-meteo.com/) over HTTPS for the longer forecast, at most once every ten minutes unless you choose **Refresh**. City searches go to its geocoder.

**World clock** lines up every city against the 24 hours of your day. Bright hours are working hours (9–17), dim ones are awake (7–22).

- Drag along any row, or use **−1 h** and **+1 h**, to see all the clocks at another time. **Now** or **Esc** returns.
- The button in the middle finds the longest stretch when the most cities are awake while you are too. Click to jump there.
- The copy button puts the times and dates shown on your clipboard.
- Click the small globe for Omarchy’s [spinnable globe](assets/globe.webp).

[**Cities**](assets/cities.webp) adds, reorders and removes cities, names the people there and pins one city’s time to the bar. If another widget already shows the time, switch off **World clock time in the bar** there or in Relay’s preferences; the icon stays. **I’m here** changes where home is. If that city is in another time zone it also changes this computer’s time zone, so Relay asks for a second click. Cities stay in Omarchy’s own world clock settings and are there if you switch back. Hover over the icon to read them without opening the panel. `@github` handles are looked up on GitHub, as in Omarchy’s panel.

## Restore

| Action | Command |
| --- | --- |
| Update | `omarchy plugin update foxems.relay`, then `omarchy restart shell` |
| Restore the built-in bar | `omarchy plugin disable foxems.relay` |
| Re-enable | `omarchy plugin enable foxems.relay` |
| Uninstall | `omarchy plugin remove foxems.relay` |

Restart the shell after updating. A running shell can keep drawing the previous version. The per-panel preferences remain in `bar.relay`. A full bar replacement depends on Omarchy's installed QML interfaces. After an incompatible shell update, disable Relay to return to the stock bar.

## Development

Run `omarchy plugin validate .` and `python3 -B -m unittest discover tests`. `node tests/test_geometry.js` checks the arrangement math and `node tests/test_time.js` the forecast parser and time planner. Run `bash tests/render.sh` for eighteen offscreen sample views, a run through arranging displays, and one through shifting clocks and editing cities. The script prints the temporary output directory. `bash tests/artwork.sh` regenerates the WebP images with ImageMagick and librsvg. `REVERT=1 bash tests/bar.sh` rejects a refresh rate through the real display backend. With Sway installed, `bash tests/bar.sh` uses a separate headless compositor to exercise icon clicks, verify management stays in Relay and test stock restoration. Set `LATE=1` to simulate a missing initial registry and verify that Relay requests exactly one rescan. The harness does not enable Relay on your desktop.

<p align="center"><sub><a href="https://github.com/Foxems/omarchy-plugins">Omarchy Plugins by Foxems</a> · MIT · Built on Omarchy</sub></p>
