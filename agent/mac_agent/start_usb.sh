#!/usr/bin/env bash
set -euo pipefail

# MacPanel AI — Direct USB Wire Launcher
# Usage:
#   ./start_usb.sh          # Tunnel USB + open app on phone + start Mac agent
#   ./start_usb.sh --watch  # Background watcher: auto-open app whenever phone plugs in

export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin:$PATH"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APP_COMPONENT="com.example.mobile_panel/.MainActivity"
PORT=8765

find_adb() {
  if command -v adb >/dev/null 2>&1; then
    command -v adb
  elif [[ -x "$HOME/Library/Android/sdk/platform-tools/adb" ]]; then
    echo "$HOME/Library/Android/sdk/platform-tools/adb"
  else
    echo ""
  fi
}

ADB="$(find_adb)"
if [[ -z "$ADB" ]]; then
  echo "Error: adb not found. Install Android Platform Tools or add adb to PATH."
  exit 1
fi

free_port() {
  local lsof_bin
  lsof_bin="$(command -v lsof || echo /usr/sbin/lsof)"
  local pids
  pids="$("$lsof_bin" -tiTCP:"$PORT" -sTCP:LISTEN 2>/dev/null || true)"
  if [[ -n "$pids" ]]; then
    echo "Stopping previous agent process(es) on port $PORT: $pids"
    kill $pids 2>/dev/null || true
    sleep 0.6
    pids="$("$lsof_bin" -tiTCP:"$PORT" -sTCP:LISTEN 2>/dev/null || true)"
    if [[ -n "$pids" ]]; then
      echo "Force-stopping stubborn process(es) on port $PORT: $pids"
      kill -9 $pids 2>/dev/null || true
      sleep 0.3
    fi
  fi
}

connect_and_open() {
  "$ADB" reverse "tcp:$PORT" "tcp:$PORT" >/dev/null
  "$ADB" shell am start -n "$APP_COMPONENT" >/dev/null
  echo "$(date '+%Y-%m-%d %H:%M:%S') USB tunnel ready (127.0.0.1:$PORT) — MacPanel AI opened on phone."
}

if [[ "${1:-}" == "--watch" ]]; then
  free_port
  "$SCRIPT_DIR/.venv/bin/python" "$SCRIPT_DIR/main.py" --host 0.0.0.0 --port "$PORT" --no-mdns &
  AGENT_PID=$!
  trap 'kill "$AGENT_PID" 2>/dev/null || true; exit 0' INT TERM

  echo "$(date '+%Y-%m-%d %H:%M:%S') Watching for USB-connected Android devices..."
  LAST_SERIAL=""
  while kill -0 "$AGENT_PID" 2>/dev/null; do
    SERIAL="$("$ADB" devices 2>/dev/null | awk 'NR>1 && $2=="device" {print $1; exit}')"
    if [[ -n "$SERIAL" && "$SERIAL" != "$LAST_SERIAL" ]]; then
      echo "$(date '+%Y-%m-%d %H:%M:%S') Detected Android device: $SERIAL"
      connect_and_open || true
      LAST_SERIAL="$SERIAL"
    elif [[ -z "$SERIAL" ]]; then
      LAST_SERIAL=""
    fi
    sleep 1.5
  done
  exit 0
fi

echo "Waiting for Android phone connected via USB (enable USB Debugging)..."
"$ADB" wait-for-device
connect_and_open
free_port
exec "$SCRIPT_DIR/.venv/bin/python" "$SCRIPT_DIR/main.py" --host 127.0.0.1 --port "$PORT" --no-mdns
