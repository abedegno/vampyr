#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Build a pinned SDL2 runtime into build/sdl2; no system installation needed."""
from pathlib import Path
import hashlib
import os
import subprocess
import tarfile
import urllib.request

ROOT=Path(__file__).resolve().parents[2]
VERSION='2.32.10'
SHA256='5f5993c530f084535c65a6879e9b26ad441169b3e25d789d83287040a9ca5165'
URL=f'https://www.libsdl.org/release/SDL2-{VERSION}.tar.gz'

def main():
    work=ROOT/'build/freepascal-deps';work.mkdir(parents=True,exist_ok=True)
    archive=work/f'SDL2-{VERSION}.tar.gz'
    if not archive.exists():urllib.request.urlretrieve(URL,archive)
    if hashlib.sha256(archive.read_bytes()).hexdigest()!=SHA256:
        raise SystemExit('SDL2 archive checksum mismatch')
    source=work/f'SDL2-{VERSION}'
    if not source.exists():
        with tarfile.open(archive)as stream:stream.extractall(work,filter='data')
    prefix=ROOT/'build/sdl2'
    options=['-DSDL_SHARED=ON','-DSDL_STATIC=OFF','-DSDL_TEST=OFF',
             '-DCMAKE_BUILD_TYPE=Release','-DCMAKE_INSTALL_PREFIX='+str(prefix)]
    if os.name=='nt':options+=['-G','MinGW Makefiles']
    elif os.uname().sysname=='Darwin':options+=['-DCMAKE_OSX_DEPLOYMENT_TARGET=11.0']
    for args in [
        ['cmake','-S',str(source),'-B',str(work/'sdl2-build'),*options],
        ['cmake','--build',str(work/'sdl2-build'),'--parallel','4'],
        ['cmake','--install',str(work/'sdl2-build')],
    ]:subprocess.run(args,check=True)
    print('Set SDL2_PREFIX='+str(prefix))

if __name__=='__main__':main()
