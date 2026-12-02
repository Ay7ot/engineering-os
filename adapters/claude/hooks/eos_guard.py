#!/usr/bin/env python3
"""Compatibility shim. Use mide_guard.py; this forwards for one release."""
import os
import sys
from pathlib import Path

try:
    target = Path(__file__).resolve().with_name("mide_guard.py")
    if not target.is_file():
        raise FileNotFoundError(str(target))
    os.execv(sys.executable, [sys.executable, str(target), *sys.argv[1:]])
except BaseException as exc:
    # Claude Code blocks a PreToolUse call only on exit 2. Any other failure
    # would let the tool call proceed, so this shim must fail closed.
    sys.stderr.write(f"eos_guard compatibility shim: cannot launch the guard: {exc}\n")
    sys.exit(2)
