#!/usr/bin/env python3
"""Compatibility shim. Use scripts/mide_sync.py; this forwards for one release."""
import os
import sys
from pathlib import Path

target = Path(__file__).resolve().with_name("mide_sync.py")
try:
    os.execv(sys.executable, [sys.executable, str(target), *sys.argv[1:]])
except OSError as exc:
    sys.stderr.write(f"eos_sync compatibility shim: cannot launch {target}: {exc}\n")
    sys.exit(1)
