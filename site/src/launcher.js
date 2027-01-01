import {register,check} from './offline.js';
import {load,save} from './saves.js';
import {saveControls} from './save-ui.js';
const $=s=>document.querySelector(s);
const data=JSON.parse($('#release').textContent);
const params=new URL(location.href).searchParams;
const choice=data.roster.find(b=>b.id===params.get('bot'));
const color=params.get('paint');
const slot=[1,2,3].includes(+params.get('slot'))?+params.get('slot'):1;
const quality=$('#quality');
const calm=$('#calm');
const value=(key,defaultValue)=>{try{return localStorage.getItem(key)??defaultValue}catch{return defaultValue}};
const keep=(key,v)=>{try{localStorage.setItem(key,v)}catch{}};
quality.value=value('od-quality',navigator.maxTouchPoints?'1':'2');
calm.checked=value('od-motion',matchMedia('(prefers-reduced-motion:reduce)').matches?'1':'0')==='1';
window.overdriveQuality=Number(quality.value);
window.overdriveCalm=calm.checked;
window.overdriveTown=params.get('mode')==='town';
window.overdriveTrail=value('od-map-'+slot,'');
window.overdriveRemember=v=>keep('od-map-'+slot,v);
quality.onchange=()=>{keep('od-quality',quality.value);window.overdriveQuality=Number(quality.value)};
calm.onchange=()=>{keep('od-motion',calm.checked?'1':'0');window.overdriveCalm=calm.checked};
const canvas=$('#game');
const pad=$('.pad');
const message=$('#loading');
const loadBox=$('#load');
const bar=$('#bar');
let started=false, crashed=false, pulse=0;
const held=new Map();
const pressedAt=new Map();
const sync=()=>window.overdriveInput=Array.from(held.values()).reduce((n,x)=>n|x,pulse);
const tap=bit=>{pulse=bit;sync();setTimeout(()=>{pulse=0;sync()},175)};
const clear=()=>{held.clear();pressedAt.clear();pulse=0;sync()};
const onError=reason=>{
  if(crashed)return;
  crashed=true;
  clear();
  loadBox.hidden=false;
  message.textContent='Launch interrupted. Retry or repair the offline files on the install page. '+String(reason?.message||reason).slice(0,150);
  $('#retry').hidden=false;
  $('#retry').onclick=()=>location.reload();
};
function touchMode(enabled){
  pad.hidden=!enabled;
  $('#touch').setAttribute('aria-pressed',enabled);
  $('.launch').classList.toggle('touch',enabled);
  clear();
}
touchMode(matchMedia('(pointer:coarse)').matches||navigator.maxTouchPoints>0);
$('#touch').onclick=()=>touchMode(pad.hidden);
for(const button of pad.querySelectorAll('button')){
  button.onpointerdown=e=>{
    e.preventDefault();button.setPointerCapture(e.pointerId);
    pressedAt.set(e.pointerId,performance.now());held.set(e.pointerId,+button.dataset.key);sync();
    button.classList.add('pressed');
  };
  button.onlostpointercapture=button.onpointerup=button.onpointercancel=e=>{
    const mask=held.get(e.pointerId),time=pressedAt.get(e.pointerId);
    held.delete(e.pointerId);pressedAt.delete(e.pointerId);
    button.classList.remove('pressed');sync();
    if(mask&&e.type==='pointerup'&&performance.now()-time<75)tap(mask);
  };
  button.onclick=e=>{if(e.detail===0)tap(+button.dataset.key)};
}
window.addEventListener('blur',clear);
document.addEventListener('visibilitychange',()=>{
  if(document.hidden){clear();if(window.overdriveState==='battle')tap(1024)}
});
$('#town').onclick=()=>{tap(16384);canvas.focus()};
$('#pause').onclick=()=>{tap(1024);canvas.focus()};
window.overdriveMuted=true;
$('#audio').onclick=()=>{
  window.overdriveMuted=!window.overdriveMuted;
  $('#audio').textContent=window.overdriveMuted?'Sound off':'Sound on';
  canvas.focus();
};
$('#full').onclick=async()=>{
  try{
    if(document.fullscreenElement)await document.exitFullscreen();
    else if($('.launch').requestFullscreen)await $('.launch').requestFullscreen();
    else $('.launch').classList.toggle('wide');
    canvas.focus();
  }catch{$('.launch').classList.toggle('wide')}
};
window.addEventListener('keydown',e=>{
  if(['ArrowUp','ArrowDown','ArrowLeft','ArrowRight',' '].includes(e.key)&&document.activeElement===canvas)e.preventDefault();
});
canvas.addEventListener('webglcontextlost',()=>onError("Graphics context lost."));
const refresh=await saveControls(slot);
let write=Promise.resolve();
Object.assign(window,{overdriveSlot:slot,overdriveBot:choice?.id||'',overdrivePaint:/^#[a-f0-9]{6}$/i.test(color)?color:'',
  overdriveCommit:json=>{
    write=write.then(()=>save(slot,JSON.parse(json))).then(refresh).catch(error=>{
      $('#saveNote').textContent="Save unavailable. "+error.message;
      $('#pad').textContent='Save failed';
    });
  }
});
function monitor(){
  const gamepad=Array.from(navigator.getGamepads?.()||[]).some(Boolean);
  if($('#pad').textContent!=='Save failed')$('#pad').textContent=gamepad?'Gamepad connected':pad.hidden?'Keyboard':'Touch';
  $('#pause').textContent=window.overdriveState==='paused'?'Resume':'Pause';
  if(window.overdriveState&&!crashed&&!started){
    started=true;
    bar.value=1;loadBox.hidden=true;
    canvas.focus({preventScroll:true});
  }
}
const notify=async()=>{
  try{
    const live=await check();
    if(live.version!==data.version||live.revision!==data.revision){
      $('#update').textContent='Update available. Finish this match, then reopen the launcher.';
      $('#newBuild').hidden=false;
    }
  }catch{}
};
async function launch(){
  if(!document.createElement('canvas').getContext('webgl2'))throw Error("WebGL 2 unavailable. Try a native download.");
  try{window.overdriveSave=JSON.stringify(await load(slot)||{})}catch{window.overdriveSave='';$('#saveNote').textContent='Storage unavailable. This match will not be saved.'}
  register().catch(()=>{});
  const exe=data.base+'web/index';
  message.textContent="Loading game engine…";
  await new Promise((ok,fail)=>{
    const script=document.createElement('script');
    script.src=exe+'.js';script.onload=ok;script.onerror=()=>fail(Error("Game not downloaded."));document.head.append(script);
  });
  const sizes=Object.fromEntries(['.pck','.wasm'].map(ext=>[exe+ext,data.sizes['index'+ext]]));
  const engine=new window.Engine({executable:exe,mainPack:exe+'.pck',fileSizes:sizes,canvas,canvasResizePolicy:0,
    focusCanvas:true,ensureCrossOriginIsolationHeaders:false,unloadAfterInit:true,
    onExit:code=>onError('Game exited ('+code+').'),
    onProgress:(n,total)=>{
      if(!total){bar.removeAttribute('value');return}
      bar.value=Math.min(1,n/total);
      message.textContent=n>=total?'Starting the arena…':'Loading '+(n/1048576).toFixed(1)+' / '+(total/1048576).toFixed(1)+' MiB';
    }});
  const resize=()=>{
    const bounds=canvas.parentElement.getBoundingClientRect();
    const scale=Math.min(1.6,window.devicePixelRatio||1,1920/Math.max(1,bounds.width));
    const width=Math.max(16,Math.round(bounds.width*scale));
    const height=Math.max(9,Math.round(bounds.height*scale));
    if(canvas.width!==width)canvas.width=width;
    if(canvas.height!==height)canvas.height=height;
  };
  resize();
  new ResizeObserver(resize).observe(canvas.parentElement);
  setInterval(monitor,180);
  await engine.startGame();
  setTimeout(()=>{if(!started)onError('The game did not initialize.')},20000);
  setInterval(notify,300000);
  window.addEventListener('online',notify);
}
launch().catch(onError);

