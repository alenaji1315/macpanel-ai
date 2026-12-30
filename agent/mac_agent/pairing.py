"""Short-lived 6-digit pairing code manager with brute-force protection."""

from __future__ import annotations

import hmac
import platform
import re
import secrets
import subprocess
import time
from typing import Callable

ApprovalPrompter = Callable[[str, str], bool]


def _sanitize_label(raw: str, fallback: str = "Android Device") -> str:
    cleaned = re.sub(r"[^A-Za-z0-9 ._()-]", "", str(raw or "")).strip()[:48]
    return cleaned or fallback


def prompt_macos_approval(device_name: str, peer_ip: str = "unknown") -> bool:
    """Show a native macOS Allow/Deny dialog using safe argv passing (no injection)."""
    if platform.system() != "Darwin":
        return False

    safe_device = _sanitize_label(device_name, "Android Device")
    safe_ip = _sanitize_label(peer_ip, "local network")
    script = (
        "on run argv\n"
        "  set devName to item 1 of argv\n"
        "  set peerIp to item 2 of argv\n"
        '  set msg to devName & " (" & peerIp & ") wants to connect to MacPanel AI."\n'
        '  set res to display dialog msg with title "MacPanel AI Connection Request" '
        'buttons {"Deny", "Allow"} default button "Allow" cancel button "Deny" '
        "with icon caution giving up after 45\n"
        "  if gave up of res then return \"DENY\"\n"
        '  if button returned of res is "Allow" then return "ALLOW"\n'
        '  return "DENY"\n'
        "end run"
    )
    try:
        proc = subprocess.run(
            ["osascript", "-e", script, safe_device, safe_ip],
            shell=False,
            capture_output=True,
            text=True,
            timeout=50,
            check=False,
        )
        return proc.returncode == 0 and proc.stdout.strip() == "ALLOW"
    except (OSError, subprocess.TimeoutExpired):
        return False


class PairingManager:
    """Manages a single-use, expiring 6-digit pairing code."""

    def __init__(
        self,
        *,
        ttl_seconds: int = 300,
        max_attempts: int = 5,
        fixed_code: str | None = None,
    ) -> None:
        self._ttl_seconds = ttl_seconds
        self._max_attempts = max_attempts
        self._fixed_code = fixed_code
        self._code = ""
        self._expires_at = 0.0
        self._failed_attempts = 0
        self.rotate()

    @property
    def failed_attempts(self) -> int:
        return self._failed_attempts

    @property
    def seconds_remaining(self) -> int:
        return max(0, int(self._expires_at - time.monotonic()))

    def current_code(self) -> str:
        """Return the active pairing code, rotating automatically if expired."""
        if time.monotonic() >= self._expires_at:
            self.rotate()
        return self._code

    def rotate(self) -> str:
        """Generate a fresh 6-digit pairing code and reset attempt counter."""
        if self._fixed_code is not None:
            self._code = self._fixed_code
        else:
            self._code = f"{secrets.randbelow(1_000_000):06d}"
        self._expires_at = time.monotonic() + self._ttl_seconds
        self._failed_attempts = 0
        return self._code

    def verify_and_consume(self, candidate: str) -> tuple[bool, str]:
        """Validate a pairing code using constant-time comparison.

        Returns (ok, reason). On success or too many failures, the code rotates.
        """
        if not isinstance(candidate, str) or not candidate.strip():
            return False, "Pairing code is required."

        cleaned = candidate.strip()
        active = self.current_code()

        if hmac.compare_digest(cleaned, active):
            self.rotate()
            return True, "ok"

        self._failed_attempts += 1
        if self._failed_attempts >= self._max_attempts:
            self.rotate()
            return False, "Too many invalid attempts. Pairing code rotated."

        remaining = self._max_attempts - self._failed_attempts
        return False, f"Invalid pairing code ({remaining} attempts left)."
