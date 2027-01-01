# MacPanel AI — Protocol Specification (v1)

All messages between the Android app, Flutter Web editor, and macOS agent are UTF-8 JSON objects over WebSocket using a consistent envelope.

## Message Envelope

```json
{
  "version": 1,
  "type": "metrics.update",
  "id": "optional-correlation-id",
  "timestamp": "2026-12-31T00:00:00Z",
  "payload": {}
}
```

## Message Types

### 1. Handshake & Authentication

- `agent.welcome` *(agent → client)*:
  `{ "mac_name": "MacBook-Air", "agent_version": "0.6.0", "capabilities": ["metrics", "volume", "media", "system", "layouts", "insights", "processes", "shortcuts"], "auth_required": true }`
- **One-tap macOS approval (default):**
  - `auth.approve_request` *(client → agent)*: `{ "device_name": "Android Panel" }`
  - `auth.approval_pending` *(agent → client)*: `{ "message": "Approve the connection popup on your Mac." }`
  - On Allow → `auth.pair_response` (`{ "device_id", "token", "mac_name", "agent_version", "capabilities" }`)
  - On Deny/Timeout → `error` (`{ "code": "PAIR_DENIED", "message": "..." }`)
- **Legacy 6-digit pairing code (still supported):**
  - `auth.pair_request` *(client → agent)*: `{ "device_name": "Android Panel", "pair_code": "482910" }`
  - `auth.pair_response` *(agent → client)*
- **Reconnect with saved salted PBKDF2-SHA256 token:**
  - `auth.login` *(client → agent)*: `{ "device_id": "uuid", "token": "secret-token" }`
  - `auth.ok` *(agent → client)*: `{ "mac_name": "...", "agent_version": "0.6.0", "capabilities": [...] }`
- `ping` / `pong`: Keep-alive heartbeat.

### 2. Real-Time Monitoring & Insights

- `metrics.subscribe` *(client → agent)*: `{ "interval_ms": 1000 }` *(clamped `250..10000`)*
- `metrics.unsubscribe` *(client → agent)*: `{}` → replies `metrics.unsubscribed`
- `metrics.once` *(client → agent)*: `{}` → replies `metrics.update`
- `metrics.update` *(agent → client)*:

```json
{
  "cpu": { "percent": 24.5, "per_core": [30.0, 19.0], "load_avg": [1.42, 1.38, 1.29] },
  "gpu": { "percent": 18.0 },
  "memory": { "percent": 61.2, "used_bytes": 10522669875, "total_bytes": 17179869184 },
  "storage": { "percent": 48.0, "used_bytes": 240000000000, "total_bytes": 500000000000 },
  "network": { "upload_bps": 124000.0, "download_bps": 982000.0 },
  "battery": { "percent": 82, "plugged_in": true },
  "insights": {
    "health_score": 96,
    "summary": "Your Mac is running smoothly.",
    "alerts": []
  }
}
```

- `insights.get` *(client → agent)*: `{}` → replies `insights.update` (with `top_processes`).

### 3. Running Processes

- `processes.list` *(client → agent)*: `{ "limit": 60, "sort_by": "memory | cpu | name" }`
- `processes.update` *(agent → client)*: `{ "count": 60, "processes": [{ "pid", "name", "cpu_percent", "memory_percent", "memory_mb", "status" }] }`

### 4. Allowlisted Quick Controls & Actions

- `control.execute` *(client → agent)*: `{ "action": "...", "params": { ... } }`
- Allowlisted actions:
  - `volume.get`
  - `volume.set` (`{ "level": 0..100 }`)
  - `volume.mute` (`{ "muted": bool }`)
  - `media.play_pause`, `media.next`, `media.prev`
  - `system.lock` *(native `Control + Command + Q` lock screen)*, `system.sleep`, `system.screenshot`, `system.dark_mode`, `system.empty_trash`
  - `app.open` (`{ "name": "Google Chrome" }`)
  - `url.open` (`{ "url": "https://..." }`)
  - `chrome.open_url` (`{ "url": "https://music.youtube.com" }`)
  - `process.kill` (`{ "pid": 1234, "force": false }`) *(blocks PID `<= 1`, agent PID, and critical macOS system processes)*
- `control.ack` *(agent → client)*: `{ "action": "...", "status": "ok", "state": { ... } }`
- `error` *(agent → client)*: `{ "code": "UNAUTHORIZED | PAIR_DENIED | INVALID_PAIR_CODE | INVALID_ACTION | INVALID_PARAM | CONTROL_FAILED | INTERNAL_ERROR", "message": "..." }`

### 5. Dashboard Layouts & Custom Shortcuts Sync (SQLite)

- `layout.list` → `layout.list_response` (`{ "layouts": [...] }`)
- `layout.save` (`{ "layout": { ... } }`) → `layout.saved`
- `layout.delete` (`{ "layout_id": "..." }`) → `layout.deleted`
- `shortcuts.list` → `shortcuts.update` (`{ "shortcuts": [...] }`)
- `shortcuts.save` (`{ "shortcuts": [...] }`) → broadcasts `shortcuts.update` to all authenticated clients

## Shared Shortcut Icon Keys

`youtube`, `youtube_music`, `chrome`, `spotify`, `vscode`, `web`, `lock`, `sleep`, `screenshot`, `dark_mode`, `mute`, `trash`, `play`, `ai`.
