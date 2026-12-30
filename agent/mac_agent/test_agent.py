"""Unit and WebSocket integration tests for the MacPanel AI macOS agent."""

from __future__ import annotations

import asyncio
import json
import tempfile
import unittest
from pathlib import Path

from websockets.asyncio.client import connect
from websockets.asyncio.server import serve

from controls import ControlError, MacControlExecutor
from insights import PerformanceInsightsEngine
from metrics import SystemMetricsCollector
from pairing import PairingManager
from protocol import PROTOCOL_VERSION, build_message, parse_message
from server import MacPanelAgentServer
from storage import DeviceStore


class ProtocolTests(unittest.TestCase):
    def test_build_and_parse_roundtrip(self) -> None:
        raw = build_message("ping", {"hello": "world"}, msg_id="req-1")
        msg_type, payload, msg_id = parse_message(raw)
        self.assertEqual(msg_type, "ping")
        self.assertEqual(payload, {"hello": "world"})
        self.assertEqual(msg_id, "req-1")

    def test_parse_rejects_bad_version(self) -> None:
        bad = json.dumps({"version": 99, "type": "ping", "payload": {}})
        with self.assertRaises(ValueError):
            parse_message(bad)

    def test_parse_rejects_invalid_json(self) -> None:
        with self.assertRaises(ValueError):
            parse_message("{not-json")


class MetricsTests(unittest.TestCase):
    def test_collect_matches_protocol_shape(self) -> None:
        collector = SystemMetricsCollector()
        data = collector.collect()

        self.assertIn("cpu", data)
        self.assertIn("memory", data)
        self.assertIn("storage", data)
        self.assertIn("network", data)
        self.assertIn("battery", data)

        self.assertGreaterEqual(data["cpu"]["percent"], 0.0)
        self.assertLessEqual(data["cpu"]["percent"], 100.0)
        self.assertGreater(data["memory"]["total_bytes"], 0)
        self.assertGreater(data["storage"]["total_bytes"], 0)
        self.assertGreaterEqual(data["network"]["upload_bps"], 0.0)
        self.assertGreaterEqual(data["network"]["download_bps"], 0.0)


class ControlsTests(unittest.TestCase):
    def test_allowlist_and_param_validation(self) -> None:
        calls: list[list[str]] = []

        def fake_runner(cmd: list[str]) -> str:
            calls.append(cmd)
            if "output volume of" in " ".join(cmd):
                return "55,false"
            if "Spotify" in " ".join(cmd):
                return "Spotify"
            return "true"

        executor = MacControlExecutor(runner=fake_runner)

        with self.assertRaises(ControlError) as ctx:
            executor.execute("shell.exec", {"cmd": "rm -rf /"})
        self.assertEqual(ctx.exception.code, "INVALID_ACTION")

        with self.assertRaises(ControlError):
            executor.execute("volume.set", {"level": "loud"})

        state = executor.execute("volume.set", {"level": 120})
        self.assertEqual(state["volume"], 100)
        self.assertIn("100", " ".join(calls[-1]))

        vol_state = executor.execute("volume.get")
        self.assertEqual(vol_state, {"volume": 55, "muted": False})

        media_state = executor.execute("media.play_pause")
        self.assertEqual(media_state["player"], "Spotify")

        dark_state = executor.execute("system.dark_mode")
        self.assertTrue(dark_state["dark_mode"])

        app_state = executor.execute("app.open", {"name": "Calculator"})
        self.assertEqual(app_state["app"], "Calculator")

        with self.assertRaises(ControlError):
            executor.execute("url.open", {"url": "file:///etc/passwd"})

        url_state = executor.execute("url.open", {"url": "https://github.com"})
        self.assertIn("github.com", url_state["message"])

        ytm_state = executor.execute(
            "chrome.open_url", {"url": "https://music.youtube.com"}
        )
        self.assertIn("Chrome", ytm_state["message"])
        self.assertIn("Google Chrome", calls[-1])

        lock_state = executor.execute("system.lock")
        self.assertIn("locked", lock_state["message"].lower())
        self.assertIn("osascript", calls[-1])

        # Safety: refuse killing PID 1 or own PID
        with self.assertRaises(ControlError):
            executor.execute("process.kill", {"pid": 1})

        import os

        with self.assertRaises(ControlError):
            executor.execute("process.kill", {"pid": os.getpid()})


