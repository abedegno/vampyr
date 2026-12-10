#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Compile and exercise the native adapter and complete game without a display."""
from pathlib import Path
import hashlib
import importlib.util
import json
import os
import platform
import struct
import sys
import subprocess
import tempfile

ROOT=Path(__file__).resolve().parents[2]
PORT=ROOT/'ports/freepascal'
OUT=ROOT/'build/freepascal'
OUT.mkdir(parents=True,exist_ok=True)

def run(argv,env=None,expected=0):
    result=subprocess.run([str(a)for a in argv],cwd=ROOT,env=env,text=True,capture_output=True,timeout=60)
    if result.returncode!=expected:
        raise AssertionError(f'{argv[0]} exited {result.returncode}, expected {expected}\n{result.stdout}\n{result.stderr}')
    return result

def compile_program(path=None):
    args=[sys.executable,PORT/'build.py']
    if path:args.append(path)
    result=run(args)
    name=Path(path).stem.lower()if path else'vampyr'
    (OUT/(name+'-compile.log')).write_text(result.stdout+result.stderr)
    return OUT/'bin'/(name+('.exe'if os.name=='nt'else''))

def environment():
    env=os.environ.copy()
    for key in ['VAMPYR_REPLAY','VAMPYR_TRACE','VAMPYR_ASSETS','VAMPYR_SAVES']:env.pop(key,None)
    env.update(SDL_VIDEODRIVER='dummy',SDL_AUDIODRIVER='dummy',VAMPYR_FAST='1',VAMPYR_SEED='123')
    return env

def hexes(data):return' '.join(f'{b:02X}'for b in data)

def replay(exe,folder,name,lines,saves,expected=0,window=False,trace=False):
    path=folder/(name+'.replay');path.write_text('\n'.join(lines)+'\n')
    env=environment();env['VAMPYR_REPLAY']=str(path)
    if trace:env['VAMPYR_TRACE']='1'
    if window:env.pop('SDL_VIDEODRIVER',None)
    result=run([exe,'--assets',ROOT/'assets/original','--saves',saves],env,expected)
    (folder/(name+'.log')).write_text(result.stdout+result.stderr)
    return result

def screenshot(path):
    data=path.read_bytes()
    assert data[:2]==b'BM'and struct.unpack_from('<ii',data,18)==(640,200),path
    start=struct.unpack_from('<I',data,10)[0]
    colors={data[i:i+4]for i in range(start,len(data),4)}
    assert len(colors)>=8,(path,len(colors))

