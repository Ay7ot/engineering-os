#!/usr/bin/env python3
"""Compatibility shim. The MCP server moved to mcp/mide-memory/server.py."""
import os
import sys
from pathlib import Path

target = Path(__file__).resolve().parent.parent / "mide-memory" / "server.py"
os.execv(sys.executable, [sys.executable, str(target), *sys.argv[1:]])
