#!/usr/bin/env python3
"""Compatibility shim. The MCP server moved to mcp/mide-memory/server.py."""
import os
import sys
from pathlib import Path

try:
    target = Path(__file__).resolve().parent.parent / "mide-memory" / "server.py"
    if not target.is_file():
        raise FileNotFoundError(str(target))
    os.execv(sys.executable, [sys.executable, str(target), *sys.argv[1:]])
except OSError as exc:
    sys.stderr.write(f"mide-memory compatibility shim: cannot launch the new server: {exc}\n")
    sys.exit(1)
