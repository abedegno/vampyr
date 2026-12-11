#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Assemble a tagged preview from tested CI artifacts (no Borland compiler needed)."""
import argparse
import json
from pathlib import Path, PurePosixPath
import re
import shutil
import zipfile

import release

PLATFORMS = {
    'windows-x86_64': ('Windows', 'x86_64'),
    'linux-x86_64': ('Linux', 'x86_64'),
    'linux-arm64': ('Linux', 'arm64'),
    'darwin-x86_64': ('Darwin', 'x86_64'),
    'darwin-arm64': ('Darwin', 'arm64'),
}


def safe_member(name):
    parts = PurePosixPath(name).parts
    if not parts or name.startswith('/') or '..' in parts or '\\' in name:
        raise release.ReleaseError(f'Unsafe archive path: {name}')


def validate_native(path, platform):
    system, arch = PLATFORMS[platform]
    prefix = path.stem + '/'
    with zipfile.ZipFile(path) as archive:
        names = archive.namelist()
        if len(names) != len(set(names)):
            raise release.ReleaseError('Duplicate native package entries')
        for name in names:
            safe_member(name)
            if not name.startswith(prefix) or name.endswith('/'):
                raise release.ReleaseError(f'Unexpected native package entry: {name}')
        report = json.loads(archive.read(prefix + 'verification.json'))
        machines = {'arm64': ('arm64', 'aarch64'), 'x86_64': ('x86_64', 'amd64')}
        if (report.get('status') != 'passed' or report.get('platform') != system
                or report.get('machine', '').lower() not in machines[arch]):
            raise release.ReleaseError('Native verification platform/status mismatch')
        inventory = {}
        for line in archive.read(prefix + 'SHA256SUMS').decode().splitlines():
            digest, name = line.split('  ', 1)
            safe_member(name)
            if name in inventory or not re.fullmatch('[0-9a-f]{64}', digest):
                raise release.ReleaseError('Invalid native checksum inventory')
            inventory[name] = digest
        if {prefix + n for n in inventory} != set(names) - {prefix + 'SHA256SUMS'}:
            raise release.ReleaseError('Incomplete native checksum inventory')
        for name, digest in inventory.items():
            if release.digest(archive.read(prefix + name)) != digest:
                raise release.ReleaseError(f'Native checksum mismatch: {name}')
        for entry in release.read_json('original/manifest.json')['assets']:
            name = prefix + 'data/' + PurePosixPath(entry['path']).name
            if release.digest(archive.read(name)) != entry['sha256']:
                raise release.ReleaseError(f'Original packaged asset mismatch: {name}')


def deterministic_zip(destination, entries):
    with zipfile.ZipFile(destination, 'w', compression=zipfile.ZIP_DEFLATED) as archive:
        for name, data in sorted(entries):
            safe_member(name)
            info = zipfile.ZipInfo(name, (1980, 1, 1, 0, 0, 0))
            info.create_system = 3
            info.external_attr = 0o100644 << 16
            archive.writestr(info, data, compress_type=zipfile.ZIP_DEFLATED, compresslevel=9)


def assemble(artifacts, output, tag):
    version = release.version()
    if tag != 'v' + version:
        raise release.ReleaseError('Release tag must match VERSION exactly')
    if output.exists() and any(output.iterdir()):
        raise release.ReleaseError('Use an empty release output directory')
    release.verify()
    native = []
    for platform in PLATFORMS:
        filename = f'vampyr-{version}-{platform}.zip'
        matches = list(artifacts.rglob(filename))
        if len(matches) != 1:
            raise release.ReleaseError(f'Expected exactly one tested package: {filename}')
        validate_native(matches[0], platform)
        native.append(matches[0])
    site = artifacts / 'web-preview'
    required = ['index.html', 'vampyr.wasm', 'assets.json', 'verification.json',
                'audio-chromium.json', 'touch-chromium.json']
    for name in required:
        if not (site / name).is_file():
            raise release.ReleaseError(f'Missing web artifact: {name}')
    reports = {}
    for folder, names in [(site, ['verification.json', 'audio-chromium.json', 'touch-chromium.json']),
                          (artifacts / 'webkit-verification', ['audio-webkit.json', 'touch-webkit.json'])]:
        for name in names:
            report = json.loads((folder / name).read_text())
            if report.get('status') != 'passed':
                raise release.ReleaseError(f'Web verification failed: {name}')
            reports[name] = report
    output.mkdir(parents=True, exist_ok=True)
    for path in native:
        shutil.copy2(path, output / path.name)
    release.source_archive(output / f'vampyr-{version}-source.tar.gz')
    # Hosted CI distributes verified original bytes. A fresh Turbo Pascal rebuild
    # is a separate, explicit workflow requiring the privately supplied compiler.
    manifest = release.read_json('original/manifest.json')
    deterministic_zip(output / f'vampyr-{version}-dos.zip', [
        (PurePosixPath(e['path']).name, release.safe_path(e['path']).read_bytes())
        for e in manifest['assets']])
    entries = []
    for path in site.rglob('*'):
        if path.is_symlink():
            raise release.ReleaseError('Web bundle cannot contain symlinks')
        if path.is_file():
            entries.append((path.relative_to(site).as_posix(), path.read_bytes()))
    entries.append(('SERVING.md', b'Serve this directory using python3 -m http.server 8080, then open http://localhost:8080.\nA local HTTP server is required; file:// URLs cannot run the game.\n'))
    deterministic_zip(output / f'vampyr-{version}-web.zip', entries)
    proof = {
        'version': version, 'tag': tag,
        'commit': release.subprocess.check_output(['git', '-C', str(release.ROOT), 'rev-parse', 'HEAD'], text=True).strip(),
        'dos_packaging': 'preserved-reference integrity check; no fresh Turbo Pascal compilation in hosted CI',
        'original_exe_sha256': release.EXPECTED_EXE,
        'manifest_sha256': release.digest((release.ROOT / 'original/manifest.json').read_bytes()),
        'exhume_revision': release.dependency_revision(), 'web_checks': reports,
        'native_platforms': list(PLATFORMS),
    }
    (output / 'verification.json').write_text(json.dumps(proof, indent=2) + '\n')
    (output / 'SHA256SUMS').write_text(''.join(
        f'{release.digest(p.read_bytes())}  {p.name}\n' for p in sorted(output.iterdir()) if p.is_file()))
    print(f'Assembled release {tag}: {output}')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--artifacts', type=Path, required=True)
    parser.add_argument('--output', type=Path, required=True)
    parser.add_argument('--tag', required=True)
    args = parser.parse_args()
    assemble(args.artifacts, args.output, args.tag)
