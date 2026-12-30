"""Async WebSocket server for the MacPanel AI desktop agent (Step 4: Auth + mDNS)."""

from __future__ import annotations

import asyncio
import logging
import ssl
from dataclasses import dataclass

from websockets.asyncio.server import ServerConnection, serve
from websockets.exceptions import ConnectionClosed

from controls import ControlError, MacControlExecutor
from discovery import MdnsAdvertiser
from insights import PerformanceInsightsEngine
from metrics import SystemMetricsCollector
from pairing import ApprovalPrompter, PairingManager, prompt_macos_approval
from protocol import build_error, build_message, parse_message
from storage import DeviceStore

AGENT_VERSION = "0.6.0"
MIN_INTERVAL_MS = 250
MAX_INTERVAL_MS = 10_000
DEFAULT_INTERVAL_MS = 1_000

logger = logging.getLogger("macpanel.agent")


@dataclass
class _ClientSession:
    authenticated: bool = False
    device_id: str | None = None
    device_name: str | None = None
    interval_s: float | None = None
    last_sent: float = 0.0


class MacPanelAgentServer:
    """Streams live system metrics to authenticated WebSocket clients."""

    def __init__(
        self,
        *,
        host: str = "127.0.0.1",
        port: int = 8765,
        default_interval_ms: int = DEFAULT_INTERVAL_MS,
        collector: SystemMetricsCollector | None = None,
        control_executor: MacControlExecutor | None = None,
        device_store: DeviceStore | None = None,
        pairing_manager: PairingManager | None = None,
        approval_prompter: ApprovalPrompter | None = None,
        auth_required: bool = True,
        enable_mdns: bool = True,
        ssl_context: ssl.SSLContext | None = None,
    ) -> None:
        self.host = host
        self.port = port
        self.default_interval_ms = self._clamp_interval(default_interval_ms)
        self.collector = collector or SystemMetricsCollector()
        self.controls = control_executor or MacControlExecutor()
        self.insights = PerformanceInsightsEngine()
        self.mac_name = self.collector.machine_name()
        self.auth_required = auth_required
        self.device_store = device_store or DeviceStore()
        self.pairing_manager = pairing_manager or PairingManager()
        self.approval_prompter = approval_prompter or prompt_macos_approval
        self.enable_mdns = enable_mdns
        self.ssl_context = ssl_context

        self._clients: dict[ServerConnection, _ClientSession] = {}
        self._stop_event = asyncio.Event()
        self._mdns: MdnsAdvertiser | None = None

    @staticmethod
    def _clamp_interval(interval_ms: int) -> int:
        return max(MIN_INTERVAL_MS, min(MAX_INTERVAL_MS, int(interval_ms)))

    def capabilities(self) -> list[str]:
        return [
            "metrics",
            "volume",
            "media",
            "system",
            "layouts",
            "insights",
            "processes",
            "shortcuts",
        ]

    async def handle_client(self, websocket: ServerConnection) -> None:
        peer = websocket.remote_address
        logger.info("Client connected: %s", peer)
        session = _ClientSession(authenticated=not self.auth_required)
        self._clients[websocket] = session

        try:
            welcome = build_message(
                "agent.welcome",
                {
                    "mac_name": self.mac_name,
                    "agent_version": AGENT_VERSION,
                    "capabilities": self.capabilities(),
                    "auth_required": self.auth_required,
                },
            )
            await websocket.send(welcome)

            async for raw in websocket:
                if not isinstance(raw, str):
                    await websocket.send(
                        build_error("INVALID_MESSAGE", "Text JSON frames are required.")
                    )
                    continue
                await self._dispatch(websocket, session, raw)
        except ConnectionClosed:
            pass
        finally:
            self._clients.pop(websocket, None)
            logger.info("Client disconnected: %s", peer)

    async def _dispatch(
        self,
        websocket: ServerConnection,
        session: _ClientSession,
        raw: str,
    ) -> None:
        try:
            msg_type, payload, msg_id = parse_message(raw)
        except ValueError as exc:
            await websocket.send(build_error("INVALID_MESSAGE", str(exc)))
            return

        if msg_type == "ping":
            await websocket.send(build_message("pong", {}, msg_id=msg_id))
            return

        if msg_type == "auth.pair_request":
            await self._handle_pair_request(websocket, session, payload, msg_id)
            return

        if msg_type == "auth.approve_request":
            await self._handle_approve_request(websocket, session, payload, msg_id)
            return

        if msg_type == "auth.login":
            await self._handle_login(websocket, session, payload, msg_id)
            return

        if self.auth_required and not session.authenticated:
            await websocket.send(
                build_error(
                    "UNAUTHORIZED",
                    "Pair or authenticate with auth.pair_request / auth.login first.",
                    msg_id=msg_id,
                )
            )
            return

        if msg_type == "metrics.subscribe":
            raw_interval = payload.get("interval_ms", self.default_interval_ms)
            if not isinstance(raw_interval, (int, float)):
                await websocket.send(
                    build_error(
                        "INVALID_PARAM",
                        "'interval_ms' must be a number.",
                        msg_id=msg_id,
                    )
                )
                return
            interval_ms = self._clamp_interval(int(raw_interval))
            session.interval_s = interval_ms / 1000.0
            snapshot = self.collector.collect()
            snapshot["insights"] = self.insights.analyze(snapshot)
            session.last_sent = asyncio.get_running_loop().time()
            await websocket.send(
                build_message("metrics.update", snapshot, msg_id=msg_id)
            )
            return

        if msg_type == "metrics.unsubscribe":
            session.interval_s = None
            session.last_sent = 0.0
            await websocket.send(
                build_message("metrics.unsubscribed", {}, msg_id=msg_id)
            )
            return

        if msg_type == "metrics.once":
            snapshot = self.collector.collect()
            snapshot["insights"] = self.insights.analyze(snapshot)
            await websocket.send(
                build_message("metrics.update", snapshot, msg_id=msg_id)
            )
            return

        if msg_type == "insights.get":
            snapshot = self.collector.collect()
            report = await asyncio.to_thread(
                self.insights.analyze, snapshot, include_processes=True
            )
            await websocket.send(
                build_message("insights.update", report, msg_id=msg_id)
            )
            return

        if msg_type == "processes.list":
            raw_limit = payload.get("limit", 60)
            limit = int(raw_limit) if isinstance(raw_limit, (int, float)) else 60
            sort_by = str(payload.get("sort_by", "memory"))
            if sort_by not in ("cpu", "memory", "name"):
                sort_by = "memory"
            processes = await asyncio.to_thread(
                self.insights.sample_running_processes,
                limit=limit,
                sort_by=sort_by,
            )
            await websocket.send(
                build_message(
                    "processes.update",
                    {"count": len(processes), "processes": processes},
                    msg_id=msg_id,
                )
            )
            return

        if msg_type == "control.execute":
            action = payload.get("action", "")
            params = payload.get("params", {})
            try:
                state = await asyncio.to_thread(self.controls.execute, action, params)
            except ControlError as exc:
                await websocket.send(
                    build_error(exc.code, exc.message, msg_id=msg_id)
                )
                return
            except Exception as exc:
                logger.exception("Unexpected control failure for %r", action)
                await websocket.send(
                    build_error("INTERNAL_ERROR", str(exc), msg_id=msg_id)
                )
                return

            await websocket.send(
                build_message(
                    "control.ack",
                    {"action": action, "status": "ok", "state": state},
                    msg_id=msg_id,
                )
            )
            return

        if msg_type == "layout.list":
            layouts = self.device_store.list_layouts()
            await websocket.send(
                build_message("layout.list_response", {"layouts": layouts}, msg_id=msg_id)
            )
            return

        if msg_type == "layout.save":
            layout = payload.get("layout")
            if not isinstance(layout, dict):
                await websocket.send(
                    build_error("INVALID_PARAM", "'layout' must be a JSON object.", msg_id=msg_id)
                )
                return
            try:
                updated_at = self.device_store.save_layout(layout)
            except ValueError as exc:
                await websocket.send(
                    build_error("INVALID_PARAM", str(exc), msg_id=msg_id)
                )
                return
            await websocket.send(
                build_message(
                    "layout.saved",
                    {
                        "layout_id": layout.get("layout_id"),
                        "updated_at": updated_at,
                    },
                    msg_id=msg_id,
                )
            )
            return

        if msg_type == "layout.delete":
            layout_id = payload.get("layout_id", "")
            if not isinstance(layout_id, str) or not layout_id.strip():
                await websocket.send(
                    build_error("INVALID_PARAM", "'layout_id' is required.", msg_id=msg_id)
                )
                return
            deleted = self.device_store.delete_layout(layout_id.strip())
            await websocket.send(
                build_message(
                    "layout.deleted",
                    {"layout_id": layout_id.strip(), "deleted": deleted},
                    msg_id=msg_id,
                )
            )
            return

        if msg_type == "shortcuts.list":
            saved = self.device_store.get_shortcuts()
            await websocket.send(
                build_message(
                    "shortcuts.update",
                    {"shortcuts": saved if saved is not None else []},
                    msg_id=msg_id,
                )
            )
            return

        if msg_type == "shortcuts.save":
            raw_shortcuts = payload.get("shortcuts")
            if not isinstance(raw_shortcuts, list):
                await websocket.send(
                    build_error("INVALID_PARAM", "'shortcuts' must be a list.", msg_id=msg_id)
                )
                return
            updated_at = self.device_store.save_shortcuts(raw_shortcuts)
            encoded = build_message(
                "shortcuts.update",
                {"shortcuts": raw_shortcuts, "updated_at": updated_at},
                msg_id=msg_id,
            )
            # Push live shortcut updates to all authenticated clients (phone + web editor)
            for ws, client_session in list(self._clients.items()):
                if client_session.authenticated:
                    try:
                        await ws.send(encoded)
                    except ConnectionClosed:
                        pass
            return

        await websocket.send(
            build_error(
                "UNKNOWN_TYPE",
                f"Unsupported message type: {msg_type}",
                msg_id=msg_id,
            )
        )

    async def _handle_pair_request(
        self,
        websocket: ServerConnection,
        session: _ClientSession,
        payload: dict,
        msg_id: str | None,
    ) -> None:
        pair_code = payload.get("pair_code", "")
        device_name = payload.get("device_name", "Android Device")
        ok, reason = self.pairing_manager.verify_and_consume(pair_code)
        if not ok:
            logger.warning("Pairing failed for %r: %s", device_name, reason)
            logger.info("Active pairing code: %s", self.pairing_manager.current_code())
            await websocket.send(
                build_error("INVALID_PAIR_CODE", reason, msg_id=msg_id)
            )
            return

        device_id, token = self.device_store.register_device(str(device_name))
        session.authenticated = True
        session.device_id = device_id
        session.device_name = str(device_name).strip()[:64] or "Android Device"

        logger.info("Paired device %r (%s)", session.device_name, device_id)
        logger.info(
            "Next pairing code (for additional devices): %s",
            self.pairing_manager.current_code(),
        )
        await websocket.send(
            build_message(
                "auth.pair_response",
                {
                    "device_id": device_id,
                    "token": token,
                    "mac_name": self.mac_name,
                    "agent_version": AGENT_VERSION,
                    "capabilities": self.capabilities(),
                },
                msg_id=msg_id,
            )
        )

    async def _handle_approve_request(
        self,
        websocket: ServerConnection,
        session: _ClientSession,
        payload: dict,
        msg_id: str | None,
    ) -> None:
        device_name = str(payload.get("device_name", "Android Panel")).strip()[:64] or "Android Panel"
        peer = websocket.remote_address
        peer_ip = str(peer[0]) if isinstance(peer, tuple) and peer else "local network"

        logger.info("Requesting macOS popup approval for %r (%s)...", device_name, peer_ip)
        await websocket.send(
            build_message(
                "auth.approval_pending",
                {"message": "Approve the connection popup on your Mac."},
                msg_id=msg_id,
            )
        )

        approved = await asyncio.to_thread(
            self.approval_prompter, device_name, peer_ip
        )
        if not approved:
            logger.warning("Connection denied on Mac for %r (%s)", device_name, peer_ip)
            await websocket.send(
                build_error(
                    "PAIR_DENIED",
                    "Connection was denied or timed out on your Mac.",
                    msg_id=msg_id,
                )
            )
            return

        device_id, token = self.device_store.register_device(device_name)
        session.authenticated = True
        session.device_id = device_id
        session.device_name = device_name
        logger.info("Approved and paired %r (%s)", device_name, device_id)
        await websocket.send(
            build_message(
                "auth.pair_response",
                {
                    "device_id": device_id,
                    "token": token,
                    "mac_name": self.mac_name,
                    "agent_version": AGENT_VERSION,
                    "capabilities": self.capabilities(),
                },
                msg_id=msg_id,
            )
        )

    async def _handle_login(
        self,
        websocket: ServerConnection,
        session: _ClientSession,
        payload: dict,
        msg_id: str | None,
    ) -> None:
        device_id = payload.get("device_id", "")
        token = payload.get("token", "")
        if not isinstance(device_id, str) or not isinstance(token, str):
            await websocket.send(
                build_error("INVALID_PARAM", "device_id and token must be strings.", msg_id=msg_id)
            )
            return

        device_name = self.device_store.verify_token(device_id, token)
        if device_name is None:
            await websocket.send(
                build_error("UNAUTHORIZED", "Invalid device credentials.", msg_id=msg_id)
            )
            return

        session.authenticated = True
        session.device_id = device_id
        session.device_name = device_name
        logger.info("Authenticated paired device %r (%s)", device_name, device_id)
        await websocket.send(
            build_message(
                "auth.ok",
                {
                    "mac_name": self.mac_name,
                    "agent_version": AGENT_VERSION,
                    "capabilities": self.capabilities(),
                },
                msg_id=msg_id,
            )
        )

    async def _broadcast_loop(self) -> None:
        loop = asyncio.get_running_loop()
        while not self._stop_event.is_set():
            await asyncio.sleep(0.25)
            if not self._clients:
                continue

            now = loop.time()
            due: list[tuple[ServerConnection, _ClientSession]] = [
                (ws, session)
                for ws, session in list(self._clients.items())
                if session.authenticated
                and session.interval_s is not None
                and (now - session.last_sent) >= session.interval_s
            ]
            if not due:
                continue

            snapshot = self.collector.collect()
            snapshot["insights"] = self.insights.analyze(snapshot)
            encoded = build_message("metrics.update", snapshot)
            stale: list[ServerConnection] = []

            for ws, session in due:
                try:
                    await ws.send(encoded)
                    session.last_sent = now
                except ConnectionClosed:
                    stale.append(ws)

            for ws in stale:
                self._clients.pop(ws, None)

    def stop(self) -> None:
        self._stop_event.set()

    async def run(self) -> None:
        """Start the WebSocket server (plus optional mDNS) and block until stop()."""
        self._stop_event.clear()
        async with serve(
            self.handle_client,
            self.host,
            self.port,
            ssl=self.ssl_context,
        ) as server:
            sockets = server.sockets or []
            bound_port = sockets[0].getsockname()[1] if sockets else self.port
            scheme = "wss" if self.ssl_context is not None else "ws"
            logger.info(
                "MacPanel AI Agent v%s listening on %s://%s:%d (%s)",
                AGENT_VERSION,
                scheme,
                self.host,
                bound_port,
                self.mac_name,
            )
            if self.enable_mdns:
                self._mdns = MdnsAdvertiser(
                    mac_name=self.mac_name,
                    port=bound_port,
                    agent_version=AGENT_VERSION,
                    use_tls=self.ssl_context is not None,
                )
                await self._mdns.start()

            broadcaster = asyncio.create_task(self._broadcast_loop())
            try:
                await self._stop_event.wait()
            finally:
                broadcaster.cancel()
                try:
                    await broadcaster
                except asyncio.CancelledError:
                    pass
                if self._mdns is not None:
                    await self._mdns.stop()
