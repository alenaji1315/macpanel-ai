# MacPanel AI — Architecture

## Overview

MacPanel AI connects an Android control panel and a browser-based dashboard editor to a lightweight Python agent running on macOS over the local network.

```mermaid
flowchart LR
    Android["Android App (Flutter)<br/>apps/mobile_panel"] <-->|"WebSocket JSON (v1)<br/>+ token auth"| Agent["macOS Desktop Agent (Python)<br/>agent/mac_agent"]
    Editor["Dashboard Editor (Flutter Web)<br/>apps/web_editor (Step 8)"] <-->|"Layout Sync / Export JSON"| Agent
    Agent --> macOS["macOS System APIs<br/>(psutil, osascript, pmset)"]
    Agent -.->|"mDNS broadcast<br/>_macpanel._tcp.local"| Android
    Android --- LocalDB["SQLite<br/>(layouts & settings)"]
    Agent --- AgentDB["SQLite<br/>(paired devices & layouts)"]
```

## Components

| Component | Path | Responsibility |
| --- | --- | --- |
| **macOS Agent** | `agent/mac_agent/` | Collects live CPU, RAM, storage, battery, and network metrics; validates paired clients; executes allowlisted system controls; advertises itself via mDNS; stores paired tokens & shared layouts. |
| **Android App** | `apps/mobile_panel/` | Discovers/pairs with the Mac; renders the customizable dashboard grid and live charts; sends control commands; persists local settings and layouts in SQLite. |
| **Web Editor** | `apps/web_editor/` *(Step 8)* | Visual drag-and-drop editor for creating, resizing, rearranging, theming, and exporting dashboard layouts compatible with the Android app. |
| **Protocol & Docs** | `docs/` | Single source of truth for WebSocket envelopes, metric payloads, control actions, and widget layout JSON. |

## Security Principles

1. **Explicit pairing:** New clients must be approved via a short-lived pairing code displayed by the Mac agent.
2. **Allowlisted actions only:** The agent never executes arbitrary shell strings from the network—only typed, allowlisted actions with validated parameters.
3. **Token authentication:** Every post-pairing WebSocket session must authenticate with a stored per-device token (stored hashed on the agent).
4. **Local-network first:** By default the agent binds for LAN discovery (`_macpanel._tcp.local.`), with TLS (`wss://`) added in Step 4.
5. **No secrets in Git:** Pairing tokens, certificates, and `.env` files are gitignored.
