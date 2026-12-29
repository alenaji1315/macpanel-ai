"""Local AI-style performance insights, anomaly detection, and alerts (Step 9).

Runs completely locally with no external API keys required.
Uses rolling baselines, trend slopes, thresholds, and psutil process inspection.
"""

from __future__ import annotations

from collections import deque
from typing import Any

import psutil


class PerformanceInsightsEngine:
    """Analyzes rolling Mac telemetry to produce health scores and actionable alerts."""

    def __init__(self, *, history_size: int = 60) -> None:
        self._cpu_history: deque[float] = deque(maxlen=history_size)
        self._mem_history: deque[float] = deque(maxlen=history_size)
        self._down_history: deque[float] = deque(maxlen=history_size)

    def analyze(
        self,
        snapshot: dict[str, Any],
        *,
        include_processes: bool = False,
    ) -> dict[str, Any]:
        """Analyze one metrics snapshot and return structured insights payload."""
        cpu = float((snapshot.get("cpu") or {}).get("percent", 0.0))
        mem = float((snapshot.get("memory") or {}).get("percent", 0.0))
        storage_dict = snapshot.get("storage") or {}
        storage_pct = float(storage_dict.get("percent", 0.0))
        storage_total = float(storage_dict.get("total_bytes", 0.0))
        storage_used = float(storage_dict.get("used_bytes", 0.0))
        free_gb = max(0.0, (storage_total - storage_used) / (1024**3))
        down_bps = float((snapshot.get("network") or {}).get("download_bps", 0.0))
        battery = snapshot.get("battery")

        # Compute baselines BEFORE appending the current sample
        cpu_baseline = (
            sum(self._cpu_history) / len(self._cpu_history)
            if len(self._cpu_history) >= 5
            else None
        )
        down_baseline = (
            sum(self._down_history) / len(self._down_history)
            if len(self._down_history) >= 5
            else None
        )

        self._cpu_history.append(cpu)
        self._mem_history.append(mem)
        self._down_history.append(down_bps)

        alerts: list[dict[str, str]] = []
        score = 100

        # 1. CPU threshold & anomaly spike
        if cpu >= 85:
            score -= 28
            alerts.append(
                {
                    "code": "CPU_CRITICAL",
                    "severity": "critical",
                    "title": f"Critical CPU load ({cpu:.0f}%)",
                    "message": "Your Mac is under sustained heavy CPU pressure.",
                    "suggestion": "Inspect top CPU processes and close unused heavy apps.",
                }
            )
        elif cpu >= 70:
            score -= 14
            alerts.append(
                {
                    "code": "CPU_HIGH",
                    "severity": "warning",
                    "title": f"High CPU load ({cpu:.0f}%)",
                    "message": "CPU usage is elevated above normal desktop levels.",
                    "suggestion": "Check browser tabs, builds, or background sync tasks.",
                }
            )
        elif cpu_baseline is not None and cpu - cpu_baseline >= 25 and cpu >= 45:
            score -= 8
            alerts.append(
                {
                    "code": "CPU_SPIKE",
                    "severity": "warning",
                    "title": f"Sudden CPU spike (+{cpu - cpu_baseline:.0f}%)",
                    "message": f"CPU jumped from baseline {cpu_baseline:.0f}% to {cpu:.0f}%.",
                    "suggestion": "Short spikes are normal when compiling or launching apps.",
                }
            )

        # 2. Memory pressure & growth trend
        if mem >= 90:
            score -= 25
            alerts.append(
                {
                    "code": "MEM_CRITICAL",
                    "severity": "critical",
                    "title": f"Memory nearly full ({mem:.0f}%)",
                    "message": "macOS may swap heavily to disk and feel sluggish.",
                    "suggestion": "Close memory-heavy apps or restart bloated browser tabs.",
                }
            )
        elif mem >= 78:
            score -= 12
            alerts.append(
                {
                    "code": "MEM_HIGH",
                    "severity": "warning",
                    "title": f"High memory usage ({mem:.0f}%)",
                    "message": "Active RAM usage is climbing toward pressure territory.",
                    "suggestion": "Review Docker, IDE windows, or idle Electron apps.",
                }
            )
        elif len(self._mem_history) >= 12:
            growth = self._mem_history[-1] - self._mem_history[0]
            if growth >= 10:
                score -= 6
                alerts.append(
                    {
                        "code": "MEM_TREND",
                        "severity": "info",
                        "title": f"Memory rising (+{growth:.0f}%)",
                        "message": "RAM usage has trended steadily upward recently.",
                        "suggestion": "Keep an eye on long-running processes if it keeps climbing.",
                    }
                )

        # 3. Storage capacity
        if storage_pct >= 92:
            score -= 22
            alerts.append(
                {
                    "code": "DISK_CRITICAL",
                    "severity": "critical",
                    "title": f"Storage almost full ({storage_pct:.0f}%)",
                    "message": f"Only {free_gb:.1f} GB remaining on your Mac volume.",
                    "suggestion": "Clear Downloads, Xcode/Gradle caches, or empty Trash.",
                }
            )
        elif storage_pct >= 85:
            score -= 10
            alerts.append(
                {
                    "code": "DISK_HIGH",
                    "severity": "warning",
                    "title": f"Low disk space ({free_gb:.1f} GB free)",
                    "message": f"Storage is {storage_pct:.0f}% full.",
                    "suggestion": "Consider freeing space to keep macOS updates and swap fast.",
                }
            )

        # 4. Battery drain warning
        if isinstance(battery, dict):
            pct = int(battery.get("percent", 100))
            plugged = bool(battery.get("plugged_in", True))
            if not plugged and pct <= 10:
                score -= 20
                alerts.append(
                    {
                        "code": "BAT_CRITICAL",
                        "severity": "critical",
                        "title": f"Battery critical ({pct}%)",
                        "message": "Unplugged and running very low on charge.",
                        "suggestion": "Connect power or put the Mac to sleep to save work.",
                    }
                )
            elif not plugged and pct <= 20:
                score -= 8
                alerts.append(
                    {
                        "code": "BAT_LOW",
                        "severity": "warning",
                        "title": f"Battery low ({pct}%)",
                        "message": "Running on battery below 20%.",
                        "suggestion": "Plug in your charger soon or lower display brightness.",
                    }
                )

        # 5. Network spike note
        if (
            down_baseline is not None
            and down_bps > 15 * 1024 * 1024
            and down_bps > down_baseline * 3
        ):
            alerts.append(
                {
                    "code": "NET_BURST",
                    "severity": "info",
                    "title": "High download activity",
                    "message": f"Receiving {down_bps / (1024 * 1024):.1f} MB/s (above recent baseline).",
                    "suggestion": "Likely an OS update, cloud sync, or media stream.",
                }
            )

        health_score = max(0, min(100, score))
        summary = (
            alerts[0]["message"]
            if alerts
            else "Your Mac is running smoothly. CPU, memory, and power look balanced."
        )

        payload: dict[str, Any] = {
            "health_score": health_score,
            "summary": summary,
            "alerts": alerts,
        }
        if include_processes:
            payload["top_processes"] = self.sample_top_processes()
        return payload

    @staticmethod
    def sample_top_processes(limit: int = 5) -> list[dict[str, Any]]:
        """Return top resource-consuming processes safely."""
        rows = PerformanceInsightsEngine.sample_running_processes(limit=limit)
        return rows

    @staticmethod
    def sample_running_processes(
        limit: int = 60,
        *,
        sort_by: str = "memory",
    ) -> list[dict[str, Any]]:
        """Return currently running Mac processes with PID, CPU%, RAM%, and MB."""
        rows: list[dict[str, Any]] = []
        for proc in psutil.process_iter(
            ["pid", "name", "cpu_percent", "memory_percent", "memory_info", "status"]
        ):
            try:
                info = proc.info
                name = str(info.get("name") or "Process").strip()
                if not name:
                    continue
                cpu_pct = float(info.get("cpu_percent") or 0.0)
                mem_pct = float(info.get("memory_percent") or 0.0)
                mem_info = info.get("memory_info")
                mem_mb = (
                    round(float(mem_info.rss) / (1024 * 1024), 1)
                    if mem_info is not None
                    else 0.0
                )
                rows.append(
                    {
                        "pid": int(info.get("pid") or 0),
                        "name": name,
                        "cpu_percent": round(cpu_pct, 1),
                        "memory_percent": round(mem_pct, 1),
                        "memory_mb": mem_mb,
                        "status": str(info.get("status") or "running"),
                    }
                )
            except (psutil.NoSuchProcess, psutil.AccessDenied, psutil.ZombieProcess):
                continue

        if sort_by == "cpu":
            rows.sort(key=lambda r: (r["cpu_percent"], r["memory_percent"]), reverse=True)
        elif sort_by == "name":
            rows.sort(key=lambda r: r["name"].lower())
        else:
            rows.sort(key=lambda r: (r["memory_percent"], r["cpu_percent"]), reverse=True)

        clamped = max(1, min(150, int(limit)))
        return rows[:clamped]
