#!/usr/bin/env python3
# set-last-scan.py — writes the current Unix timestamp as the last email scan time
import pathlib, time
(pathlib.Path.home() / 'Documents/organisation/.last-email-scan').write_text(str(int(time.time())))
