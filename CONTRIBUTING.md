# Contributing to MacPanel AI

Thank you for helping improve **MacPanel AI**! All contributions—bug fixes, new widgets, safe macOS controls, AI insight rules, and docs—are welcome.

## Project Layout

- `agent/mac_agent/` — Python 3.13 macOS desktop agent (WebSocket server, `psutil`, `AsyncZeroconf`, SQLite)
- `apps/mobile_panel/` — Flutter Android control panel app (`material_ui`, sky-blue theme)
- `apps/web_editor/` — Flutter Web visual drag-and-drop dashboard editor
- `docs/` — Architecture overview and WebSocket JSON protocol specification

## Running Tests Locally

```bash
# 1. Python macOS Agent
cd agent/mac_agent
.venv/bin/python -m unittest -v test_agent.py

# 2. Flutter Android App
cd apps/mobile_panel
flutter analyze && flutter test

# 3. Flutter Web Editor
cd apps/web_editor
flutter analyze && flutter test
```

## Security Expectations

- Never add arbitrary shell command execution (`shell=True` or passing raw client strings to subprocesses).
- Keep all macOS controls strictly allowlisted inside `agent/mac_agent/controls.py`.
- Never commit pairing tokens, `.db` files, `.env` files, or TLS private keys.

## Adding New Features

- **New macOS control:** add an allowlisted action in `agent/mac_agent/controls.py` with tests, then add it to `apps/mobile_panel/lib/screens/controls_screen.dart`.
- **New dashboard widget:** add the widget key to `apps/mobile_panel/lib/models/dashboard_layout.dart`, `apps/web_editor/lib/models/editor_layout.dart`, and the renderer switch in `apps/mobile_panel/lib/screens/dashboard_screen.dart`.
- **New AI insight rule:** extend `PerformanceInsightsEngine.analyze()` in `agent/mac_agent/insights.py`.
