"""SQLite storage for paired client devices and salted token hashes."""

from __future__ import annotations

import hashlib
import hmac
import json
import os
import secrets
import sqlite3
import uuid
from contextlib import closing
from datetime import datetime, timezone
from pathlib import Path
from typing import Any

DEFAULT_DB_PATH = Path.home() / ".macpanel" / "agent.db"


def _utc_now() -> str:
    return datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")


def _hash_token(token: str, salt: bytes) -> str:
    digest = hashlib.pbkdf2_hmac("sha256", token.encode("utf-8"), salt, 100_000)
    return f"{salt.hex()}:{digest.hex()}"


def _verify_token_hash(token: str, stored: str) -> bool:
    try:
        salt_hex, expected_hex = stored.split(":", 1)
        salt = bytes.fromhex(salt_hex)
    except ValueError:
        return False
    actual = hashlib.pbkdf2_hmac("sha256", token.encode("utf-8"), salt, 100_000).hex()
    return hmac.compare_digest(actual, expected_hex)


class DeviceStore:
    """Stores paired Android/Web devices using salted PBKDF2 token hashes."""

    def __init__(self, db_path: str | Path = DEFAULT_DB_PATH) -> None:
        self.db_path = Path(db_path)
        self.db_path.parent.mkdir(parents=True, exist_ok=True)
        # Restrict DB directory/file permissions on POSIX systems.
        try:
            os.chmod(self.db_path.parent, 0o700)
        except OSError:
            pass
        self._init_schema()

    def _connect(self) -> sqlite3.Connection:
        conn = sqlite3.connect(str(self.db_path))
        conn.row_factory = sqlite3.Row
        return conn

    def _init_schema(self) -> None:
        with closing(self._connect()) as conn:
            conn.execute(
                """
                CREATE TABLE IF NOT EXISTS paired_devices (
                    device_id TEXT PRIMARY KEY,
                    device_name TEXT NOT NULL,
                    token_hash TEXT NOT NULL,
                    created_at TEXT NOT NULL,
                    last_seen_at TEXT
                )
                """
            )
            conn.execute(
                """
                CREATE TABLE IF NOT EXISTS dashboard_layouts (
                    layout_id TEXT PRIMARY KEY,
                    name TEXT NOT NULL,
                    theme TEXT NOT NULL,
                    layout_json TEXT NOT NULL,
                    updated_at TEXT NOT NULL
                )
                """
            )
            conn.execute(
                """
                CREATE TABLE IF NOT EXISTS custom_shortcuts (
                    profile_id TEXT PRIMARY KEY,
                    shortcuts_json TEXT NOT NULL,
                    updated_at TEXT NOT NULL
                )
                """
            )
            conn.commit()
        try:
            os.chmod(self.db_path, 0o600)
        except OSError:
            pass

    def register_device(self, device_name: str) -> tuple[str, str]:
        """Create a new paired device and return (device_id, plaintext_token).

        Only the salted PBKDF2 hash is persisted in SQLite.
        """
        clean_name = (device_name or "Unknown Device").strip()[:64]
        device_id = str(uuid.uuid4())
        token = secrets.token_urlsafe(32)
        salt = secrets.token_bytes(16)
        token_hash = _hash_token(token, salt)
        now = _utc_now()

        with closing(self._connect()) as conn:
            conn.execute(
                """
                INSERT INTO paired_devices (device_id, device_name, token_hash, created_at, last_seen_at)
                VALUES (?, ?, ?, ?, ?)
                """,
                (device_id, clean_name, token_hash, now, now),
            )
            conn.commit()
        return device_id, token

    def verify_token(self, device_id: str, token: str) -> str | None:
        """Verify device credentials and return device_name if valid, else None."""
        if not device_id or not token:
            return None
        with closing(self._connect()) as conn:
            row = conn.execute(
                "SELECT device_name, token_hash FROM paired_devices WHERE device_id = ?",
                (device_id,),
            ).fetchone()
            if row is None:
                return None
            if not _verify_token_hash(token, row["token_hash"]):
                return None
            conn.execute(
                "UPDATE paired_devices SET last_seen_at = ? WHERE device_id = ?",
                (_utc_now(), device_id),
            )
            conn.commit()
            return str(row["device_name"])

    def list_devices(self) -> list[dict[str, Any]]:
        """List paired device metadata (never returns token hashes)."""
        with closing(self._connect()) as conn:
            rows = conn.execute(
                """
                SELECT device_id, device_name, created_at, last_seen_at
                FROM paired_devices
                ORDER BY created_at DESC
                """
            ).fetchall()
        return [dict(row) for row in rows]

    def revoke_device(self, device_id: str) -> bool:
        """Remove a paired device by ID. Returns True if a row was deleted."""
        with closing(self._connect()) as conn:
            cursor = conn.execute(
                "DELETE FROM paired_devices WHERE device_id = ?",
                (device_id,),
            )
            conn.commit()
            return cursor.rowcount > 0

    def save_layout(self, layout: dict[str, Any]) -> str:
        """Persist a dashboard layout JSON document in SQLite. Returns updated_at."""
        layout_id = str(layout.get("layout_id", "")).strip()[:64]
        if not layout_id:
            raise ValueError("Layout 'layout_id' is required.")
        name = str(layout.get("name", "Untitled Layout")).strip()[:80] or "Untitled Layout"
        theme = str(layout.get("theme", "sky_light")).strip()[:40] or "sky_light"
        encoded = json.dumps(layout)
        now = _utc_now()

        with closing(self._connect()) as conn:
            conn.execute(
                """
                INSERT INTO dashboard_layouts (layout_id, name, theme, layout_json, updated_at)
                VALUES (?, ?, ?, ?, ?)
                ON CONFLICT(layout_id) DO UPDATE SET
                    name = excluded.name,
                    theme = excluded.theme,
                    layout_json = excluded.layout_json,
                    updated_at = excluded.updated_at
                """,
                (layout_id, name, theme, encoded, now),
            )
            conn.commit()
        return now

    def list_layouts(self) -> list[dict[str, Any]]:
        """Return all stored dashboard layouts decoded from JSON."""
        with closing(self._connect()) as conn:
            rows = conn.execute(
                "SELECT layout_json FROM dashboard_layouts ORDER BY updated_at DESC"
            ).fetchall()
        layouts: list[dict[str, Any]] = []
        for row in rows:
            try:
                parsed = json.loads(row["layout_json"])
                if isinstance(parsed, dict):
                    layouts.append(parsed)
            except json.JSONDecodeError:
                continue
        return layouts

    def delete_layout(self, layout_id: str) -> bool:
        """Delete a stored layout by ID. Returns True if a row was deleted."""
        with closing(self._connect()) as conn:
            cursor = conn.execute(
                "DELETE FROM dashboard_layouts WHERE layout_id = ?",
                (layout_id,),
            )
            conn.commit()
            return cursor.rowcount > 0

    def save_shortcuts(self, shortcuts: list[dict[str, Any]], profile_id: str = "default") -> str:
        """Persist custom shortcuts list in SQLite. Returns updated_at."""
        encoded = json.dumps(shortcuts)
        now = _utc_now()
        with closing(self._connect()) as conn:
            conn.execute(
                """
                INSERT INTO custom_shortcuts (profile_id, shortcuts_json, updated_at)
                VALUES (?, ?, ?)
                ON CONFLICT(profile_id) DO UPDATE SET
                    shortcuts_json = excluded.shortcuts_json,
                    updated_at = excluded.updated_at
                """,
                (profile_id, encoded, now),
            )
            conn.commit()
        return now

    def get_shortcuts(self, profile_id: str = "default") -> list[dict[str, Any]] | None:
        """Return stored custom shortcuts list, or None if not saved yet."""
        with closing(self._connect()) as conn:
            row = conn.execute(
                "SELECT shortcuts_json FROM custom_shortcuts WHERE profile_id = ?",
                (profile_id,),
            ).fetchone()
        if row is None:
            return None
        try:
            parsed = json.loads(row["shortcuts_json"])
            return parsed if isinstance(parsed, list) else None
        except json.JSONDecodeError:
            return None
