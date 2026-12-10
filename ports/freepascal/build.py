#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Build the native Vampyr port using Free Pascal, a C compiler, and SDL2."""
from pathlib import Path
import hashlib,json,os,shlex,shutil,subprocess,sys
ROOT=Path(__file__).resolve().parents[2]
PORT=ROOT/'ports/freepascal'
OUT=ROOT/'build/freepascal'
def run(argv):
    subprocess.run([str(a)for a in argv],cwd=ROOT,check=True)
def build(program=None):
    compiler=os.environ.get('CC','cc')
    for name in ['fpc',compiler,'ar']+([]if os.environ.get('SDL2_PREFIX')else['sdl2-config']):
        if not shutil.which(name):raise SystemExit(f'{name} is required; see ports/freepascal/README.md')
    lock=json.loads((PORT/'dependencies.lock.json').read_text())
    vendor=PORT/'vendor/sdl-bgi'
    for name,sha in lock['files'].items():
        if hashlib.sha256((vendor/name).read_bytes()).hexdigest()!=sha:raise SystemExit('Vendored SDL_bgi changed: '+name)
    for name in ['obj','units','bin']:(OUT/name).mkdir(parents=True,exist_ok=True)
    if os.environ.get('SDL2_PREFIX'):
        prefix=Path(os.environ['SDL2_PREFIX']).resolve()
        cflags=['-I'+str(prefix/'include/SDL2')]
        libs=['-L'+str(prefix/'lib'),'-lSDL2']
        if os.name=='nt':
            # FPC 3.2.2 looks for libSDL2.a rather than MinGW's .dll.a suffix.
            shutil.copy2(prefix/'lib/libSDL2.dll.a',OUT/'obj/libSDL2.a')
            crt=Path(subprocess.check_output([compiler,'-print-file-name=libmsvcrt.a'],text=True).strip())
            if not crt.is_file():raise SystemExit('MinGW MSVCRT import library is required')
            shutil.copy2(crt,OUT/'obj/libmsvcrt.a')
            cflags+=['-D__USE_MINGW_ANSI_STDIO=0']
    else:
        cflags=shlex.split(subprocess.check_output(['sdl2-config','--cflags'],text=True))
        libs=shlex.split(subprocess.check_output(['sdl2-config','--libs'],text=True))
    # Some installations return only include/SDL2; the upstream header includes SDL2/SDL.h.
    for flag in list(cflags):
        if flag.startswith('-I') and Path(flag[2:]).name=='SDL2':cflags+=['-I'+str(Path(flag[2:]).parent)]
    objects=[]
    for path in [vendor/'SDL2_bgi.c',PORT/'native/platform.c']:
        obj=OUT/'obj'/(path.stem+'.o');run([compiler,'-std=c99','-O2','-fPIC','-I'+str(vendor),*cflags,'-c',path,'-o',obj]);objects.append(obj)
    run(['ar','rcs',OUT/'obj/libvampyr_native.a',*objects])
    source=Path(program).resolve()if program else PORT/'src/VAMPYR.PAS'
    exe=OUT/'bin'/(source.stem.lower()+('.exe'if os.name=='nt'else''))
    opts=['fpc','-B','-Mtp','-Sh-','-O1','-gl','-Fu'+str(PORT/'src'),'-FU'+str(OUT/'units'),'-Fl'+str(OUT/'obj'),'-o'+str(exe)]
    if sys.platform=='darwin'and os.environ.get('SDL2_PREFIX'):
        opts+=['-k-rpath','-k'+str(prefix/'lib')]
    for flag in libs:
        if flag.startswith('-L'):opts+=['-Fl'+flag[2:]]
        elif flag=='-lSDL2main':continue
        elif flag.startswith('-Wl,'):opts+=['-k'+v for v in flag[4:].split(',')]
        elif flag.startswith('-l'):opts+=['-k'+flag]
        else:opts+=['-k'+flag]
    run([*opts,source])
    if os.name=='nt' and os.environ.get('SDL2_PREFIX'):
        shutil.copy2(prefix/'bin/SDL2.dll',exe.parent/'SDL2.dll')
    return exe
if __name__=='__main__':
    print(build(sys.argv[1]if len(sys.argv)>1 else None))
