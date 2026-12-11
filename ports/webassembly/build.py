#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Compile the shared native Pascal game to WASI, then add browser suspension."""
from pathlib import Path
import base64,hashlib,json,os,re,shutil,subprocess

ROOT=Path(__file__).resolve().parents[2]
PORT=ROOT/'ports/webassembly'
NATIVE=ROOT/'ports/freepascal'
OUT=ROOT/'build/webassembly'
FPC=ROOT/'build/webassembly-deps/fpc'

def main():
    compiler=Path(os.environ.get('WASM_FPC',str(FPC/'compiler/ppcrosswasm32')))
    rtl=Path(os.environ.get('WASM_RTL',str(FPC/'rtl/units/wasm32-wasip1')))
    if not compiler.exists() or not rtl.exists():raise SystemExit('Run ports/webassembly/bootstrap.py first')
    generated=OUT/'generated';units=OUT/'units';site=OUT/'site'
    for folder in [generated,units,site]:folder.mkdir(parents=True,exist_ok=True)
    # Small platform units use the same Pascal wrappers, with browser imports.
    for name in ['BGICompat.pas','DosCompat.pas']:
        source=(NATIVE/'src'/name).read_text()
        source=re.sub(r'\{\$linklib [^}]+\}','',source,flags=re.I)
        source=source.replace("external name '","external 'vampyr' name '")
        if name=='BGICompat.pas':
            source=source.replace('uses Math;','')
            source=source.replace('SetExceptionMask([exInvalidOp,exDenormalized,exZeroDivide,exOverflow,exUnderflow,exPrecision]);','')
        (generated/name).write_text(source)
    source=(NATIVE/'src/VAMPYR.PAS').read_text()
    marker='\nfunction AvoidDetection: Boolean;'
    assert source.count(marker)==1
    source=source.replace(marker,"""
  { Dedicated storage for suspending the Wasm call stack; outside the game heap. }
  WebAsyncStack: array[0..262159] of Byte;
function WebAsyncData: LongWord;
begin WebAsyncData:=PtrUInt(@WebAsyncStack) end;
exports WebAsyncData name 'web_async_data';
"""+marker)
    (generated/'VAMPYR.PAS').write_text(source)
    raw=OUT/'vampyr-raw.wasm'
    subprocess.run([str(compiler),'-n','-Twasip1','-Mtp','-Sh-','-O1','-B',
        '-Fu'+str(rtl),'-Fu'+str(NATIVE/'src'),'-Fu'+str(generated),
        '-FU'+str(units),'-o'+str(raw),str(generated/'VAMPYR.PAS')],check=True)
    subprocess.run(['node',str(PORT/'node_modules/binaryen/bin/wasm-opt'),str(raw),
        '--enable-bulk-memory','--enable-sign-ext','--enable-reference-types','--asyncify',
        '--pass-arg=asyncify-imports@vampyr.vp_delay,vampyr.vp_keypressed,vampyr.vp_readkey',
        '-o',str(site/'vampyr.wasm')],check=True)
    for name in ['index.html','main.js','worker.js','graphics.js','touch.js','style.css']:
        shutil.copy2(PORT/'web'/name,site/name)
    runtime=site/'vendor';runtime.mkdir(exist_ok=True)
    shutil.copytree(PORT/'node_modules/@bjorn3/browser_wasi_shim/dist',runtime/'wasi',dirs_exist_ok=True)
    # The upstream helper reserves bytes 16..1024, which are not safe for a
    # Pascal runtime. Use the game's explicitly exported static stack instead.
    helper=(PORT/'node_modules/asyncify-wasm/dist/asyncify.mjs').read_text()
    assert helper.count('asyncify_start_unwind(16)')==1 and helper.count('asyncify_start_rewind(16)')==1
    helper=helper.replace('asyncify_start_unwind(16)','asyncify_start_unwind(this.data)')
    helper=helper.replace('asyncify_start_rewind(16)','asyncify_start_rewind(this.data)')
    old='new Int32Array(n.buffer,16).set([24,1024])'
    assert helper.count(old)==1
    helper=helper.replace(old,'this.data=r.web_async_data(),new Int32Array(n.buffer,this.data,2).set([this.data+16,this.data+262160])')
    (runtime/'asyncify.mjs').write_text('// Modified for Vampyr: use dedicated Pascal stack storage; see ports/webassembly/build.py.\n'+helper)
    font_source=NATIVE/'vendor/sdl-bgi/SDL2_bgi.c'
    font_lock=json.loads((NATIVE/'dependencies.lock.json').read_text())['files']['SDL2_bgi.c']
    if hashlib.sha256(font_source.read_bytes()).hexdigest()!=font_lock:raise SystemExit('Vendored SDL_bgi font source changed')
    c=font_source.read_text()
    font=c.split('static unsigned char bgi_bitmap_font[8 * 256] = {',1)[1].split('};',1)[0]
    font=re.sub(r'//[^\n]*','',font)
    glyphs=bytes(int(value,16)for value in re.findall(r'0x[0-9a-fA-F]+',font))
    assert len(glyphs)==2048
    (site/'font.bin').write_bytes(glyphs)
    manifest=json.loads((ROOT/'original/manifest.json').read_text());assets={}
    for entry in manifest['assets']:
        data=(ROOT/entry['path']).read_bytes()
        assert hashlib.sha256(data).hexdigest()==entry['sha256'],entry['path']
        assets[Path(entry['path']).name]=base64.b64encode(data).decode()
    (site/'assets.json').write_text(json.dumps(assets,separators=(',',':')))
    licenses=site/'licenses';licenses.mkdir(exist_ok=True)
    for source,name in [(ROOT/'LICENSE.md','game-and-tooling.md'),
        (NATIVE/'vendor/sdl-bgi/LICENSE','SDL_bgi.txt'),
        (PORT/'node_modules/asyncify-wasm/LICENSE','asyncify.txt'),
        (PORT/'node_modules/@bjorn3/browser_wasi_shim/LICENSE-MIT','browser-wasi-mit.txt'),
        (PORT/'node_modules/@bjorn3/browser_wasi_shim/LICENSE-APACHE','browser-wasi-apache.txt'),
        (FPC/'rtl/COPYING.FPC','Free-Pascal-runtime.txt'),
        (FPC/'rtl/COPYING.txt','Free-Pascal-LGPL.txt')]:shutil.copy2(source,licenses/name)
    shutil.copy2(ROOT/'licenses/game-original-notice.txt',licenses/'game-original-notice.txt')
    shutil.copy2(ROOT/'licenses/tooling-MIT.txt',licenses/'tooling-MIT.txt')
    # A newly deployed page must not load an older cached palette adapter.
    tagged=[site/name for name in ['index.html','main.js','worker.js','graphics.js','touch.js','style.css','vampyr.wasm','font.bin','assets.json']]
    tagged+=sorted(runtime.rglob('*.js'))+sorted(runtime.rglob('*.mjs'))
    tag=hashlib.sha256(b''.join(path.read_bytes()for path in tagged)).hexdigest()[:16]
    for path in [site/'main.js',site/'worker.js',site/'touch.js',*runtime.rglob('*.js'),*runtime.rglob('*.mjs')]:
        text=path.read_text()
        text=re.sub(r"(['\"])(\./[^'\"]+\.(?:js|mjs|wasm|json|bin))\1",lambda match:match[1]+match[2]+'?v='+tag+match[1],text)
        path.write_text(text)
    html=(site/'index.html').read_text().replace('href="style.css"',f'href="style.css?v={tag}"').replace('src="main.js"',f'src="main.js?v={tag}"')
    (site/'index.html').write_text(html)
    print('Browser build:',site)

if __name__=='__main__':main()
