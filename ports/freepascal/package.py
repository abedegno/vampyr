#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Package and relocation-test the native game with original assets and SDL2."""
from pathlib import Path
import hashlib
import json
import os
import platform
import shutil
import struct
import subprocess
import sys
import tempfile
import zipfile

ROOT=Path(__file__).resolve().parents[2]
OUT=ROOT/'build/freepascal'

def run(args,**kwargs):
    return subprocess.run([str(a)for a in args],check=True,text=True,capture_output=True,**kwargs)

def main():
    prefix=Path(os.environ['SDL2_PREFIX']).resolve()
    version=(ROOT/'VERSION').read_text().strip()
    system=platform.system()
    arch='arm64'if platform.machine().lower()in ('arm64','aarch64')else'x86_64'
    if platform.machine().lower()not in ('arm64','aarch64','amd64','x86_64'):
        raise SystemExit('Unsupported package architecture')
    name=f'vampyr-{version}-{system.lower()}-{arch}'
    report=json.loads((OUT/'verification.json').read_text())
    if report['status']!='passed' or report['platform']!=system:
        raise SystemExit('Run native tests on this platform before packaging')
    with tempfile.TemporaryDirectory(prefix='native package ',dir=OUT)as temporary:
        folder=Path(temporary);stage=folder/name;stage.mkdir()
        exe=stage/('vampyr.exe'if system=='Windows'else'vampyr')
        shutil.copy2(OUT/'bin'/exe.name,exe)
        (stage/'data').mkdir()
        manifest=json.loads((ROOT/'original/manifest.json').read_text())
        for entry in manifest['assets']:
            source=ROOT/entry['path']
            if hashlib.sha256(source.read_bytes()).hexdigest()!=entry['sha256']:
                raise SystemExit('Original asset changed: '+entry['path'])
            shutil.copy2(source,stage/'data'/source.name)
        licenses=stage/'licenses';licenses.mkdir()
        shutil.copy2(ROOT/'LICENSE.md',stage/'LICENSE.md')
        shutil.copytree(ROOT/'licenses',licenses,dirs_exist_ok=True)
        shutil.copy2(ROOT/'ports/freepascal/vendor/sdl-bgi/LICENSE',licenses/'SDL_bgi.txt')
        shutil.copy2(ROOT/'build/freepascal-deps/SDL2-2.32.10/LICENSE.txt',licenses/'SDL2.txt')
        shutil.copy2(OUT/'verification.json',stage/'verification.json')
        if system=='Windows':
            shutil.copy2(prefix/'bin/SDL2.dll',stage/'SDL2.dll')
            launch=exe
        else:
            library=stage/'lib';library.mkdir()
            if system=='Darwin':
                runtime=library/'libSDL2-2.0.0.dylib'
                shutil.copy2(prefix/'lib'/runtime.name,runtime)
                deps=run(['otool','-L',exe]).stdout.splitlines()[1:]
                matches=[line.strip().split(' (')[0]for line in deps if 'libSDL2' in line]
                if len(matches)!=1:raise SystemExit('Expected one SDL2 dependency')
                run(['install_name_tool','-change',matches[0],'@executable_path/lib/'+runtime.name,exe])
                run(['install_name_tool','-delete_rpath',str(prefix/'lib'),exe])
                run(['install_name_tool','-id','@loader_path/'+runtime.name,runtime])
                for binary in [runtime,exe]:run(['codesign','--force','--sign','-',binary])
                launch=exe
            elif system=='Linux':
                runtime=library/'libSDL2-2.0.so.0'
                shutil.copy2(prefix/'lib'/runtime.name,runtime)
                launch=stage/'play.sh'
                launch.write_text('#!/bin/sh\nset -eu\nGAME_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)\nexport LD_LIBRARY_PATH="$GAME_DIR/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"\nexec "$GAME_DIR/vampyr" "$@"\n')
                launch.chmod(0o755)
            else:raise SystemExit('Unsupported package OS')
        command=launch.name
        (stage/'README.txt').write_text(
            f'Vampyr: The Talisman of Invocation — native port {version}\n\n'
            f'Run {command} from this directory. Original game assets and SDL2 are included.\n'
            'C: create a character; J: journey onward; arrows: move; S: save; Q then Y: quit.\n'
            'Use +, - and Enter when allocating skills. See data/VAMPYR.DOC for game instructions.\n'
            'Saves use your application configuration directory. Use --saves DIRECTORY to override.\n'
            'Import a DOS save by copying its 77-byte PLAYER.SAV into that directory.\n'
            'Options: --assets DIRECTORY, --saves DIRECTORY, --mute, --help.\n\n'
            'Source and build instructions: https://github.com/abedegno/vampyr\n'
            'SDL2 source: https://www.libsdl.org/release/SDL2-2.32.10.tar.gz\n'
            'SDL2 2.32.10, SDL_bgi 3.0.4; see licenses/ and LICENSE.md.\n'
            'Focused gameplay scenarios are tested; a complete story playthrough is pending.\n',encoding='utf-8')
        # Run from an unrelated directory, with no development-library search paths.
        env=os.environ.copy()
        for key in ['SDL2_PREFIX','LD_LIBRARY_PATH','DYLD_LIBRARY_PATH','VAMPYR_ASSETS','VAMPYR_SAVES','VAMPYR_TRACE']:
            env.pop(key,None)
        saves=folder/'relocated saves';saves.mkdir()
        player=bytearray(77);player[:8]=b'\x07PACKAGE';player[12]=7
        player[13:17]=struct.pack('<hh',100,100);player[25:31]=bytes([20]*6)
        player[61:63]=bytes([42,42]);(saves/'PLAYER.SAV').write_bytes(player)
        replay=folder/'package.replay';picture=folder/'package.bmp'
        replay.write_text(f'R 4A\nS {picture}\nP 51\nR 59\n')
        env.update(SDL_VIDEODRIVER='dummy',SDL_AUDIODRIVER='dummy',VAMPYR_FAST='1',VAMPYR_REPLAY=str(replay))
        if system=='Windows':
            env['PATH']=str(stage)+os.pathsep+str(Path(os.environ['SystemRoot'])/'System32')
        run([launch,'--saves',saves,'--mute'],env=env,cwd=folder,timeout=60)
        assert picture.read_bytes()[:2]==b'BM','Packaged game did not render'
        if system=='Linux':
            env['LD_LIBRARY_PATH']=str(stage/'lib')
            deps=run(['ldd',exe],env=env).stdout
            assert str(stage/'lib')in deps and str(prefix)not in deps,deps
        elif system=='Darwin':
            for binary in [exe,runtime]:
                deps=run(['otool','-L',binary]).stdout
                assert '/opt/homebrew/'not in deps and str(prefix)not in deps,deps
        hashes=[]
        for path in sorted(stage.rglob('*')):
            if path.is_file():hashes.append(hashlib.sha256(path.read_bytes()).hexdigest()+'  '+path.relative_to(stage).as_posix())
        (stage/'SHA256SUMS').write_text('\n'.join(hashes)+'\n')
        dist=ROOT/'dist';dist.mkdir(exist_ok=True);archive=dist/(name+'.zip')
        with zipfile.ZipFile(archive,'w',compression=zipfile.ZIP_DEFLATED,compresslevel=9)as stream:
            for path in sorted(stage.rglob('*')):
                if path.is_file():
                    info=zipfile.ZipInfo(name+'/'+path.relative_to(stage).as_posix(),(1980,1,1,0,0,0))
                    info.create_system=3;info.external_attr=(path.stat().st_mode & 0xffff)<<16
                    stream.writestr(info,path.read_bytes(),compress_type=zipfile.ZIP_DEFLATED,compresslevel=9)
        print('PASS: relocated native package rendered, loaded original assets and quit')
        print(archive)

if __name__=='__main__':main()
