# MacPanel AI

A free and open-source smart desktop control and monitoring system that turns an Android smartphone into a fullscreen landscape sky-blue control panel for a Mac.

## Project Structure

```text
macpanel/
├── agent/
│   └── mac_agent/          # Python 3.13 macOS agent, USB auto-launcher & local web host
├── apps/
│   ├── mobile_panel/       # Flutter Android fullscreen landscape swipeable control panel
│   └── web_editor/         # Flutter Web visual editor (Layouts & Shortcuts)
├── docs/
│   ├── architecture.md     # System architecture and security principles
│   └── protocol.md         # WebSocket JSON protocol v1 & shared schemas
├── .github/workflows/ci.yml
├── CONTRIBUTING.md
├── LICENSE                 # MIT
└── README.md
```

## Fullscreen Landscape Slides (Android)

Swipe edge-to-edge (no bottom navigation bar):
1. **Wallpaper & Clock** — Sky-blue desk display, wallpaper switcher (`Sky` / `Ice` / `Ocean`), quick status pills, and one-tap **`Connect`** (`USB` or `Wi-Fi` device discovery)
2. **CPU · GPU · Memory** — Real-time gauges including native Apple Silicon GPU % (`ioreg`)
3. **Cores, Trends & Network** — Per-core CPU utilization bars, rolling CPU/RAM trends, and download/upload sparkline
4. **Storage & Battery** — Free GB disk usage, laptop/desktop power card, and AI Health Insight banner
5. **Song & Audio** — Media controls, master volume with `0%–100%` presets, and tap to open **YouTube Music in Chrome**
6. **Shortcut Keys** — Real brand badges (**YouTube**, **YT Music**, **Chrome**, **Spotify**, **Lock Screen**, **Screenshot**, **Dark Mode**, **Mute Mac**), add/edit/remove synced with Mac SQLite
7. **Running Processes** — Live searchable & sortable 2-column grid; tap any process to **Close** or **Force Quit** *(protected macOS processes cannot be killed)*

## One-Tap Connection (No 6-Digit Code Needed!)

- **USB:** Plug in your Android phone (with USB Debugging enabled). The background launcher opens MacPanel AI automatically and sets up the USB tunnel (`127.0.0.1:8765`).
- **Wi-Fi:** Tap **Connect → Wi-Fi** on your phone to discover Macs on the same Wi-Fi network, then tap your Mac.
- On your Mac screen, click **Allow** on the native macOS popup dialog—subsequent reconnects use the saved salted PBKDF2-SHA256 device token in SQLite!

## Browser Editor (Runs Without Terminal!)

Once installed with `./install_usb_autolaunch.sh`, the Mac background service automatically serves **MacPanel Studio** (Layouts + Shortcuts Editor) at:

> **`http://127.0.0.1:8780`**

Open it in Chrome → **Save and Share → Install page as App / Create Shortcut…** to run it like a normal Mac app from your Dock or Launchpad with zero Terminal needed!

## Quick Start

```bash
# 1. Install the Mac background agent + USB auto-launch + local Web Editor host
cd agent/mac_agent
./install_usb_autolaunch.sh

# 2. (Optional) Rebuild the Web Editor after editing apps/web_editor
cd apps/web_editor
flutter build web

# 3. Build & install the Android APK
cd apps/mobile_panel
flutter build apk --release
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

To remove the background service later:
```bash
agent/mac_agent/install_usb_autolaunch.sh --uninstall
```

## License

Released under the [MIT License](LICENSE). Contributions welcome—see [CONTRIBUTING.md](CONTRIBUTING.md).
