# MacPanel AI

A free and open-source smart desktop control and monitoring system that turns an Android smartphone into a customizable sky-blue control panel for a Mac.

## Project Structure

```text
macpanel/
├── agent/
│   └── mac_agent/          # Python 3.13 macOS desktop agent (WebSocket, psutil, AsyncZeroconf, SQLite)
├── apps/
│   ├── mobile_panel/       # Flutter Android dashboard & control app (material_ui, sky-blue theme)
│   └── web_editor/         # Flutter Web visual drag-and-drop dashboard editor (MacPanel Studio)
├── docs/
│   ├── architecture.md     # System architecture and security principles
│   └── protocol.md         # WebSocket JSON protocol v1 & shared layout schema
├── .github/workflows/ci.yml
├── CONTRIBUTING.md
├── LICENSE                 # MIT
└── README.md
```

## Features

- **Real-time monitoring:** Live CPU load, per-core bars, RAM, APFS storage, network download/upload sparkline, and laptop/desktop power status with selectable refresh rates (`0.5s`–`5s`).
- **Secure pairing:** Single-use 6-digit pairing code (5-min expiry, lockout rotation), salted PBKDF2-HMAC-SHA256 token storage in SQLite (`~/.macpanel/agent.db`), optional TLS (`wss://`), and mDNS advertising (`_macpanel._tcp.local.`).
- **Quick controls:** Strictly allowlisted macOS actions (volume/mute, Spotify/Music playback, lock screen, sleep, screenshot, dark mode toggle, empty trash with confirmation).
- **Customizable widgets & themes:** Reorder/toggle widgets, save multiple layouts, pick sky-blue presets (`Sky Light`, `Ice Breeze`, `Ocean Sky`), sync layouts to Mac SQLite, or import/export JSON.
- **Browser-based visual editor:** 3-pane Flutter Web studio (`apps/web_editor`) with drag-and-drop palette, phone preview canvas, resize/title inspector, and JSON export/import.
- **Local AI insights:** Privacy-first anomaly detection, `0–100` Mac Health Score, actionable alerts, and live top CPU/RAM processes—zero external API keys required.

## Quick Start

### 1. macOS Desktop Agent

```bash
cd agent/mac_agent
source .venv/bin/activate
pip install -r requirements.txt

# Local testing (Chrome / simulator)
python main.py

# Accept Android phone on the same Wi-Fi
python main.py --host 0.0.0.0

# Optional flags:
python main.py --once                # print one live JSON snapshot
python main.py --no-mdns             # hide mDNS warning on restricted Wi-Fi
python main.py --list-devices        # view paired devices
python main.py --revoke-device <id>  # revoke a paired device
```

### 2. Android Control Panel (Flutter)

```bash
cd apps/mobile_panel
flutter pub get
flutter run                # Android device / emulator
flutter run -d chrome      # quick browser preview
flutter build apk --release
```

Tap **Demo · Pair** in the header, enter your Mac host/IP, port `8765`, and the **6-digit pairing code** printed by the Mac agent.

### 3. Visual Dashboard Editor (Flutter Web)

```bash
cd apps/web_editor
flutter pub get
flutter run -d chrome
```

Design your layout visually, click **Export JSON → Copy JSON**, and paste it into the Android app under **Layouts → Import JSON**.

## Security Notes

- The agent binds to `127.0.0.1:8765` by default; pass `--host 0.0.0.0` explicitly for LAN access.
- All macOS control actions are strictly allowlisted and executed with `shell=False`.
- For encrypted Wi-Fi transport, pass `--tls-cert <cert.pem> --tls-key <key.pem>` and enable **Use TLS (`wss://`)** in the pairing sheet.

## Development Roadmap

- [x] **Step 1:** Project environment, repository setup, architecture & protocol spec
- [x] **Step 2:** Design and develop the Android dashboard UI
- [x] **Step 3:** Build the Python macOS desktop agent
- [x] **Step 4:** Secure Android ↔ Mac pairing, WebSocket auth & mDNS discovery
- [x] **Step 5:** Real-time system monitoring (CPU, RAM, storage, network)
- [x] **Step 6:** Quick controls and system shortcuts (volume, media, system actions)
- [x] **Step 7:** Customizable widget system & local SQLite storage
- [x] **Step 8:** Browser-based visual dashboard editor (Flutter Web)
- [x] **Step 9:** AI-powered monitoring insights and alerts
- [x] **Step 10:** Testing, documentation, CI workflow, and release readiness

## License

Released under the [MIT License](LICENSE). Contributions welcome—see [CONTRIBUTING.md](CONTRIBUTING.md).
