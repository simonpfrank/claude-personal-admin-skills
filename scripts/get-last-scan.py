#!/usr/bin/env python3
# get-last-scan.py — prints seconds elapsed since last email scan
# Prints 86400 (24 hours) if never scanned or file is corrupt, so callers get a safe default.
import pathlib, time

f = pathlib.Path.home() / 'Documents/organisation/.last-email-scan'
if not f.exists():
    print(86400)
else:
    try:
        elapsed = int(time.time() - int(f.read_text().strip()))
        print(elapsed)
    except (ValueError, OSError):
        print(86400)
