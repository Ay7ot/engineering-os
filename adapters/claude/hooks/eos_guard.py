#!/usr/bin/env python3
"""Compatibility shim. Use mide_guard.py; this forwards for one release."""
import os
import sys
from pathlib import Path

target = Path(__file__).resolve().with_name("mide_guard.py")
try:
    os.execv(sys.executable, [sys.executable, str(target), *sys.argv[1:]])
except OSError as exc:
    # Claude Code blocks a PreToolUse call only on exit 2. Any other failure
    # would let the tool call proceed, so this shim must fail closed.
    sys.stderr.write(f"eos_guard compatibility shim: cannot launch {target}: {exc}\n")
    sys.exit(2)
