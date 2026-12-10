#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Verify, rebuild and package the Vampyr preservation monorepo (Python 3.11+)."""
from __future__ import annotations
import argparse
import gzip
import hashlib
import io
import json
import os
from pathlib import Path, PurePosixPath
import re
import shutil
import struct
import subprocess
import sys
import tarfile
import zipfile

ROOT = Path(__file__).resolve().parents[1]
EXHUME = ROOT / 'tools/Exhume'
VIRTUAL_REVISION = 'tools/Exhume/UPSTREAM_REVISION'
REFERENCE = 'assets/original/VAMPYR.EXE'
EXPECTED_EXE = 'efcb03d74aa640742afbcdfdae4ac036ddd0a28d5f583e8cb25f6f534a579e95'
REBUILT = ROOT / 'build/tp/rebuild/VAMPYR.EXE'

class ReleaseError(Exception):
    pass

def digest(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()

def read_json(name: str):
    return json.loads((ROOT / name).read_text())

def safe_path(name: str) -> Path:
    p = PurePosixPath(name)
    if p.is_absolute() or '..' in p.parts or '\\' in name or not p.parts:
        raise ReleaseError(f'Unsafe release path: {name!r}')
    path = ROOT.joinpath(*p.parts)
    if path.is_symlink() or not path.resolve().is_relative_to(ROOT.resolve()):
        raise ReleaseError(f'Release path escapes the repository: {name!r}')
    return path

def check_file(entry: dict, path: Path | None = None):
    path = path if path is not None else safe_path(entry['path'])
    if not path.is_file():
        raise ReleaseError(f'Missing file: {entry["path"]}')
    data = path.read_bytes()
    if len(data) != entry['bytes'] or digest(data) != entry['sha256']:
        raise ReleaseError(f'Content mismatch: {entry["path"]}')

def dependency_revision() -> str:
    if (EXHUME / '.git').exists():
        return subprocess.check_output(['git', '-C', str(EXHUME), 'rev-parse', 'HEAD'], text=True).strip()
    path = ROOT / VIRTUAL_REVISION
    if path.is_file():
        return path.read_text().strip()
    raise ReleaseError('Exhume is missing. Run git submodule update --init --recursive.')

def verify():
    manifest = read_json('original/manifest.json')
    for entry in manifest['assets'] + manifest['sources']:
        check_file(entry)
    expected_assets = {e['path'] for e in manifest['assets']}
    actual_assets = {p.relative_to(ROOT).as_posix() for p in (ROOT/'assets/original').iterdir()
                     if p.is_file() and not p.name.startswith('.')}
    if expected_assets != actual_assets:
        raise ReleaseError(f'Original asset inventory changed: {sorted(expected_assets ^ actual_assets)}')
    expected_sources = {e['path'] for e in manifest['sources']}
    actual_sources = {p.relative_to(ROOT).as_posix() for p in (ROOT/'original/src').glob('*.PAS')}
    if expected_sources != actual_sources:
        raise ReleaseError('Recovered Pascal source inventory changed; review and update the manifest.')
    check_file({'path':REFERENCE, 'bytes':180592, 'sha256':EXPECTED_EXE})
    lock = read_json('original/toolchain.lock.json')
    if dependency_revision() != lock['exhume']['revision']:
        raise ReleaseError('Exhume revision differs from original/toolchain.lock.json.')
    if (EXHUME/'.git').exists():
        changed = subprocess.check_output(['git','-C',str(EXHUME),'status','--porcelain','--untracked-files=no'],text=True)
        if changed.strip():
            raise ReleaseError('Exhume has modified tracked files; use the pinned unmodified revision.')
    proof = read_json('original/re/rebuild-proof.json')
    for entry in manifest['sources']:
        if proof['source_files'].get(entry['path']) != entry['sha256']:
            raise ReleaseError(f'Source proof is stale: {entry["path"]}')
    if proof['sha256'] != EXPECTED_EXE:
        raise ReleaseError('Executable proof disagrees with the reference.')
    print(f'Verified {len(manifest["assets"])} original files and {len(manifest["sources"])} Pascal files.', flush=True)

def toolchain_home(value: str | None) -> Path:
    return Path(value or os.environ.get('TP_HOME', str(ROOT/'toolchain/tp55'))).expanduser().resolve()

def toolchain_files(home: Path) -> dict[str, Path]:
    if not home.is_dir():
        raise ReleaseError(f'Toolchain directory missing: {home}. See docs/build.md.')
    available = {p.name.upper():p for p in home.iterdir() if p.is_file()}
    lock = read_json('original/toolchain.lock.json')
    result = {}
    for name, sha in lock['files'].items():
        path = available.get(name.upper())
        if path is None:
            raise ReleaseError(f'{name} is required in {home}. See docs/build.md.')
        if digest(path.read_bytes()) != sha:
            raise ReleaseError(f'{name} has the wrong SHA-256; use the pinned Turbo Pascal 5.5 files.')
        result[name] = path
    return result

def doctor(home: Path):
    verify()
    if sys.version_info < (3,11):
        raise ReleaseError('Python 3.11 or later is required.')
    if not shutil.which('node'):
        raise ReleaseError('Node.js 18 or later must be on PATH.')
    node_version = subprocess.check_output(['node','--version'],text=True).strip()
    if int(node_version.lstrip('v').split('.')[0]) < 18:
        raise ReleaseError('Node.js 18 or later is required.')
    emulator = os.environ.get('EXHUME_DOSBOX_X') or shutil.which('dosbox-x')
    if not emulator or not Path(emulator).is_file():
        raise ReleaseError('DOSBox-X must be on PATH, or set EXHUME_DOSBOX_X to its executable.')
    files = toolchain_files(home)
    print(f'Toolchain hashes verified; Node {node_version}; DOSBox-X available.',flush=True)
    return files

def driver_object(data: bytes) -> bytes:
    """Emit the same OMF object as Borland BINOBJ for EGAVGADriver."""
    def record(kind, body):
        raw = struct.pack('<BH',kind,len(body)+1)+body
        return raw+bytes([(-sum(raw)) & 255])
    if len(data)>65535:
        raise ReleaseError('Driver does not fit a 16-bit segment.')
    obj = record(0x80,b'\x02::')+record(0x96,b'\0\x04CODE\0')
    obj += record(0x98,b'\x28'+struct.pack('<H',len(data))+b'\x02\x01\x01')
    obj += record(0x90,b'\0\x01\x0cEGAVGADRIVER\0\0\0')
    for offset in range(0,len(data),1024):
        obj += record(0xa0,b'\x01'+struct.pack('<H',offset)+data[offset:offset+1024])
    return obj+record(0x8a,b'\0')

def assert_rebuilt():
    if not REBUILT.is_file():
        raise ReleaseError('No rebuilt executable. Run the build command first.')
    ref = (ROOT/REFERENCE).read_bytes()
    built = REBUILT.read_bytes()
    if built != ref:
        raise ReleaseError('Rebuild differs from the original complete EXE, including its header.')
    print(f'Full file match: {len(built)} bytes; SHA-256 {digest(built)}',flush=True)

def build(home: Path, full=False):
    files = doctor(home)
    obj = driver_object(files['EGAVGA.BGI'].read_bytes())
    if digest(obj) != read_json('original/toolchain.lock.json')['generated_object_sha256']:
        raise ReleaseError('Generated EGAVGA.OBJ differs from the locked object.')
    (ROOT/'original/src/EGAVGA.OBJ').write_bytes(obj)
    env = os.environ.copy()
    env['TP_HOME'] = str(home)
    env['EXHUME_DOS'] = 'dosbox-x'
    command = [sys.executable,str(EXHUME/'tools/gate.py'),'--config',str(ROOT/'exhume.toml')]
    command += ['check','--all','--fail-test'] if full else ['exact']
    subprocess.run(command,cwd=ROOT,env=env,check=True)
    assert_rebuilt()
    proof = {'reference':REFERENCE,'rebuilt':'build/tp/rebuild/VAMPYR.EXE','bytes':180592,
             'sha256':EXPECTED_EXE,'all_file_bytes_identical':True,
             'source_manifest_sha256':digest((ROOT/'original/manifest.json').read_bytes()),
             'toolchain_lock_sha256':digest((ROOT/'original/toolchain.lock.json').read_bytes()),
             'exhume_revision':dependency_revision(),'full_routine_gate':full}
    path=ROOT/'build/release/verification.json'
    path.parent.mkdir(parents=True,exist_ok=True)
    path.write_text(json.dumps(proof,indent=2)+'\n')

def version() -> str:
    value=(ROOT/'VERSION').read_text().strip()
    if not re.fullmatch(r'\d+\.\d+\.\d+(?:-[A-Za-z0-9.]+)?',value):
        raise ReleaseError('VERSION must contain a release version such as 0.1.0.')
    return value

def release_entries():
    names=(ROOT/'release-files.txt').read_text().splitlines()
    if len(names)!=len(set(names)):
        raise ReleaseError('Duplicate release file entries.')
    if (ROOT/'.git').exists() and (EXHUME/'.git').exists():
        root_files=subprocess.check_output(['git','-C',str(ROOT),'ls-files','-z'],text=True).split('\0')
        dependency_files=subprocess.check_output(['git','-C',str(EXHUME),'ls-files','-z'],text=True).split('\0')
        expected={p for p in root_files if p and p!='tools/Exhume'}
        expected.update('tools/Exhume/'+p for p in dependency_files if p)
        if set(names)!=expected:
            raise ReleaseError('Release inventory differs from tracked files; review release-files.txt: '+str(sorted(set(names)^expected)))

    for name in sorted(names):
        path=safe_path(name)
        parts=PurePosixPath(name).parts
        if any(x in parts for x in ['.git','build','dist','toolchain','__pycache__']):
            raise ReleaseError(f'Private/build file in release inventory: {name}')
        if path.suffix.upper() in ('.OBJ','.TPU','.BGI','.TPL'):
            raise ReleaseError(f'Compiler-generated/vendor file in release inventory: {name}')
        if path.name.upper() in ('TPC.EXE','BPC.EXE','TASM.EXE','TURBO.EXE'):
            raise ReleaseError(f'Compiler in release inventory: {name}')
        if not path.is_file():
            raise ReleaseError(f'Release inventory file missing: {name}')
        yield name,path.read_bytes()
    # This makes the pinned dependency identifiable in a self-contained tarball.
    yield VIRTUAL_REVISION,(dependency_revision()+'\n').encode()

def source_archive(destination: Path):
    verify()
    destination.parent.mkdir(parents=True,exist_ok=True)
    prefix=f'vampyr-{version()}'
    with destination.open('wb') as raw:
        with gzip.GzipFile(filename='',mode='wb',fileobj=raw,mtime=0) as gz:
            with tarfile.open(mode='w',fileobj=gz,format=tarfile.USTAR_FORMAT) as tar:
                for name,data in release_entries():
                    entry=tarfile.TarInfo(prefix+'/'+name)
                    entry.size=len(data);entry.mtime=0;entry.mode=0o644
                    entry.uid=entry.gid=0;entry.uname=entry.gname=''
                    tar.addfile(entry,io.BytesIO(data))
    return destination

def dos_archive(destination: Path):
    assert_rebuilt()
    with zipfile.ZipFile(destination,'w',compression=zipfile.ZIP_DEFLATED,compresslevel=9) as z:
        for entry in read_json('original/manifest.json')['assets']:
            name=PurePosixPath(entry['path']).name
            data=REBUILT.read_bytes() if name=='VAMPYR.EXE' else safe_path(entry['path']).read_bytes()
            info=zipfile.ZipInfo(name,date_time=(1980,1,1,0,0,0))
            info.compress_type=zipfile.ZIP_DEFLATED;info.create_system=3
            info.external_attr=0o100644<<16
            z.writestr(info,data,compresslevel=9)
    return destination

def dist(home: Path):
    build(home,full=True)
    out=ROOT/'dist';out.mkdir(exist_ok=True)
    paths=[source_archive(out/f'vampyr-{version()}-source.tar.gz'),dos_archive(out/f'vampyr-{version()}-dos.zip')]
    proof=out/'verification.json'
    shutil.copy2(ROOT/'build/release/verification.json',proof);paths.append(proof)
    (out/'SHA256SUMS').write_text(''.join(f'{digest(p.read_bytes())}  {p.name}\n'for p in paths))
    print('Release artifacts: '+str(out),flush=True)

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('command',choices=['verify','doctor','build','check','source','dist'])
    parser.add_argument('--toolchain',help='Directory containing the four pinned Turbo Pascal files.')
    args=parser.parse_args()
    try:
        if args.command=='verify':verify()
        elif args.command=='doctor':doctor(toolchain_home(args.toolchain))
        elif args.command in ('build','check'):build(toolchain_home(args.toolchain),full=args.command=='check')
        elif args.command=='source':
            path=source_archive(ROOT/'dist'/f'vampyr-{version()}-source.tar.gz');print(path)
        else:dist(toolchain_home(args.toolchain))
    except (ReleaseError,OSError,subprocess.CalledProcessError) as e:
        print(f'release: {e}',file=sys.stderr);return 1
    return 0

if __name__=='__main__':
    raise SystemExit(main())
