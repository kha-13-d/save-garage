# SPDX-License-Identifier: GPL-3.0-only
"""Entry point for a future bundled CPython iOS host. Not a standalone iOS runtime."""
import os
import runpy
import secrets
from pathlib import Path

def validate(port, token):
    if type(port) is not int or not 1024 <= port <= 65535:
        raise ValueError("Invalid local API port")
    if not isinstance(token, str) or not 32 <= len(token) <= 128 or any(c not in "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-_" for c in token):
        raise ValueError("Invalid session token")

def configure(root, data, port, token):
    root = Path(root).resolve()
    data = Path(data).resolve()
    if not (root / "engine" / "main.py").is_file():
        raise ValueError("Missing bundled engine")
    validate(port, token)
    data.mkdir(parents=True, exist_ok=True)
    os.environ.update({
        "SAVEGARAGE_DATA": str(data),
        "SAVEGARAGE_INPROC": "1",
        "SAVEGARAGE_NETIFS": "1",
        "SAVEGARAGE_HTTP": "python",
        "SAVEGARAGE_NO_BROWSER": "1",
        "SAVEGARAGE_HOST": "127.0.0.1",
        "SAVEGARAGE_ALLOW": "127.0.0.0/8",
        "SAVEGARAGE_PORT": str(port),
        "SAVEGARAGE_TOKEN": token,
        "SAVEGARAGE_SHELL": "ios/prototype",
    })
    return root / "engine" / "main.py"

def start(root, data, port, token):
    """Call once on a dedicated interpreter thread, not the UI thread."""
    import sys
    entry = configure(root, data, port, token)
    sys.argv = [str(entry), "--no-browser"]
    runpy.run_path(str(entry), run_name="__main__")

def new_token():
    return secrets.token_urlsafe(32)