class InsightsTests(unittest.TestCase):
    def test_insights_flags_high_cpu_disk_and_low_battery(self) -> None:
        engine = PerformanceInsightsEngine()
        stressed = {
            "cpu": {"percent": 88.0},
            "memory": {"percent": 91.0},
            "storage": {
                "percent": 94.0,
                "used_bytes": 470 * 1024**3,
                "total_bytes": 500 * 1024**3,
            },
            "network": {"download_bps": 1000.0},
            "battery": {"percent": 8, "plugged_in": False},
        }
        report = engine.analyze(stressed, include_processes=False)
        self.assertLess(report["health_score"], 40)
        codes = {a["code"] for a in report["alerts"]}
        self.assertIn("CPU_CRITICAL", codes)
        self.assertIn("MEM_CRITICAL", codes)
        self.assertIn("DISK_CRITICAL", codes)
        self.assertIn("BAT_CRITICAL", codes)

    def test_insights_reports_healthy_baseline(self) -> None:
        engine = PerformanceInsightsEngine()
        calm = {
            "cpu": {"percent": 18.0},
            "memory": {"percent": 45.0},
            "storage": {
                "percent": 50.0,
                "used_bytes": 250 * 1024**3,
                "total_bytes": 500 * 1024**3,
            },
            "network": {"download_bps": 500.0},
            "battery": {"percent": 85, "plugged_in": True},
        }
        report = engine.analyze(calm)
        self.assertEqual(report["health_score"], 100)
        self.assertEqual(report["alerts"], [])

    def test_sample_running_processes_returns_pid_and_memory(self) -> None:
        procs = PerformanceInsightsEngine.sample_running_processes(limit=10)
        self.assertGreater(len(procs), 0)
        self.assertLessEqual(len(procs), 10)
        first = procs[0]
        self.assertIn("pid", first)
        self.assertIn("name", first)
        self.assertIn("cpu_percent", first)
        self.assertIn("memory_percent", first)
        self.assertIn("memory_mb", first)


