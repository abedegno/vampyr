# SPDX-License-Identifier: MIT
"""Release integrity checks that need no proprietary compiler."""
import hashlib
import importlib.util
from pathlib import Path
import tarfile
import tempfile
import unittest

MODULE=Path(__file__).resolve().parents[1]/'tools/release.py'
spec=importlib.util.spec_from_file_location('vampyr_release',MODULE)
release=importlib.util.module_from_spec(spec)
spec.loader.exec_module(release)

class ReleaseTests(unittest.TestCase):
    def test_modified_file_is_rejected(self):
        with tempfile.TemporaryDirectory() as folder:
            path=Path(folder)/'WORLD.MAP'
            original=b'original game data'
            entry={'path':'WORLD.MAP','bytes':len(original),'sha256':hashlib.sha256(original).hexdigest()}
            path.write_bytes(original)
            release.check_file(entry,path)
            path.write_bytes(b'X'+original[1:])
            with self.assertRaises(release.ReleaseError):
                release.check_file(entry,path)

    def test_release_paths_cannot_escape_repository(self):
        for path in ['../TPC.EXE','/tmp/TPC.EXE','x/../../TPC.EXE','x\\..\\TPC.EXE']:
            with self.subTest(path=path),self.assertRaises(release.ReleaseError):
                release.safe_path(path)

    def test_source_archive_is_deterministic_and_complete(self):
        with tempfile.TemporaryDirectory() as folder:
            a=release.source_archive(Path(folder)/'first.tar.gz')
            b=release.source_archive(Path(folder)/'second.tar.gz')
            self.assertEqual(a.read_bytes(),b.read_bytes())
            with tarfile.open(a,'r:gz') as tar:
                members=tar.getmembers()
                names={m.name for m in members}
                prefix=f'vampyr-{release.version()}/'
                for entry in release.read_json('original/manifest.json')['assets']:
                    name=prefix+entry['path']
                    self.assertIn(name,names)
                    self.assertEqual(hashlib.sha256(tar.extractfile(name).read()).hexdigest(),entry['sha256'])
                for path in ['original/src/VAMPYR.PAS','ports/freepascal/README.md','tools/Exhume/LICENSE',release.VIRTUAL_REVISION]:
                    self.assertIn(prefix+path,names)
                if (release.ROOT/'ports/freepascal/src/VAMPYR.PAS').exists():
                    for path in ['ports/freepascal/src/VAMPYR.PAS','ports/freepascal/src/BGICompat.pas',
                                 'ports/freepascal/native/platform.c','ports/freepascal/vendor/sdl-bgi/SDL2_bgi.c',
                                 'ports/freepascal/build.py','ports/freepascal/test.py']:
                        self.assertIn(prefix+path,names)

                for m in members:
                    self.assertTrue(m.isfile())
                    self.assertEqual(m.mtime,0)
                    self.assertNotIn('.git',Path(m.name).parts)
                    self.assertNotIn('toolchain',Path(m.name).parts)
                    self.assertNotIn(Path(m.name).suffix.upper(),['.OBJ','.TPU','.BGI','.TPL'])

if __name__=='__main__':
    unittest.main()
