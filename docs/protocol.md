# MacPanel AI — Protocol Specification (v1)

All messages between the Android app, Flutter Web editor, and macOS agent are UTF-8 JSON objects over WebSocket using a consistent envelope.

## Message Envelope

```json
{
  "version": 1,
  "type": "metrics.update",
  "id": "optional-correlation-id",
  "timestamp": "2026-12-29T15:45:00Z",
  "payload": {}
}
```

## Message Types

### 1. Handshake & Authentication

- `agent.welcome` *(agent → client)*:
  `{ "mac_name": "MacBook-Air", "agent_version": "0.5.0", "capabilities": ["metrics", "volume", "media", "system", "layouts", "insights"], "auth_required": true }`
- `auth.pair_request` *(client → agent)*: `{ "device_name": "Android Panel", "pair_code": "482910" }`
- `auth.pair_response` *(agent → client)*: `{ "device_id": "uuid", "token": "secret-token", "mac_name": "...", "agent_version": "0.5.0", "capabilities": [...] }`
- `auth.login` *(client → agent)*: `{ "device_id": "uuid", "token": "secret-token" }`
- `auth.ok` *(agent → client)*: `{ "mac_name": "...", "agent_version": "0.5.0", "capabilities": [...] }`
- `ping` / `pong`: Keep-alive heartbeat.

### 2. Real-Time Monitoring & Insights

- `metrics.subscribe` *(client → agent)*: `{ "interval_ms": 1000 }` *(clamped `250..10000`)*
- `metrics.unsubscribe` *(client → agent)*: `{}` → replies `metrics.unsubscribed`
- `metrics.once` *(client → agent)*: `{}` → replies `metrics.update`
- `metrics.update` *(agent → client)*:

```json
{
  "cpu": { "percent": 24.5, "per_core": [30.0, 19.0], "load_avg": [1.42, 1.38, 1.29] },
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

- `insights.get` *(client → agent)*: `{}` → replies `insights.update` including `top_processes` (`[{ "name", "cpu_percent", "memory_percent" }]`).

### 3. Allowlisted Quick Controls

- `control.execute` *(client → agent)*: `{ "action": "volume.set", "params": { "level": 65 } }`
- Allowlisted actions:
  - `volume.get`
  - `volume.set` (`{ "level": 0..100 }`)
  - `volume.mute` (`{ "muted": bool }`)
  - `media.play_pause`, `media.next`, `media.prev`
  - `system.lock`, `system.sleep`, `system.screenshot`, `system.dark_mode`, `system.empty_trash`
- `control.ack` *(agent → client)*: `{ "action": "...", "status": "ok", "state": { ... } }`
- `error` *(agent → client)*: `{ "code": "UNAUTHORIZED | INVALID_PAIR_CODE | INVALID_ACTION | INVALID_PARAM | CONTROL_FAILED | INTERNAL_ERROR", "message": "..." }`

### 4. Dashboard Layout Sync (SQLite)

- `layout.list` *(client → agent)* → `layout.list_response` (`{ "layouts": [...] }`)
- `layout.save` *(client → agent)* (`{ "layout": { ... } }`) → `layout.saved` (`{ "layout_id", "updated_at" }`)
- `layout.delete` *(client → agent)* (`{ "layout_id": "..." }`) → `layout.deleted` (`{ "layout_id", "deleted": bool }`)

## Shared Dashboard Layout Schema

Used identically by `apps/mobile_panel` and `apps/web_editor`:

```json
{
  "layout_id": "everyday",
  "name": "Everyday Monitor",
  "theme": "sky_light",
  "grid_columns": 4,
  "widgets": [
    {
      "id": "w_metric_gauges",
      "type": "metric_gauges",
      "title": "CPU & Memory Gauges",
      "visible": true,
      "order": 1,
      "x": 0,
      "y": 1,
      "w": 4,
      "h": 2,
      "config": {}
    }
  ]
}
```

Supported widget `type` keys:
`monitoring_bar`, `metric_gauges`, `cpu_cores`, `network_chart`, `storage_battery`, `quick_controls`, `ai_insight`.

Supported `theme` keys:
`sky_light`, `ice_breeze`, `ocean_sky`.
