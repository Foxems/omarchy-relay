<p align="center">
  <img src="assets/hero.webp" width="100%" alt="Relay · Omarchy Plugins No. 04 by Foxems">
</p>

<p align="center">
  <b>Five panels for the Omarchy bar.</b><br>
  Check your headphones, pause a player in 30 minutes or see which agent runs out first.<br>
  Click the three sliders to choose which panels to keep.
</p>

<p align="center">
  <a href="#install">Install</a> · <a href="#bluetooth-and-music">Bluetooth &amp; music</a> · <a href="#network-and-displays">Network &amp; displays</a> · <a href="#agents">Agents</a> · <a href="#restore">Restore</a>
</p>

<p align="center">
  <a href="preview.webp"><img src="preview.webp" width="100%" alt="Relay music controls, agent allowances and network throughput"></a><br>
  <sub>Rendered with sample data. Your panels follow your Omarchy theme.</sub>
</p>

## Install

Relay targets **Omarchy 4.6.1**. Start with the **built-in Omarchy bar**. Omarchy gives one plugin one replacement target, so Relay registers as a bar option and uses the installed Omarchy bar to draw your existing layout. It cannot run alongside another replacement bar.

```sh
omarchy plugin install https://github.com/Foxems/omarchy-relay.git --enable
```

Open the **three sliders** at the right end of the bar. All five replacements start enabled. Choose **Stock** or **Relay** beside a panel, or use **All stock** and **All Relay** to change all five. Settings live in `bar.relay` in `~/.config/omarchy/shell.json`.

<p align="center">
  <a href="assets/relay.webp"><img src="assets/relay.webp" width="47%" alt="Panel choices, Wi-Fi name privacy and provider refresh settings"></a>
</p>

- Bluetooth, Network, Displays and Agents use their original positions. If you removed an icon, put it back with e.g. `omarchy bar put omarchy.bluetooth --section right`.
- Music uses the existing media slot or appears beside the sliders if there wasn't one. Without a configured media slot, switching off Relay Music removes the added icon.
- The two extra icons are temporary. To give Music a permanent position, place `omarchy.media` in your layout. Relay leaves other widgets and the dock in place.
- Use **Tab** to move between controls, **Space** to activate, **← / →** to switch adjacent panels or adjust a focused slider, **Page Up / Down** to scroll and **Esc** to close. The top-right action opens the original panel for advanced controls. English and Czech are included.

## Bluetooth and music

<p align="center">
  <a href="assets/bluetooth.webp"><img width="48%" src="assets/bluetooth.webp" alt="Connected accessories, batteries, audio output and saved devices"></a>
  <a href="assets/media.webp"><img width="48%" src="assets/media.webp" alt="Player selection, seek, volume, shuffle, repeat and sleep timer"></a>
</p>

**Bluetooth** separates connected devices from saved ones. Battery readings appear when BlueZ reports them. **Use for audio** switches to a detected PipeWire output. Click **Pair &amp; manage** for nearby devices and pairing removal. Right-click the bar icon to toggle Bluetooth.

**Music** works with MPRIS players. Choose a player, drag the timeline, skip ten seconds, adjust player volume or change repeat mode. Controls depend on what each player supports. Right-click the note to play or pause.

**Pause after** sets one timer across displays. The timer follows the player you chose even if you switch sources. Closing the panel keeps it running. Restarting the shell or disabling Relay clears it.

## Network and displays

<p align="center">
  <a href="assets/network.webp"><img width="48%" src="assets/network.webp" alt="Transfer rates, peak, average and totals with addresses hidden"></a>
  <a href="assets/monitor.webp"><img width="48%" src="assets/monitor.webp" alt="Two screens with presets for brightness, scale, refresh rate and text size"></a>
</p>

**Network** samples Linux interface counters once a second while open. When Ethernet and Wi-Fi are both connected, select the interface to inspect. The graph, peak and average cover up to 36 samples. Totals come from the interface's own counters and may reset when it restarts. These readings measure local traffic, including transfers within your LAN.

