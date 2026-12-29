"""Real-time macOS system metrics collector backed by psutil."""

from __future__ import annotations

import os
import platform
import re
import socket
import subprocess
import time
from typing import Any

import psutil


class SystemMetricsCollector:
    """Collects CPU, memory, storage, network throughput, and battery stats."""

    def __init__(self, disk_path: str | None = None) -> None:
        if disk_path is None:
            disk_path = (
                "/System/Volumes/Data"
                if os.path.exists("/System/Volumes/Data")
                else "/"
            )
        self._disk_path = disk_path
        # Prime per-CPU percentage counters so the first real sample is meaningful.
        psutil.cpu_percent(interval=None, percpu=True)
        net = psutil.net_io_counters()
        self._last_bytes_sent = net.bytes_sent if net else 0
        self._last_bytes_recv = net.bytes_recv if net else 0
        self._last_net_time = time.monotonic()

    @staticmethod
    def machine_name() -> str:
        """Return a friendly hostname for the Mac."""
        name = socket.gethostname().strip()
        if name.endswith(".local"):
            name = name[:-6]
        return name or platform.node() or "Mac"

    def collect(self) -> dict[str, Any]:
        """Collect one snapshot matching the docs/protocol.md metrics.update payload."""
        per_core = [round(v, 1) for v in psutil.cpu_percent(interval=None, percpu=True)]
        cpu_percent = round(sum(per_core) / len(per_core), 1) if per_core else 0.0

        try:
            load_avg = [round(v, 2) for v in os.getloadavg()]
        except OSError:
            load_avg = [0.0, 0.0, 0.0]

        mem = psutil.virtual_memory()
        disk = psutil.disk_usage(self._disk_path)
        upload_bps, download_bps = self._sample_network_bps()
        battery = self._sample_battery()
        gpu = self._sample_gpu()

        payload: dict[str, Any] = {
            "cpu": {
                "percent": cpu_percent,
                "per_core": per_core,
                "load_avg": load_avg,
            },
            "gpu": gpu,
            "memory": {
                "percent": round(mem.percent, 1),
                # Match psutil's percent calculation ((total - available) / total)
                # so the dashboard gauge percentage and GB ratio always agree.
                "used_bytes": int(max(0, mem.total - mem.available)),
                "total_bytes": int(mem.total),
            },
            "storage": {
                "percent": round(disk.percent, 1),
                "used_bytes": int(disk.used),
                "total_bytes": int(disk.total),
            },
            "network": {
                "upload_bps": round(upload_bps, 1),
                "download_bps": round(download_bps, 1),
            },
            "battery": battery,
        }
        return payload

    def _sample_network_bps(self) -> tuple[float, float]:
        now = time.monotonic()
        elapsed = now - self._last_net_time
        net = psutil.net_io_counters()
        if net is None or elapsed <= 0:
            return 0.0, 0.0

        sent_delta = max(0, net.bytes_sent - self._last_bytes_sent)
        recv_delta = max(0, net.bytes_recv - self._last_bytes_recv)

        self._last_bytes_sent = net.bytes_sent
        self._last_bytes_recv = net.bytes_recv
        self._last_net_time = now

        return sent_delta / elapsed, recv_delta / elapsed

    @staticmethod
    def _sample_battery() -> dict[str, Any] | None:
        sensor = psutil.sensors_battery()
        if sensor is None:
            return None
        return {
            "percent": int(round(sensor.percent)),
            "plugged_in": bool(sensor.power_plugged),
        }

    @staticmethod
    def _sample_gpu() -> dict[str, Any] | None:
        """Read macOS GPU utilization via ioreg without root privileges."""
        if platform.system() != "Darwin":
            return None
        try:
            proc = subprocess.run(
                ["ioreg", "-r", "-d", "1", "-w", "0", "-c", "IOAccelerator"],
                capture_output=True,
                text=True,
                timeout=1.5,
                check=False,
            )
            if proc.returncode != 0 or not proc.stdout:
                return None
            match = re.search(
                r'"Device Utilization %"\s*[:=]\s*(\d+)',
                proc.stdout,
            )
            if not match:
                return None
            return {"percent": float(max(0, min(100, int(match.group(1)))))}
        except (OSError, subprocess.TimeoutExpired):
            return None
