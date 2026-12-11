# SPDX-License-Identifier: MIT
"""Release gates reject incomplete or corrupted downloads before publication."""
import importlib.util
import json
from pathlib import Path
import sys
import tempfile
import unittest
import zipfile

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'tools'))
import package_release as package
import release


class PackageReleaseTests(unittest.TestCase):
    def native(self, folder, change_asset=False, omit_checksum=False, machine='AMD64'):
        path = Path(folder) / 'vampyr-0.3.0-windows-x86_64.zip'
        prefix = path.stem + '/'
        files = {'vampyr.exe': b'test binary', 'verification.json': json.dumps({
            'status': 'passed', 'platform': 'Windows', 'machine': machine}).encode()}
        for entry in release.read_json('original/manifest.json')['assets']:
            files['data/' + Path(entry['path']).name] = release.safe_path(entry['path']).read_bytes()
        if change_asset:
            files['data/VAMPYR.EXE'] = b'modified original executable'
        checksums = ''.join(f'{release.digest(data)}  {name}\n' for name, data in files.items()
                            if not (omit_checksum and name == 'vampyr.exe'))
        files['SHA256SUMS'] = checksums.encode()
        package.deterministic_zip(path, [(prefix + name, data) for name, data in files.items()])
        return path

    def test_native_requires_complete_checksums_and_exact_original_assets(self):
        with tempfile.TemporaryDirectory() as folder:
            path = self.native(folder)
            package.validate_native(path, 'windows-x86_64')
            for kwargs in [{'change_asset': True}, {'omit_checksum': True}, {'machine': 'arm64'}]:
                with self.subTest(kwargs=kwargs):
                    path = self.native(folder, **kwargs)
                    with self.assertRaises(release.ReleaseError):
                        package.validate_native(path, 'windows-x86_64')

    def test_corrupt_package_bytes_are_rejected(self):
        with tempfile.TemporaryDirectory() as folder:
            path = self.native(folder)
            with zipfile.ZipFile(path) as archive:
                files = [(name, b'corrupt' if name.endswith('/vampyr.exe') else archive.read(name))
                         for name in archive.namelist()]
            package.deterministic_zip(path, files)
            with self.assertRaisesRegex(release.ReleaseError, 'checksum mismatch'):
                package.validate_native(path, 'windows-x86_64')

    def test_tag_mismatch_and_missing_platform_prevent_assembly(self):
        with tempfile.TemporaryDirectory() as folder:
            artifacts = Path(folder) / 'artifacts'; artifacts.mkdir()
            output = Path(folder) / 'output'
            with self.assertRaisesRegex(release.ReleaseError, 'tag must match'):
                package.assemble(artifacts, output, 'v999.0.0')
            with self.assertRaisesRegex(release.ReleaseError, 'exactly one tested package'):
                package.assemble(artifacts, output, 'v' + release.version())
            self.assertFalse(output.exists())

    def test_zip_paths_and_compression_are_deterministic(self):
        with tempfile.TemporaryDirectory() as folder:
            a, b = Path(folder) / 'a.zip', Path(folder) / 'b.zip'
            entries = [('b', b'B'), ('a', b'A')]
            package.deterministic_zip(a, entries)
            package.deterministic_zip(b, reversed(entries))
            self.assertEqual(a.read_bytes(), b.read_bytes())
            for name in ['../outside', '/absolute', 'a\\b']:
                with self.subTest(name=name), self.assertRaises(release.ReleaseError):
                    package.deterministic_zip(a, [(name, b'bad')])
