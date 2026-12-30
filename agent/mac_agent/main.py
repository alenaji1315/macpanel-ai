"""CLI entry point for the MacPanel AI macOS desktop agent."""

from __future__ import annotations

import argparse
import asyncio
import json
import logging
import signal
import ssl
import time
from pathlib import Path

from discovery import detect_lan_ip
from metrics import SystemMetricsCollector
from pairing import PairingManager
from server import DEFAULT_INTERVAL_MS, MacPanelAgentServer
from storage import DEFAULT_DB_PATH, DeviceStore
from web_host import DEFAULT_WEB_PORT, WebEditorServer


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="MacPanel AI macOS desktop agent (secure WebSocket + metrics)."
    )
    parser.add_argument(
        "--host",
        default="127.0.0.1",
        help="Bind host (default: 127.0.0.1; use 0.0.0.0 to accept phones on LAN).",
    )
    parser.add_argument(
        "--port",
        type=int,
        default=8765,
        help="WebSocket port (default: 8765).",
    )
    parser.add_argument(
        "--web-port",
        type=int,
        default=DEFAULT_WEB_PORT,
        help=f"Local HTTP port for MacPanel Studio web editor (default: {DEFAULT_WEB_PORT}).",
    )
    parser.add_argument(
        "--interval-ms",
        type=int,
        default=DEFAULT_INTERVAL_MS,
        help="Default metric update interval in milliseconds (default: 1000).",
    )
    parser.add_argument(
        "--db",
        default=str(DEFAULT_DB_PATH),
        help=f"SQLite path for paired devices (default: {DEFAULT_DB_PATH}).",
    )
    parser.add_argument(
        "--no-auth",
        action="store_true",
        help="Disable authentication (for local debugging only).",
    )
    parser.add_argument(
        "--no-mdns",
        action="store_true",
        help="Disable mDNS/Bonjour service advertising.",
    )
    parser.add_argument(
        "--tls-cert",
        help="Path to TLS certificate PEM file to enable wss://.",
    )
    parser.add_argument(
        "--tls-key",
        help="Path to TLS private key PEM file to enable wss://.",
    )
    parser.add_argument(
        "--list-devices",
        action="store_true",
        help="List paired devices stored in SQLite and exit.",
    )
    parser.add_argument(
        "--revoke-device",
        metavar="DEVICE_ID",
        help="Revoke a paired device by ID and exit.",
    )
    parser.add_argument(
        "--once",
        action="store_true",
        help="Print one real-time metrics snapshot as JSON and exit.",
    )
    parser.add_argument(
        "--verbose",
        action="store_true",
        help="Enable debug logging.",
    )
    return parser.parse_args()


def _build_ssl_context(cert_path: str | None, key_path: str | None) -> ssl.SSLContext | None:
    if not cert_path and not key_path:
        return None
    if not cert_path or not key_path:
        raise ValueError("Both --tls-cert and --tls-key are required to enable TLS.")
    ctx = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
    ctx.load_cert_chain(certfile=cert_path, keyfile=key_path)
    return ctx


async def _run_server(args: argparse.Namespace) -> None:
    store = DeviceStore(Path(args.db))
    pairing = PairingManager()
    ssl_ctx = _build_ssl_context(args.tls_cert, args.tls_key)

    agent = MacPanelAgentServer(
        host=args.host,
        port=args.port,
        default_interval_ms=args.interval_ms,
        device_store=store,
        pairing_manager=pairing,
        auth_required=not args.no_auth,
        enable_mdns=not args.no_mdns,
        ssl_context=ssl_ctx,
    )

    web_server = WebEditorServer(host="127.0.0.1", port=args.web_port)
    web_active = web_server.start()

    if not args.no_auth:
        scheme = "wss" if ssl_ctx else "ws"
        lan_ip = detect_lan_ip()
        print("\n=== MacPanel AI ===")
        print(f"  Mac Name   : {agent.mac_name}")
        print(f"  Agent      : {scheme}://{args.host}:{args.port} (LAN IP: {lan_ip})")
        if web_active:
            print(f"  Web Editor : http://127.0.0.1:{args.web_port}")
        print("  Approval   : Native macOS Allow/Deny popup on connect")
        print("===================\n")

    loop = asyncio.get_running_loop()
    for sig in (signal.SIGINT, signal.SIGTERM):
        try:
            loop.add_signal_handler(sig, agent.stop)
        except NotImplementedError:
            pass
    try:
        await agent.run()
    finally:
        web_server.stop()


def main() -> None:
    args = parse_args()
    logging.basicConfig(
        level=logging.DEBUG if args.verbose else logging.INFO,
        format="%(asctime)s [%(levelname)s] %(name)s: %(message)s",
    )

    if args.list_devices:
        store = DeviceStore(Path(args.db))
        print(json.dumps(store.list_devices(), indent=2))
        return

    if args.revoke_device:
        store = DeviceStore(Path(args.db))
        removed = store.revoke_device(args.revoke_device)
        print("Revoked." if removed else "Device ID not found.")
        return

    if args.once:
        collector = SystemMetricsCollector()
        time.sleep(0.25)
        snapshot = collector.collect()
        print(json.dumps(snapshot, indent=2))
        return

    try:
        asyncio.run(_run_server(args))
    except KeyboardInterrupt:
        pass


if __name__ == "__main__":
    main()
