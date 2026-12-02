#!/usr/bin/env python3
"""Compatibility shim. Use mide_guard.py; this forwards for one release."""
import os
import sys
from pathlib import Path

target = Path(__file__).resolve().with_name("mide_guard.py")
os.execv(sys.executable, [sys.executable, str(target), *sys.argv[1:]])
