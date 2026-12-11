#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Build the pinned FPC Wasm cross-compiler locally and install locked JS tools."""
from pathlib import Path
import hashlib,json,os,shutil,subprocess,sys,tarfile,urllib.request

ROOT=Path(__file__).resolve().parents[2]
PORT=ROOT/'ports/webassembly'
WORK=ROOT/'build/webassembly-deps'

def main():
    for name in ['fpc','make','node','npm']:
        if not shutil.which(name):raise SystemExit(name+' is required; see ports/webassembly/README.md')
    WORK.mkdir(parents=True,exist_ok=True)
    lock=json.loads((PORT/'toolchain.lock.json').read_text())
    archive=WORK/'fpc-source.tar.gz'
    if not archive.exists():urllib.request.urlretrieve(lock['source_url'],archive)
    if hashlib.sha256(archive.read_bytes()).hexdigest()!=lock['source_sha256']:
        raise SystemExit('Free Pascal source archive checksum mismatch')
    source=WORK/'fpc';receipt=WORK/'compiler-build.json'
    compiler=source/'compiler/ppcrosswasm32'
    rtl=source/'rtl/units/wasm32-wasip1'
    valid=False
    if receipt.exists()and compiler.exists()and(rtl/'sysutils.ppu').exists():
        data=json.loads(receipt.read_text())
        valid=(data.get('revision')==lock['revision']and data.get('compiler_sha256')==hashlib.sha256(compiler.read_bytes()).hexdigest())
    if not valid:
        version=subprocess.check_output(['fpc','-iV'],text=True).strip()
        if version!=lock['bootstrap_compiler'].split()[-1]:
            raise SystemExit('The pinned compiler bootstrap requires Free Pascal 3.2.2; found '+version)
        source.mkdir(exist_ok=True)
        with tarfile.open(archive)as stream:
            prefix=stream.getmembers()[0].name.split('/')[0]+'/'
            for member in stream.getmembers():
                if member.name.startswith(prefix):
                    member.name=member.name[len(prefix):]
                    if member.name:stream.extract(member,source,filter='data')
        options='-O1'
        if sys.platform=='darwin':
            sdk=subprocess.check_output(['xcrun','--show-sdk-path'],text=True).strip()
            options+=' -XR'+sdk
        subprocess.run(['make','-C',str(source),'crossall','CPU_TARGET=wasm32','OS_TARGET=wasip1',
                        'FPC='+shutil.which('fpc'),'OPT='+options,'NOGDB=1'],check=True)
        receipt.write_text(json.dumps({'revision':lock['revision'],'compiler_sha256':hashlib.sha256(compiler.read_bytes()).hexdigest()},indent=2)+'\n')
    subprocess.run(['npm','ci','--prefix',str(PORT),'--cache',str(WORK/'npm-cache'),'--ignore-scripts'],check=True)
    print('Pinned WebAssembly compiler and JavaScript tools are ready.')

if __name__=='__main__':main()
