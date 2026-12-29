"""Allowlisted macOS quick controls and system shortcuts (Step 6).

No arbitrary shell strings are ever executed from network input.
All commands run with shell=False and validated parameters.
"""

from __future__ import annotations

import subprocess
from datetime import datetime
from pathlib import Path
from typing import Any, Callable


class ControlError(Exception):
    """Structured error raised for invalid or failed control actions."""

    def __init__(self, code: str, message: str) -> None:
        super().__init__(message)
        self.code = code
        self.message = message


CommandRunner = Callable[[list[str]], str]


def _default_runner(cmd: list[str]) -> str:
    result = subprocess.run(
        cmd,
        shell=False,
        capture_output=True,
        text=True,
        timeout=6,
        check=False,
    )
    if result.returncode != 0:
        err = (result.stderr or result.stdout or "Command failed").strip()
        raise ControlError("CONTROL_FAILED", err)
    return (result.stdout or "").strip()


class MacControlExecutor:
    """Executes strictly allowlisted macOS control actions."""

    ALLOWED_ACTIONS: tuple[str, ...] = (
        "volume.get",
        "volume.set",
        "volume.mute",
        "media.play_pause",
        "media.next",
        "media.prev",
        "system.lock",
        "system.sleep",
        "system.screenshot",
        "system.dark_mode",
        "system.empty_trash",
    )

    def __init__(self, runner: CommandRunner | None = None) -> None:
        self._runner = runner or _default_runner

    def execute(self, action: str, params: dict[str, Any] | None = None) -> dict[str, Any]:
        """Validate and execute one allowlisted action. Returns state dict."""
        if not isinstance(action, str) or action not in self.ALLOWED_ACTIONS:
            raise ControlError(
                "INVALID_ACTION",
                f"Action {action!r} is not allowlisted.",
            )

        args = params if isinstance(params, dict) else {}

        if action == "volume.get":
            return self._get_volume()
        if action == "volume.set":
            return self._set_volume(args)
        if action == "volume.mute":
            return self._set_mute(args)
        if action == "media.play_pause":
            return self._media_command("playpause", "Play/Pause")
        if action == "media.next":
            return self._media_command("next track", "Next track")
        if action == "media.prev":
            return self._media_command("previous track", "Previous track")
        if action == "system.lock":
            self._runner(["pmset", "displaysleepnow"])
            return {"message": "Screen locked / display sleeping."}
        if action == "system.sleep":
            self._runner(["pmset", "sleepnow"])
            return {"message": "Mac is going to sleep."}
        if action == "system.screenshot":
            return self._take_screenshot()
        if action == "system.dark_mode":
            out = self._runner(
                [
                    "osascript",
                    "-e",
                    'tell application "System Events" to tell appearance preferences '
                    "to set dark mode to not dark mode",
                    "-e",
                    'tell application "System Events" to tell appearance preferences '
                    "to get dark mode",
                ]
            )
            dark_mode = out.strip().lower() == "true"
            return {
                "dark_mode": dark_mode,
                "message": "Dark mode enabled." if dark_mode else "Light mode enabled.",
            }
        if action == "system.empty_trash":
            self._runner(["osascript", "-e", 'tell application "Finder" to empty trash'])
            return {"message": "Trash emptied."}

        raise ControlError("INVALID_ACTION", f"Unhandled action: {action!r}")

    def _get_volume(self) -> dict[str, Any]:
        out = self._runner(
            [
                "osascript",
                "-e",
                "output volume of (get volume settings) & \",\" & "
                "output muted of (get volume settings)",
            ]
        )
        parts = [p.strip() for p in out.split(",")]
        try:
            level = int(parts[0])
        except (IndexError, ValueError):
            level = 0
        muted = len(parts) > 1 and parts[1].lower() == "true"
        return {"volume": max(0, min(100, level)), "muted": muted}

    def _set_volume(self, params: dict[str, Any]) -> dict[str, Any]:
        raw_level = params.get("level")
        if isinstance(raw_level, bool) or not isinstance(raw_level, (int, float)):
            raise ControlError("INVALID_PARAM", "'level' must be a number (0..100).")
        level = max(0, min(100, int(round(raw_level))))
        self._runner(["osascript", "-e", f"set volume output volume {level}"])
        return {"volume": level, "muted": level == 0, "message": f"Volume set to {level}%."}

    def _set_mute(self, params: dict[str, Any]) -> dict[str, Any]:
        muted = params.get("muted")
        if not isinstance(muted, bool):
            raise ControlError("INVALID_PARAM", "'muted' must be a boolean.")
        flag = "true" if muted else "false"
        self._runner(["osascript", "-e", f"set volume output muted {flag}"])
        return {"muted": muted, "message": "Muted." if muted else "Unmuted."}

    def _media_command(self, verb: str, label: str) -> dict[str, Any]:
        # Targets Spotify or Music only if already running so we don't unexpectedly launch apps.
        script = (
            'if application "Spotify" is running then\n'
            f'    tell application "Spotify" to {verb}\n'
            '    return "Spotify"\n'
            'else if application "Music" is running then\n'
            f'    tell application "Music" to {verb}\n'
            '    return "Music"\n'
            "else\n"
            '    return "NONE"\n'
            "end if"
        )
        player = self._runner(["osascript", "-e", script])
        if player == "NONE":
            raise ControlError(
                "CONTROL_FAILED",
                "No supported media app (Music or Spotify) is running.",
            )
        return {"player": player, "message": f"{label} ({player})."}

    def _take_screenshot(self) -> dict[str, Any]:
        timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")
        target = Path.home() / "Desktop" / f"MacPanel_{timestamp}.png"
        self._runner(["screencapture", "-x", str(target)])
        return {"saved_to": str(target), "message": f"Screenshot saved to Desktop."}
