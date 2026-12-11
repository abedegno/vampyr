// SPDX-License-Identifier: MIT
// Touch keys use the same keyboard translation and worker input as the canvas.
const commands=[
  ['A','Attack (A)'],['T','Talk (T)'],['L','Look (L)'],['Z','Stats / pack (Z)'],
  ['R','Rest (R)'],['M','Magic (M)'],['F','Fire (F)'],['C','Cast / climb (C)'],
  ['K','Stairs (K)'],['G','Get chest (G)'],['I','Inspect (I)'],['U','Unlock (U)'],
  ['P','Pick pockets (P)'],['O','Reload (O)'],['Q','Quit (Q)'],
  ['Ctrl+c','Clear text (Ctrl-C)'],['Ctrl+p','Perception (Ctrl-P)'],
  ['Ctrl+s','Game sound (Ctrl-S)'],['Tab','Info (Tab)'],
];

export class TouchControls {
  constructor(root,{send,focusGame}) {
    this.root=root;this.send=send;this.focusGame=focusGame;this.enabled=false;
    this.fieldset=root.querySelector('fieldset');
    this.toggle=document.querySelector('#touch-toggle');
    this.manual=null;this.pointer=null;this.delay=null;this.repeat=null;
    const add=(parent,key,label)=>{
      const button=document.createElement('button');button.type='button';
      button.dataset.key=key;button.textContent=label;parent.append(button);
    };
    for(const [key,label]of commands)add(root.querySelector('#touch-commands'),key,label);
    for(const key of 'ABCDEFGHIJKLMNOPQRSTUVWXYZ1234567890')add(root.querySelector('#touch-letters'),key,key);
    this.coarse=matchMedia('(any-pointer: coarse)');this.narrow=matchMedia('(max-width: 760px)');
    const automatic=()=>{if(this.manual===null)this.show(this.coarse.matches||this.narrow.matches);};
    this.coarse.addEventListener('change',automatic);this.narrow.addEventListener('change',automatic);
    this.toggle.addEventListener('click',()=>{this.manual=root.hidden;this.show(this.manual);});
    automatic();
    root.addEventListener('click',event=>{
      const button=event.target.closest('button[data-key]');
      if(!button||!this.enabled)return;
      // Pointer presses on repeating keys are handled on pointerdown; keyboard
      // and assistive clicks still activate once through the ordinary click.
      if(button.hasAttribute('data-repeat')&&event.detail!==0)return;
      this.press(button,event.detail!==0);
    });
    root.addEventListener('pointerdown',event=>{
      const button=event.target.closest('button[data-repeat]');
      if(!button||!this.enabled||event.button!==0)return;
      event.preventDefault();this.stopRepeat();
      this.pointer={id:event.pointerId,button};button.setPointerCapture(event.pointerId);
      this.press(button,true);
      this.delay=setTimeout(()=>{
        this.press(button,true);this.repeat=setInterval(()=>this.press(button,true),85);
      },400);
    });
    const release=event=>{if(this.pointer?.id===event.pointerId)this.stopRepeat();};
    root.addEventListener('pointerup',release);root.addEventListener('pointercancel',release);
    root.addEventListener('lostpointercapture',release);
    root.addEventListener('pointermove',event=>{
      if(this.pointer?.id!==event.pointerId)return;
      const box=this.pointer.button.getBoundingClientRect();
      if(event.clientX<box.left||event.clientX>box.right||event.clientY<box.top||event.clientY>box.bottom)this.stopRepeat();
    });
    window.addEventListener('blur',()=>this.stopRepeat());
    document.addEventListener('visibilitychange',()=>{if(document.hidden)this.stopRepeat();});
    root.querySelector('#touch-text-form').addEventListener('submit',event=>{
      event.preventDefault();const input=root.querySelector('#touch-text');
      if(!this.enabled||!input.reportValidity()||!input.value)return;
      if(this.send([...input.value])){input.value='';input.blur();this.focusGame();}
    });
  }
  press(button,refocus) {
    if(!this.enabled)return;
    const count=Math.min(10,Math.max(1,Number(button.dataset.count)||1));
    if(this.send(Array(count).fill(button.dataset.key))&&refocus)this.focusGame();
  }
  setEnabled(enabled) {
    this.enabled=enabled;this.fieldset.disabled=!enabled;
    document.body.classList.toggle('game-running',enabled);
    if(!enabled)this.stopRepeat();
  }
  show(visible) {
    this.root.hidden=!visible;this.toggle.setAttribute('aria-expanded',String(visible));
    document.body.classList.toggle('touch-enabled',visible);
    if(!visible){this.stopRepeat();if(this.root.contains(document.activeElement))document.activeElement.blur();}
  }
  stopRepeat() {
    clearTimeout(this.delay);clearInterval(this.repeat);this.delay=null;this.repeat=null;
    const pointer=this.pointer;this.pointer=null;
    if(pointer?.button.hasPointerCapture(pointer.id))pointer.button.releasePointerCapture(pointer.id);
  }
}
