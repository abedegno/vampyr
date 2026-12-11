#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Extract the pinned official macOS FPC binaries into the build directory."""
import hashlib
import os
from pathlib import Path
import platform
import shlex
import subprocess
import urllib.request

ROOT = Path(__file__).resolve().parents[2]
URL = 'https://downloads.sourceforge.net/project/freepascal/Mac%20OS%20X/3.2.2/fpc-3.2.2.intelarm64-macosx.dmg'
SHA256 = '05d4510c8c887e3c68de20272abf62171aa5b2ef1eba6bce25e4c0bc41ba8b7d'


def configure(prefix, output):
    machine = platform.machine().lower()
    arch = 'aarch64' if machine == 'arm64' else 'x86_64'
    if machine not in ('arm64', 'x86_64'):
        raise SystemExit('Unsupported macOS architecture')
    compiler = prefix / 'lib/fpc/3.2.2' / ('ppca64' if arch == 'aarch64' else 'ppcx64')
    sdk = subprocess.check_output(['xcrun', '--show-sdk-path'], text=True).strip()
    output.mkdir(parents=True, exist_ok=True)
    # Ignore system fpc.cfg so an unrelated Homebrew installation cannot leak in.
    args = [str(compiler), '-n', '-Fu' + str(prefix / f'lib/fpc/3.2.2/units/{arch}-darwin/*'), '-XR' + sdk]
    wrapper = output / 'fpc'
    wrapper.write_text('#!/bin/sh\nexec ' + shlex.join(args) + ' "$@"\n')
    wrapper.chmod(0o755)
    assert subprocess.check_output([wrapper, '-iV'], text=True).strip() == '3.2.2'
    return output


def main():
    if platform.system() != 'Darwin':
        raise SystemExit('This setup is only for macOS')
    work = ROOT / 'build/native-fpc-macos'; work.mkdir(parents=True, exist_ok=True)
    archive = work / 'fpc-3.2.2.dmg'
    if not archive.exists():
        urllib.request.urlretrieve(URL, archive)
    if hashlib.sha256(archive.read_bytes()).hexdigest() != SHA256:
        raise SystemExit('Official Free Pascal package checksum mismatch')
    expanded = work / 'expanded'
    if not expanded.exists():
        mount = work / 'image'; mount.mkdir(exist_ok=True)
        subprocess.run(['hdiutil', 'attach', '-readonly', '-nobrowse', '-mountpoint', str(mount), str(archive)], check=True)
        try:
            package = mount / 'fpc-3.2.2-intelarm64-macosx.mpkg/Contents/Packages/fpc-3.2.2-intelarm64-macosx.pkg'
            subprocess.run(['pkgutil', '--expand-full', str(package), str(expanded)], check=True)
        finally:
            subprocess.run(['hdiutil', 'detach', str(mount)], check=True)
    binary = configure(expanded / 'Payload/usr/local', work / 'bin')
    if os.environ.get('GITHUB_PATH'):
        with open(os.environ['GITHUB_PATH'], 'a') as stream:
            stream.write(str(binary) + '\n')
    print('Pinned FPC 3.2.2 ready; add to PATH: ' + str(binary))


if __name__ == '__main__':
    main()