def main():
    before={p.name:hashlib.sha256(p.read_bytes()).hexdigest()for p in (ROOT/'assets/original').iterdir()if not p.name.startswith('.')}
    contracts=compile_program(PORT/'tests/contracts.pas')
    combat=compile_program(PORT/'tests/combat_smoke.pas')
    # Keep private main-program routines intact, replacing only its entry point.
    source=(PORT/'src/VAMPYR.PAS').read_text()
    marker='\nbegin\n  BreakCheck := 0;'
    assert source.count(marker)==1,'Main entry point changed; review the story harness'
    story_source=OUT/'story_scenarios.pas'
    story_source.write_text(source.split(marker)[0]+'\n'+(PORT/'tests/story.inc').read_text())
    story=compile_program(story_source)
    rejection_source=OUT/'rejection_scenario.pas'
    rejection_source.write_text(source.split(marker)[0]+'\n'+(PORT/'tests/rejection.inc').read_text())
    rejection=compile_program(rejection_source)
    game=compile_program()
    checks=[]
    with tempfile.TemporaryDirectory(prefix='native tests ',dir=OUT)as temporary:
        folder=Path(temporary)
        contract_saves=folder/'contracts saves'
        result=run([contracts,'--assets',ROOT/'assets/original','--saves',contract_saves],environment())
        print(result.stdout.strip());checks.append('native adapter and record contracts')
        expected=bytearray(77);expected[:7]=b'\x06LEGACY';expected[11]=2;expected[12]=7
        expected[13:19]=struct.pack('<hhh',32767,-2,9999);expected[19:23]=struct.pack('<i',12345678)
        expected[23:25]=bytes([99,88]);expected[46]=1;expected[56]=1;expected[61:63]=bytes([42,43])
        expected[64]=85;expected[65]=38;expected[70]=249;expected[76]=45
        assert(contract_saves/'PLAYER.SAV').read_bytes()==expected,'native save differs from explicit DOS byte layout'
        print('PASS: save matches the explicit 77-byte DOS fixture');checks.append('explicit DOS save bytes')
        saves=folder/'game saves'
        world=folder/'world.bmp';saved=folder/'saved.bmp'
        creation=['R 43','R '+hexes(b'PORTTEST\r'),'R 48','R 20','R 59',
                  'R '+hexes(b'+'*99+b'\r'+b'+'*81+b'\r'),'R 4A','S '+str(world),
                  'P 00 4D','P 53','R 59','S '+str(saved),'P 51','R 59']
        replay(game,folder,'create-walk-save',creation,saves)
        player=(saves/'PLAYER.SAV').read_bytes();assert len(player)==77
        assert player[:11]==b'\x0aPORTTEST  ';assert player[61:63]==bytes([43,42])
        screenshot(world);screenshot(saved)
        print('PASS: title, character creation, skill allocation, exploration, save and quit');checks.append('complete creation to world and save flow')
        castle=folder/'castle.bmp'
        replay(game,folder,'load-enter-castle',['R 4A','P 00 4B','P 00 48','P 45','S '+str(castle),'P 51','R 59'],saves)
        screenshot(castle)
        assert(saves/'PLAYER.SAV').read_bytes()==player,'quit without save changed PLAYER.SAV'
        print('PASS: existing save, movement, castle map/encounter loading and quit');checks.append('load and enter castle')
        combat_picture=folder/'combat.bmp'
        result=replay(combat,folder,'combat',['S '+str(combat_picture),'W 100','P 46','R 00 48','R 4E 4E'],folder/'combat saves')
        assert 'PASS: native ranged combat' in result.stdout
        screenshot(combat_picture);print(result.stdout.strip());checks.append('ranged combat, victory, XP and loot')
        bad=folder/'bad save';bad.mkdir();(bad/'PLAYER.SAV').write_bytes(b'truncated')
        result=replay(game,folder,'reject-truncated',['R 4A'],bad,1)
        assert'exactly 77 bytes'in result.stderr
        assert(bad/'PLAYER.SAV').read_bytes()==b'truncated'
        print('PASS: truncated save rejected without overwrite');checks.append('truncated save rejection')
        story_saves=folder/'story saves';story_saves.mkdir()
        (story_saves/'PLAYER.SAV').write_bytes(player)
        result=replay(story,folder,'story',['R 4A','P 20'],story_saves)
        assert 'PASS: complete ending animation'in result.stdout
        ended=(story_saves/'PLAYER.SAV').read_bytes()
        assert len(ended)==77 and ended[61:63]==bytes([43,42])and ended[51]==0
        print(result.stdout.strip());checks.append('five quest rewards, resurrection and complete ending scenario')
        result=replay(rejection,folder,'rejection',['R 4A','R 20'],story_saves)
        assert 'Rejection scenario ready'in result.stdout
        assert(story_saves/'PLAYER.SAV').read_bytes()==ended
        print('PASS: unfavorable judgment, permanent-death animation and exit prompt');checks.append('permanent death and exit')
        dead_saves=folder/'dead saves';dead_saves.mkdir()
        dead=bytearray(player);dead[15:17]=b'\0\0'
        (dead_saves/'PLAYER.SAV').write_bytes(dead)
        heaven=folder/'heaven.bmp'
        result=replay(game,folder,'death-transition',['R 4A','P 00 4D','S '+str(heaven),'P 51','R 59'],dead_saves,trace=True)
        assert 'after.map'in result.stderr.lower(),'main game did not enter the afterlife'
        screenshot(heaven)
        assert(dead_saves/'PLAYER.SAV').read_bytes()==dead
        print('PASS: real main-loop death transition to the afterlife');checks.append('main-loop death transition')
        if '--window' in sys.argv:
            picture=folder/'native-window.bmp'
            replay(game,folder,'native-window',['R 4A','S '+str(picture),'P 51','R 59'],saves,window=True)
            screenshot(picture)
            print('PASS: real native window and clean quit');checks.append('real native window')
        captures=OUT/'screenshots';captures.mkdir(exist_ok=True)
        for path in [world,saved,castle,combat_picture]:(captures/path.name).write_bytes(path.read_bytes())
    after={p.name:hashlib.sha256(p.read_bytes()).hexdigest()for p in (ROOT/'assets/original').iterdir()if not p.name.startswith('.')}
    assert before==after,'original game files were modified'
    checks.append('original assets unchanged')
    report={'status':'passed','platform':platform.system(),'machine':platform.machine(),
            'compiler':subprocess.check_output(['fpc','-iV'],text=True).strip(),
            'sdl2':('2.32.10 (pinned runtime)'if os.environ.get('SDL2_PREFIX')else subprocess.check_output(['sdl2-config','--version'],text=True).strip()),'checks':checks}
    (OUT/'verification.json').write_text(json.dumps(report,indent=2)+'\n')
    print('PASS: all native tests; original assets unchanged')

if __name__=='__main__':main()
