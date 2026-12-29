"""Optional async mDNS advertiser (_macpanel._tcp.local.) using AsyncZeroconf."""

from __future__ import annotations

import logging
import socket

logger = logging.getLogger("macpanel.agent.mdns")

SERVICE_TYPE = "_macpanel._tcp.local."


def detect_lan_ip() -> str:
    """Best-effort detection of the Mac's primary local network IP."""
    sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    try:
        sock.connect(("10.255.255.255", 1))
        ip = sock.getsockname()[0]
    except OSError:
        ip = "127.0.0.1"
    finally:
        sock.close()
    return ip


class MdnsAdvertiser:
    """Advertises the MacPanel AI agent over Bonjour/mDNS without blocking asyncio."""

    def __init__(
        self,
        *,
        mac_name: str,
        port: int,
        agent_version: str,
        use_tls: bool = False,
    ) -> None:
        self._mac_name = mac_name
        self._port = port
        self._agent_version = agent_version
        self._use_tls = use_tls
        self._async_zc = None
        self._service_info = None
        self.active = False

    async def start(self) -> bool:
        """Start advertising via AsyncZeroconf. Returns True if active."""
        try:
            from zeroconf import ServiceInfo  # type: ignore[import-not-found]
            from zeroconf.asyncio import AsyncZeroconf  # type: ignore[import-not-found]
        except ImportError:
            logger.info(
                "mDNS advertising skipped (optional package 'zeroconf' not installed)."
            )
            return False

        ip = detect_lan_ip()
        safe_name = (
            "".join(
                ch for ch in self._mac_name if ch.isalnum() or ch in ("-", "_", " ")
            ).strip()
            or "MacPanel"
        )
        service_name = f"{safe_name}.{SERVICE_TYPE}"

        properties = {
            "version": self._agent_version,
            "name": self._mac_name,
            "tls": "1" if self._use_tls else "0",
        }
        azc = None
        try:
            info = ServiceInfo(
                SERVICE_TYPE,
                service_name,
                addresses=[socket.inet_aton(ip)],
                port=self._port,
                properties=properties,
                server=f"{safe_name.replace(' ', '-').lower()}.local.",
            )
            azc = AsyncZeroconf()
            await azc.async_register_service(info, cooperating_responders=True)
            self._async_zc = azc
            self._service_info = info
            self.active = True
            logger.info(
                "Advertising mDNS service %s at %s:%d",
                service_name,
                ip,
                self._port,
            )
            return True
        except Exception as exc:
            logger.warning(
                "mDNS advertising unavailable (%s); continuing without it. "
                "You can still connect using IP %s:%d.",
                exc,
                ip,
                self._port,
            )
            if azc is not None:
                try:
                    await azc.async_close()
                except Exception:
                    pass
            return False

    async def stop(self) -> None:
        if not self.active:
            return
        azc = self._async_zc
        info = self._service_info
        self._async_zc = None
        self._service_info = None
        self.active = False
        try:
            if azc is not None and info is not None:
                await azc.async_unregister_service(info)
                await azc.async_close()
        except Exception as exc:  # pragma: no cover - defensive cleanup
            logger.debug("mDNS stop error: %s", exc)