**Reveal IP** reads local interface addresses. Close the panel to hide them again. Copying sends them to your clipboard and possibly its history. **Wi-Fi &amp; IP** opens the original network manager, where addresses can be visible. The Wi-Fi QR action can expose credentials. Turn on **Hide Wi-Fi name** before sharing your screen. Speed tests are optional and use network data. Omarchy's own network checks still run.

**Displays** starts on the focused screen. Select another output to change its brightness, scale or refresh rate. Available controls depend on the display and the modes reported by Omarchy. Text size applies across the desktop. Open **Layout** for positioning, resolution and rotation.

## Agents

<p align="center"><a href="assets/agents.webp"><img width="47%" src="assets/agents.webp" alt="Codex, Factory and Claude remaining allowances with reset countdowns"></a></p>

Choose **Remaining** or **Used** to change all meters together. The arrow shows time to reset. A warning color marks windows at 90% usage or more. **Accounts** opens the native agent manager. Relay reads the same provider records as Omarchy and keeps its normal collector schedule.

Three extra integrations are built in. They need **Python 3** and API keys in the environment inherited by the Omarchy shell.

| Provider | Environment variable | Reading |
| --- | --- | --- |
| Factory / Droid | `FACTORY_API_KEY` | Standard, Core and Premium rate windows when available, or legacy subscription allowances |
| Tavily | `TAVILY_API_KEY` | Account plan usage and limit |
| Firecrawl | `FIRECRAWL_API_KEY` | Team credits relative to the plan and the billing period end |

Use your session's secret manager to supply keys to the shell. A variable exported only in a terminal after the shell started won't reach it. Keep keys out of shell.json, screenshots and this checkout.

**Extra quotas** queries only configured services. **Refresh** also asks Omarchy to update its own providers. Automatic checks on opening Agents are off by default. Extra readings are discarded when the overview closes. Relay sends each key only to its corresponding HTTPS API, refuses redirects, caps responses at 256 KiB and never imports browser cookies. Factory's endpoints are unofficial and may change. A missing reading is not a zero balance.

See [Factory API notes](https://github.com/steipete/CodexBar/blob/main/docs/factory.md), [Tavily usage](https://docs.tavily.com/documentation/api-reference/endpoint/usage) and [Firecrawl credits](https://docs.firecrawl.dev/api-reference/endpoint/credit-usage).

## Updating from 1.0

Relay 1.1 uses Omarchy’s configured font and corners, compact rows and the same meter colors as Taskline. If only Relay icons load on activation, it requests one registry refresh without changing the background. After updating, if the old numbered headers are still visible, run `omarchy restart shell` once to clear the QML cache. This closes open shell panels.

## Restore

| Action | Command |
| --- | --- |
| Update | `omarchy plugin update foxems.relay` |
| Restore the built-in bar | `omarchy plugin disable foxems.relay` |
| Re-enable | `omarchy plugin enable foxems.relay` |
| Uninstall | `omarchy plugin remove foxems.relay` |

The per-panel preferences remain in `bar.relay`. A full bar replacement depends on Omarchy's installed QML interfaces. After an incompatible shell update, disable Relay to return to the stock bar.

## Development

Run `omarchy plugin validate .` and `python3 -B -m unittest discover tests`. Run `bash tests/render.sh` for six offscreen sample views. The script prints the temporary output directory. With Sway installed, `bash tests/bar.sh` uses a separate headless compositor to exercise icon clicks, the native Network handoff and restoration. Set `LATE=1` to simulate a missing initial registry and verify that Relay requests exactly one rescan. The harness does not enable Relay on your desktop.

<p align="center"><sub><a href="https://github.com/Foxems/omarchy-plugins">Omarchy Plugins by Foxems</a> · MIT · Built on Omarchy</sub></p>
