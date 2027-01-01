import {register, check, inspect, download, remove} from './offline.js';
import {saveControls} from './save-ui.js';
const $=s=>document.querySelector(s);
const $$=s=>Array.from(document.querySelectorAll(s));
const data=JSON.parse($('#release').textContent);
const reduced=matchMedia('(prefers-reduced-motion: reduce)').matches;
const small=matchMedia('(max-width:700px)').matches;
const menu=$('.menu');
const nav=$('nav');
menu.onclick=()=>{
  menu.setAttribute('aria-expanded',nav.classList.toggle('open'));
};
nav.onclick=()=>{if(nav.classList.contains('open'))menu.click()};
document.addEventListener('keydown',e=>{
  if(e.key==='Escape'&&nav.classList.contains('open')){menu.click();menu.focus()}
});
let installPrompt;
window.addEventListener('beforeinstallprompt',e=>{
  if(!$('#install'))return;
  e.preventDefault();installPrompt=e;
});
register().catch(()=>{});
function measure(n){return (n/1048576).toFixed(1)+' MiB'}
if($('#install')){
  saveControls();
  const feedback=$('#feedback');
  const progress=$('progress');
  const state=$('#readiness');
  const install=$('#install');
  const installed=()=>{
    install.textContent='Application installed';
    install.disabled=true;
  };
  if(matchMedia('(display-mode: standalone)').matches||navigator.standalone)installed();
  window.addEventListener('appinstalled',installed);
  install.onclick=async()=>{
    if(installPrompt){
      await installPrompt.prompt();
      const result=await installPrompt.userChoice;
      installPrompt=null;
      if(result.outcome==='accepted')installed();
      return;
    }
    const ua=navigator.userAgent;
    const index=/Android/.test(ua)?2:/iPhone|iPad|iPod/.test(ua)||navigator.platform==='MacIntel'&&navigator.maxTouchPoints>1?3:/Edg\//.test(ua)?1:/Mac/.test(ua)&&!/Chrome/.test(ua)?4:0;
    const guide=$$('#guides details')[index];
    guide.open=true;guide.querySelector('summary').focus();
    feedback.textContent='Use the browser menu if offered. For Firefox, open this page in Chrome, Edge or Safari to install it.';
  };
  let latest;
  const render=async(network=false)=>{
    let offline=false;
    try{latest=await check()}catch{
      offline=true;
      try{latest=await (await fetch('/release.json')).json()}catch{latest=data}
    }
    const status=await inspect();
    const upgrade=status.ready&&(latest.version!==status.version||latest.revision!==status.revision);
    const size=latest.offlineSize;
    if(network)feedback.textContent=offline?'Network unavailable. Showing the saved release.':upgrade?'A new release is ready to download.':'Checked the release server.';
    state.textContent=status.ready?'Offline ready':status.bytes?'Repair needed':'Online only';
    const rows=[['Current build',latest.version],['Offline build',status.version||'None'],['Game download',measure(latest.webSize)],['Required storage',size?measure(size):'Reconnect to check'],['Available',status.available===null?'Unknown':measure(status.available)],['Update',offline?'Offline':upgrade?'Available':status.ready?'Current':'First install']];
    $('#usage').replaceChildren(...rows.flatMap(([name,value])=>{
      const dt=document.createElement('dt'),dd=document.createElement('dd');
      dt.textContent=name;dd.textContent=value;return [dt,dd];
    }));
    progress.value=status.ready?1:status.bytes/(size||1);
    $('#cache').textContent=upgrade?'Download update':status.ready?'Verify offline files':'Download for offline play';
    if(!status.ready&&status.available!==null&&size>status.available+status.bytes)feedback.textContent='Storage may be too low. Free up space before downloading.';
  };
  function run(fn){
    return async()=>{
      const buttons=$$('#cache,#refresh,#repair,#clear');
      buttons.forEach(b=>b.disabled=true);
      try{await fn()}catch(error){
        state.textContent='Download paused';
        feedback.textContent=error.message+' Reconnect and retry to resume.';
      }finally{buttons.forEach(b=>b.disabled=false)}
    };
  }
  $('#refresh').onclick=run(()=>render(true));
  $('#manage').onclick=()=>{const box=$('#maintenance');box.hidden=!box.hidden;$('#manage').setAttribute('aria-expanded',!box.hidden)};
  $('#cache').onclick=$('#repair').onclick=run(async()=>{
    if(navigator.storage?.persist)navigator.storage.persist().catch(()=>{});
    state.textContent='Verifying files…';
    await download((n,total)=>{
      progress.value=n/total;
      feedback.textContent=measure(n)+' / '+measure(total)+' · '+Math.floor(100*n/total)+'%';
    });
    await render();
    if(state.textContent==='Offline ready')feedback.textContent='Verified. Open Play now to start a new session.';
  });
  $('#clear').onclick=run(async()=>{
    if(!confirm('Remove offline game files? Your saves will stay on this device.'))return;
    await remove();feedback.textContent='Offline files removed.';await render();
  });
  run(()=>render())();
}
function pixel(el,color){
  if(!el)return;
  const art=[
   '     y        y     ',
   '     yy bbbb yy     ',
   '    bbbyybb yybb    ',
   '    wbbbyyyybbbw    ',
   '    wwddddddddww    ',
   '    wwgggddgggww    ',
   '     wwwwrrwwww     ',
   ' bbb  ddwwwwdd  bbb ',
   'bwwwwbbbbbbbbbbwwwwb',
   'bbbbbbwbyyyybwbbbbbb',
   ' bbbdbbwwyywwbbdbbb ',
   '  dd ddbbrrbbdd dd  ',
   ' wwww dddddddd wwww ',
   'wbbbbwbbwwwwbbwbbbbw',
   'bbbbbbwwddddwwbbbbbb',
   ' bbbbwwww  wwwwbbbb ',
   '     bbbb  bbbb     ',
   '    wwwwd  dwwww    ',
   '   bbbbbd  dbbbbb   ',
   '  rrrrrrr  rrrrrrr  '];
  const palette={b:color,w:'#fffce7',y:'#ffce26',g:'#76ffef',r:'#fa4236',d:'#141b2c'};
  const c=document.createElement('canvas');c.width=c.height=20;
  const pen=c.getContext('2d');
  art.forEach((row,y)=>[...row].forEach((v,x)=>{if(palette[v]){pen.fillStyle=palette[v];pen.fillRect(x,y,1,1)}}));
  el.replaceChildren(c);
}
const load3d=()=>import('./showroom.js');
const instances=new Set();
function sceneWhenVisible(id,init){
  const element=$(id);
  if(!element)return;
  const ob=new IntersectionObserver(entries=>{
    if(entries.some(e=>e.isIntersecting)){
      ob.disconnect();
      load3d().then(module=>{const scene=init(module,element);instances.add(scene)}).catch(()=>{
        element.classList.add('no3d');
        if(id==='#modern')pixel(element,data.roster[0].color);
      });
    }
  },{rootMargin:'180px'});
  ob.observe(element);
}
window.addEventListener('pagehide',e=>{if(!e.persisted)instances.forEach(s=>s?.dispose())});
if($('#garage')){
  let bot,viewer,paint,pose;
  const active=(key,n)=>$$('[data-'+key+']').forEach(el=>el.setAttribute('aria-pressed',+el.dataset[key]===n));
  function changeColor(value){
    paint=value;$('#paint').value=value;
    $('#pick').href='/play/?bot='+bot.id+'&paint='+encodeURIComponent(value);
    viewer?.color(value);pixel($('#fallback'),value);
  }
  const setPose=n=>{pose=n;active('pose',n);viewer?.pose(n)};
  function select(index){
    bot=data.roster[index];
    active('model',index);
    $('#ordinal').textContent=String(index+1).padStart(2,'0')+' OF '+String(data.roster.length).padStart(2,'0');
    $('#role').textContent=bot.role+' • '+bot.special;
    $('#botName').textContent=bot.name;$('#description').textContent=bot.description;
    $$('meter').forEach(m=>{m.value=bot[m.dataset.stat];m.nextElementSibling.textContent=m.value;m.setAttribute('aria-label',m.dataset.stat)});
    $('#traits').replaceChildren();
    for(const [label,text] of [['Strength',bot.strength],['Weakness',bot.weakness],['Parts',bot.components.join(' · ')]]){
      const b=document.createElement('b');b.textContent=label+' ';
      $('#traits').append(b,text,document.createElement('br'));
    }
    $('#pick').textContent='Play as '+bot.name;
    viewer?.model(bot);changeColor(bot.color);setPose(0);
  }
  $$('[data-model]').forEach((el,i)=>el.onclick=()=>select(i));
  $$('[data-pose]').forEach((el,i)=>el.onclick=()=>setPose(i));
  $('#factory').onclick=()=>changeColor(bot.color);
  $('#paint').oninput=e=>changeColor(e.target.value);
  select(0);
  sceneWhenVisible('#turntable',(mod,el)=>{
    viewer=mod.turntable(el,bot,'garage',reduced);viewer.color(paint);viewer.pose(pose);
    return viewer;
  });
  const moves={ccw:[-.46,0],cw:[.46,0],out:[0,-.12],in:[0,.12]};
  for(const [id,args] of Object.entries(moves))$('#'+id).onclick=()=>viewer?.adjust(...args);
  $('#turntable').onkeydown=e=>{
    const move={ArrowLeft:'ccw',ArrowRight:'cw','+':'in','=':'in','-':'out'}[e.key];
    if(move){e.preventDefault();$('#'+move).click()}
  };
  const objects=[
    ['Inspect each chassis, see its stats and preview its signature attack.','Visit garage','#garage'],
    ['The batteries are in. Start a five-bout circuit.','Play now','/play/'],
    ['Arm housings surround the pistons that power strikes. Separate parts are planned.','See parts','#garage'],
    ['Leg servos affect footwork, jumping and dashes. Compare agility and speed.','Compare frames','#garage'],
    ['Each special uses 50 energy. Land a hit or stay in the fight to recharge.','Try a special','/play/'],
    ['Mix a custom color, then choose Play as to take your painted frame into battle.','Mix paint','#paint'],
    ['Start with a complete chassis. The workshop changes the body and paint. Swappable motors and armor are in development.','Open the blueprint','#garage'],
    ['Tournament circuit • Win five duels to earn a crown. Lose a bout and you can challenge that rival again. Story mode is in development.','Enter tournament','/play/'],
    ['A precision driver fits the screws that secure the plates. Use Explode to inspect the assembly.','Open the model','#garage'],
    ['Note to self — export a save before clearing browser data or changing devices.','Manage saves','/install/#slots']
  ];
  function pick(i){
    const [hint,title,url]=objects[i];active('item',i);
    $('#hint').textContent=hint;$('#benchAction').textContent=title+' →';$('#benchAction').href=url;
    if(i===0||i===1)location.href=url;
    if(i===8)setPose(4);
  }
  $$('[data-item]').forEach((el,i)=>el.onclick=()=>pick(i));
  sceneWhenVisible('#desktop',(mod,el)=>mod.bench(el,data.roster[0],pick,reduced));
}
if($('#intro')){
  const intro=$('#intro');
  let assembly,timer,serial=0,lastFocus;
  pixel($('#retro'),data.roster[0].color);
  pixel($('#lcd'),data.roster[0].color);
  sceneWhenVisible('#modern',(mod,el)=>mod.turntable(el,data.roster[0],'compare',true));
  $('#slider').oninput=e=>$('#split').style.setProperty('--split',e.target.value+'%');
  function finish(){
    if(intro.hidden)return;
    clearTimeout(timer);intro.hidden=true;serial++;
    assembly?.dispose();assembly=null;
    document.body.classList.remove('opening');
    if(lastFocus&&lastFocus!==document.body)lastFocus.focus({preventScroll:true});
  }
  function open(){
    const token=++serial;
    lastFocus=document.activeElement;
    intro.hidden=false;document.body.classList.add('opening');
    $('#skip').focus({preventScroll:true});
    timer=setTimeout(finish,reduced?1100:small?2200:4900);
    if(!small&&!reduced)load3d().then(mod=>{
      if(serial===token)assembly=mod.turntable($('#assembly'),data.roster[0],'assembly',false);
    }).catch(()=>{});
  }
  $('#skip').onclick=finish;
  $('#again').onclick=open;
  document.addEventListener('keydown',e=>{
    if(intro.hidden)return;
    if(['Escape','Enter',' '].includes(e.key)&&e.target.tagName!=='A'){e.preventDefault();finish()}
    if(e.key==='Tab'){e.preventDefault();const links=$$('#intro button,#intro a');links[(links.indexOf(e.target)+(e.shiftKey?2:1))%3].focus()}
  });
  try{
    if(!sessionStorage.getItem('od-open')&&!location.hash&&!reduced){
      sessionStorage.setItem('od-open','1');open();
    }
  }catch{}
  const dialog=$('#viewer'),video=$('#viewer video'),still=$('#viewer img');
  const show=key=>{
    video.hidden=!!key;still.hidden=!key;
    if(key)still.src='/assets/'+key+'.webp';else video.src='/assets/gameplay.mp4';
    dialog.showModal();if(!key)video.play().catch(()=>{});
  };
  $('#watch').onclick=$('#reel').onclick=()=>show();
  $$('[data-still]').forEach(btn=>btn.onclick=()=>show(btn.dataset.still));
  $('.close').onclick=()=>dialog.close();
  dialog.onclose=()=>{video.pause();video.removeAttribute('src');video.load()};
  if(!reduced){
    const hero=$('.hero'),dust=$('#dust'),ctx=dust.getContext('2d');
    const motes=Array.from({length:small?19:49},()=>[Math.random(),Math.random(),Math.random()*2.8+.7]);
    let visible=false,frame;
    function glow(t){
      if(!visible)return;
      const w=dust.width,h=dust.height;
      ctx.clearRect(0,0,w,h);
      for(const [x,y,size] of motes){
        const age=(t*.00013*size+y)%1;
        ctx.fillStyle='rgba(255,193,94,'+Math.sin(Math.PI*age)*.72+')';
        ctx.fillRect(w*x+Math.sin(t*.0007+y*10)*18,h*(.8-age*.76),size*1.6,size);
      }
      frame=requestAnimationFrame(glow);
    }
    new ResizeObserver(()=>{dust.width=hero.offsetWidth;dust.height=hero.offsetHeight}).observe(hero);
    new IntersectionObserver(([e])=>{visible=e.isIntersecting;cancelAnimationFrame(frame);if(visible)frame=requestAnimationFrame(glow)}).observe(hero);
    if(!small)hero.onpointermove=e=>{
      const x=e.clientX/innerWidth-.5,y=e.clientY/innerHeight-.5;
      $('#poster').style.transform='scale(1.025) translate('+(-14*x)+'px,'+(-10*y)+'px)';
    };
  }
}
if(!reduced&&!small)for(const el of $$('.magnet')){
  el.onpointermove=e=>{
    const r=el.getBoundingClientRect();
    el.style.transform='translate('+((e.clientX-r.left-r.width/2)*.07)+'px,'+((e.clientY-r.top-r.height/2)*.12)+'px)';
  };
  el.onpointerleave=()=>el.style.transform='';
}
