"""WebSocket JSON protocol v1 helpers matching docs/protocol.md."""

from __future__ import annotations

import json
from datetime import datetime, timezone
from typing import Any

PROTOCOL_VERSION = 1


def utc_timestamp() -> str:
    """Return an ISO-8601 UTC timestamp with second precision."""
    return datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")


def build_message(
    msg_type: str,
    payload: dict[str, Any] | None = None,
    *,
    msg_id: str | None = None,
) -> str:
    """Serialize a protocol v1 envelope to a JSON string."""
    envelope: dict[str, Any] = {
        "version": PROTOCOL_VERSION,
        "type": msg_type,
        "timestamp": utc_timestamp(),
        "payload": payload if payload is not None else {},
    }
    if msg_id is not None:
        envelope["id"] = msg_id
    return json.dumps(envelope)


def build_error(
    code: str,
    message: str,
    *,
    msg_id: str | None = None,
) -> str:
    """Serialize a structured protocol v1 error message."""
    return build_message(
        "error",
        {"code": code, "message": message},
        msg_id=msg_id,
    )


def parse_message(raw: str) -> tuple[str, dict[str, Any], str | None]:
    """Parse and validate a client JSON envelope.

    Returns (msg_type, payload, msg_id).
    Raises ValueError with a concise reason on invalid input.
    """
    try:
        data = json.loads(raw)
    except json.JSONDecodeError as exc:
        raise ValueError(f"Invalid JSON: {exc.msg}") from exc

    if not isinstance(data, dict):
        raise ValueError("Message must be a JSON object.")

    version = data.get("version")
    if version != PROTOCOL_VERSION:
        raise ValueError(f"Unsupported protocol version: {version!r}")

    msg_type = data.get("type")
    if not isinstance(msg_type, str) or not msg_type.strip():
        raise ValueError("Field 'type' must be a non-empty string.")

    payload = data.get("payload", {})
    if not isinstance(payload, dict):
        raise ValueError("Field 'payload' must be a JSON object.")

    msg_id = data.get("id")
    if msg_id is not None and not isinstance(msg_id, str):
        raise ValueError("Field 'id' must be a string when provided.")

    return msg_type.strip(), payload, msg_id
