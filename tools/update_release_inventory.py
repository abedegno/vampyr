#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Refresh the explicit source archive inventory from staged/tracked files."""
from pathlib import Path
import subprocess

root = Path(__file__).resolve().parents[1]
def tracked(directory):
    return [p for p in subprocess.check_output(
        ['git', '-C', str(directory), 'ls-files', '-z'], text=True).split('\0') if p]
paths = [p for p in tracked(root) if p != 'tools/Exhume']
paths += ['tools/Exhume/' + p for p in tracked(root / 'tools/Exhume')]
(root / 'release-files.txt').write_text('\n'.join(sorted(paths)) + '\n')
print('Updated release-files.txt; review and stage its diff.')
