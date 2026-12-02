#!/usr/bin/env python3
"""Compatibility shim. Use scripts/mide_sync.py; this forwards for one release."""
import os
import sys
from pathlib import Path

try:
    target = Path(__file__).resolve().with_name("mide_sync.py")
    if not target.is_file():
        raise FileNotFoundError(str(target))
    os.execv(sys.executable, [sys.executable, str(target), *sys.argv[1:]])
except OSError as exc:
    sys.stderr.write(f"eos_sync compatibility shim: cannot launch the new sync: {exc}\n")
    sys.exit(1)
