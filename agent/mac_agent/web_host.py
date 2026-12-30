"""Lightweight local HTTP server hosting the built Flutter Web Editor (MacPanel Studio)."""

from __future__ import annotations

import functools
import logging
import threading
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

logger = logging.getLogger("macpanel.agent.web")

DEFAULT_WEB_PORT = 8780


class _QuietHandler(SimpleHTTPRequestHandler):
    def log_message(self, format: str, *args: object) -> None:
        logger.debug("web: " + format, *args)


def default_web_build_dir() -> Path:
    # agent/mac_agent/web_host.py -> repo_root/apps/web_editor/build/web
    return Path(__file__).resolve().parents[2] / "apps" / "web_editor" / "build" / "web"


class WebEditorServer:
    """Serves apps/web_editor/build/web on localhost so no Terminal is needed."""

    def __init__(
        self,
        *,
        host: str = "127.0.0.1",
        port: int = DEFAULT_WEB_PORT,
        web_dir: Path | None = None,
    ) -> None:
        self.host = host
        self.port = port
        self.web_dir = web_dir or default_web_build_dir()
        self._httpd: ThreadingHTTPServer | None = None
        self._thread: threading.Thread | None = None

    def start(self) -> bool:
        if not self.web_dir.is_dir() or not (self.web_dir / "index.html").is_file():
            logger.info("Web Editor build not found at %s (skipping HTTP host).", self.web_dir)
            return False
        handler = functools.partial(_QuietHandler, directory=str(self.web_dir))
        try:
            self._httpd = ThreadingHTTPServer((self.host, self.port), handler)
        except OSError as exc:
            logger.warning("Could not start Web Editor host on %s:%d (%s)", self.host, self.port, exc)
            return False
        self._thread = threading.Thread(
            target=self._httpd.serve_forever,
            name="macpanel-web-editor",
            daemon=True,
        )
        self._thread.start()
        logger.info("MacPanel Studio web editor ready at http://%s:%d", self.host, self.port)
        return True

    def stop(self) -> None:
        if self._httpd is not None:
            self._httpd.shutdown()
            self._httpd.server_close()
            self._httpd = None