class SecurityAndPairingTests(unittest.TestCase):
    def test_pairing_manager_rotates_on_success_and_lockout(self) -> None:
        pm = PairingManager(ttl_seconds=60, max_attempts=2)
        first = pm.current_code()
        self.assertEqual(len(first), 6)

        ok, _ = pm.verify_and_consume("000000" if first != "000000" else "111111")
        self.assertFalse(ok)
        self.assertEqual(pm.failed_attempts, 1)

        ok, msg = pm.verify_and_consume("999999" if first != "999999" else "888888")
        self.assertFalse(ok)
        self.assertIn("rotated", msg.lower())
        self.assertEqual(pm.failed_attempts, 0)

        active = pm.current_code()
        ok, _ = pm.verify_and_consume(active)
        self.assertTrue(ok)

    def test_device_store_hashes_tokens_and_revokes(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            store = DeviceStore(Path(tmp) / "agent.db")
            device_id, token = store.register_device("Pixel 8")

            self.assertEqual(store.verify_token(device_id, token), "Pixel 8")
            self.assertIsNone(store.verify_token(device_id, "wrong-token"))

            devices = store.list_devices()
            self.assertEqual(len(devices), 1)
            self.assertNotIn("token_hash", devices[0])

            self.assertTrue(store.revoke_device(device_id))
            self.assertIsNone(store.verify_token(device_id, token))

    def test_layout_storage_crud(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            store = DeviceStore(Path(tmp) / "agent.db")
            sample = {
                "layout_id": "creator",
                "name": "Creator Desk",
                "theme": "sky_light",
                "grid_columns": 4,
                "widgets": [],
            }
            store.save_layout(sample)
            layouts = store.list_layouts()
            self.assertEqual(len(layouts), 1)
            self.assertEqual(layouts[0]["name"], "Creator Desk")

            self.assertTrue(store.delete_layout("creator"))
            self.assertEqual(store.list_layouts(), [])

    def test_shortcuts_storage_roundtrip(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            store = DeviceStore(Path(tmp) / "agent.db")
            self.assertIsNone(store.get_shortcuts())
            items = [
                {"id": "s1", "title": "Chrome", "action": "app.open", "params": {"name": "Google Chrome"}}
            ]
            store.save_shortcuts(items)
            loaded = store.get_shortcuts()
            self.assertEqual(loaded, items)


class ServerIntegrationTests(unittest.IsolatedAsyncioTestCase):
    async def test_auth_gating_pairing_login_and_controls(self) -> None:
        commands_run: list[list[str]] = []

        def fake_runner(cmd: list[str]) -> str:
            commands_run.append(cmd)
            return "42,false"

        with tempfile.TemporaryDirectory() as tmp:
            store = DeviceStore(Path(tmp) / "agent.db")
            pairing = PairingManager(ttl_seconds=120, max_attempts=3)
            initial_code = pairing.current_code()

            agent = MacPanelAgentServer(
                host="127.0.0.1",
                port=0,
                device_store=store,
                pairing_manager=pairing,
                control_executor=MacControlExecutor(runner=fake_runner),
                auth_required=True,
                enable_mdns=False,
            )

            async with serve(agent.handle_client, "127.0.0.1", 0) as ws_server:
                port = ws_server.sockets[0].getsockname()[1]
                url = f"ws://127.0.0.1:{port}"

                async with connect(url) as client:
                    welcome = json.loads(await asyncio.wait_for(client.recv(), timeout=2))
                    self.assertEqual(welcome["version"], PROTOCOL_VERSION)
                    self.assertEqual(welcome["type"], "agent.welcome")
                    self.assertIn("volume", welcome["payload"]["capabilities"])

                    await client.send(
                        build_message("metrics.subscribe", {"interval_ms": 500}, msg_id="u1")
                    )
                    unauth = json.loads(await asyncio.wait_for(client.recv(), timeout=2))
                    self.assertEqual(unauth["payload"]["code"], "UNAUTHORIZED")

                    await client.send(
                        build_message(
                            "auth.pair_request",
                            {"device_name": "Test Phone", "pair_code": initial_code},
                            msg_id="p1",
                        )
                    )
                    paired = json.loads(await asyncio.wait_for(client.recv(), timeout=2))
                    self.assertEqual(paired["type"], "auth.pair_response")
                    device_id = paired["payload"]["device_id"]
                    token = paired["payload"]["token"]

                    # Allowlisted control succeeds
                    await client.send(
                        build_message(
                            "control.execute",
                            {"action": "volume.set", "params": {"level": 70}},
                            msg_id="c1",
                        )
                    )
                    ack = json.loads(await asyncio.wait_for(client.recv(), timeout=2))
                    self.assertEqual(ack["type"], "control.ack")
                    self.assertEqual(ack["id"], "c1")
                    self.assertEqual(ack["payload"]["state"]["volume"], 70)

                    # Non-allowlisted action is blocked
                    await client.send(
                        build_message(
                            "control.execute",
                            {"action": "exec.arbitrary", "params": {}},
                            msg_id="c2",
                        )
                    )
                    err = json.loads(await asyncio.wait_for(client.recv(), timeout=2))
                    self.assertEqual(err["type"], "error")
                    self.assertEqual(err["payload"]["code"], "INVALID_ACTION")

                async with connect(url) as client2:
                    await asyncio.wait_for(client2.recv(), timeout=2)
                    await client2.send(
                        build_message(
                            "auth.login",
                            {"device_id": device_id, "token": token},
                            msg_id="l1",
                        )
                    )
                    ok_msg = json.loads(await asyncio.wait_for(client2.recv(), timeout=2))
                    self.assertEqual(ok_msg["type"], "auth.ok")

                    await client2.send(build_message("metrics.once", {}, msg_id="m1"))
                    snap = json.loads(await asyncio.wait_for(client2.recv(), timeout=2))
                    self.assertEqual(snap["type"], "metrics.update")

        self.assertEqual(len(commands_run), 1)

    async def test_one_tap_macos_approval_allow_and_deny(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            store = DeviceStore(Path(tmp) / "agent.db")
            allow_flag = [True]

            agent = MacPanelAgentServer(
                host="127.0.0.1",
                port=0,
                device_store=store,
                approval_prompter=lambda name, ip: allow_flag[0],
                auth_required=True,
                enable_mdns=False,
            )

            async with serve(agent.handle_client, "127.0.0.1", 0) as ws_server:
                port = ws_server.sockets[0].getsockname()[1]
                url = f"ws://127.0.0.1:{port}"

                # Allow flow
                async with connect(url) as client:
                    await asyncio.wait_for(client.recv(), timeout=2)  # welcome
                    await client.send(
                        build_message(
                            "auth.approve_request",
                            {"device_name": "Pixel 9"},
                            msg_id="a1",
                        )
                    )
                    pending = json.loads(await asyncio.wait_for(client.recv(), timeout=2))
                    self.assertEqual(pending["type"], "auth.approval_pending")
                    ok = json.loads(await asyncio.wait_for(client.recv(), timeout=2))
                    self.assertEqual(ok["type"], "auth.pair_response")
                    self.assertIn("token", ok["payload"])

                # Deny flow
                allow_flag[0] = False
                async with connect(url) as client2:
                    await asyncio.wait_for(client2.recv(), timeout=2)  # welcome
                    await client2.send(
                        build_message(
                            "auth.approve_request",
                            {"device_name": "Unknown Phone"},
                            msg_id="a2",
                        )
                    )
                    pending2 = json.loads(await asyncio.wait_for(client2.recv(), timeout=2))
                    self.assertEqual(pending2["type"], "auth.approval_pending")
                    denied = json.loads(await asyncio.wait_for(client2.recv(), timeout=2))
                    self.assertEqual(denied["type"], "error")
                    self.assertEqual(denied["payload"]["code"], "PAIR_DENIED")


if __name__ == "__main__":
    unittest.main()
