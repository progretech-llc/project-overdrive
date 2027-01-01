import * as T from './three.module.min.js';
const clamp=(x,a=0,b=1)=>Math.max(a,Math.min(b,x));
const ease=x=>{x=clamp(x);return x*x*(3-2*x)};
const blueprints=new Map();
function fetchRig(id){
  if(!blueprints.has(id))blueprints.set(id,fetch('/assets/rig-'+id+'.json').then(r=>{
    if(!r.ok)throw Error('model unavailable');
    return r.json();
  }).catch(err=>{blueprints.delete(id);throw err}));
  return blueprints.get(id);
}
function release(group){
  group.traverse(mesh=>{
    mesh.geometry?.dispose();mesh.material?.map?.dispose();mesh.material?.dispose();
  });
  group.removeFromParent();
}
function model(sheet,paint){
  const root=new T.Group(),parts=[],inks=[];
  const keys=sheet.poses.map(row=>sheet.parts.map((_,i)=>{
    const array=row.slice(i*10,i*10+10).map(n=>n/10000);
    return {p:new T.Vector3().fromArray(array),q:new T.Quaternion().fromArray(array,3).normalize(),s:new T.Vector3().fromArray(array,7)};
  }));
  for(const [points,triangles] of sheet.parts){
    const vertices=[],values=[];
    for(let j=0;j<points.length;j+=5){
      vertices.push(points[j]*.001,points[j+1]*.001,points[j+2]*.001);
      values.push(points[j+3],points[j+4]);
    }
    const geom=new T.BufferGeometry();
    geom.setIndex(triangles);
    geom.setAttribute('position',new T.Float32BufferAttribute(vertices,3));
    const colors=new T.Float32BufferAttribute(new Float32Array(vertices.length),3);
    geom.setAttribute('color',colors);
    inks.push([values,colors]);
    const mesh=new T.Mesh(geom,new T.MeshBasicMaterial({vertexColors:true,side:T.DoubleSide}));
    parts.push(mesh);root.add(mesh);
  }
  function tint(color){
    const rgb=new T.Color(color).convertLinearToSRGB().toArray(),c=new T.Color();
    for(const [values,colors] of inks){
      for(let i=0;i<values.length;i+=2){
        const a=values[i],b=values[i+1];
        const component=(shift,k)=>(((a>>shift)&255)*(1-rgb[k])+((b>>shift)&255)*rgb[k])/255;
        c.setRGB(component(16,0),component(8,1),component(0,2),T.SRGBColorSpace);
        colors.setXYZ(i/2,c.r,c.g,c.b);
      }
      colors.needsUpdate=true;
    }
  }
  function pose(from,to,t,apart=0){
    parts.forEach((mesh,i)=>{
      const a=keys[from][i],b=keys[to][i];
      mesh.position.lerpVectors(a.p,b.p,t);
      mesh.quaternion.slerpQuaternions(a.q,b.q,t);
      mesh.scale.lerpVectors(a.s,b.s,t);
      if(apart){
        if(i===0)mesh.position.y+=apart*.67;
        else if(i>1){
          const d=i%2?1:-1;
          mesh.position.x+=d*apart*(i<10?.42+.17*Math.floor((i-2)/2):.29);
          mesh.position.y+=apart*(i<10?.14-.04*i:-.13*(i-9));
          mesh.position.z-=d*apart*(i<10?.4:.22);
        }
      }
    });
  }
  tint(paint);pose(0,1,.5);
  return {root,tint,pose,parts};
}
function stage(el,camera,draw,reduced){
  const scene=new T.Scene();
  const renderer=new T.WebGLRenderer({antialias:true,alpha:true,powerPreference:'low-power'});
  const canvas=renderer.domElement;
  el.append(canvas);
  let ratio=Math.min(devicePixelRatio||1,innerWidth<750?1.25:1.65);
  let frame=0,visible=false,started=performance.now(),prev=0,slow=0,disposed=false,until=started+1400;
  function render(t){
    frame=0;
    if(!visible||disposed||document.hidden)return;
    const dt=Math.min((t-prev)/1000,.1);
    if(dt>.045&&prev)slow++;
    else slow=Math.max(0,slow-2);
    if(slow>18&&ratio>1){ratio=1;renderer.setPixelRatio(ratio)}
    prev=t;
    draw((t-started)/1000,dt);
    renderer.render(scene,camera);
    if(!reduced||t<until)frame=requestAnimationFrame(render);
  }
  function wake(){
    until=performance.now()+1300;
    if(!frame&&!disposed)frame=requestAnimationFrame(render);
  }
  const visibility=new IntersectionObserver(([e])=>{visible=e.isIntersecting;if(visible)wake()});
  visibility.observe(el);
  const resize=new ResizeObserver(()=>{
    const w=el.clientWidth,h=el.clientHeight;
    if(!w||!h)return;
    renderer.setPixelRatio(ratio);renderer.setSize(w,h,false);
    if(camera.isPerspectiveCamera)camera.aspect=w/h;
    else{
      const half=Math.max(3.1,5.1*h/w);
      camera.top=half;camera.bottom=-half;camera.left=-half*w/h;camera.right=-camera.left;
    }
    camera.updateProjectionMatrix();wake();
  });
  resize.observe(el);
  document.addEventListener('visibilitychange',wake);
  function dispose(){
    disposed=true;cancelAnimationFrame(frame);visibility.disconnect();resize.disconnect();
    document.removeEventListener('visibilitychange',wake);
    release(scene);renderer.dispose();renderer.forceContextLoss();canvas.remove();
  }
  return {scene,canvas,wake,dispose,get gone(){return disposed}};
}
function put(parent,shape,color,x,y,z,lit=false){
  const mesh=new T.Mesh(shape,lit?new T.MeshStandardMaterial({color,roughness:.65}):new T.MeshBasicMaterial({color,side:T.DoubleSide}));
  mesh.position.set(x,y,z);parent.add(mesh);return mesh;
}
function cylinder(parent,r,h,color,x,y,z,lit=false){
  return put(parent,new T.CylinderGeometry(r,r*1.03,h,64),color,x,y,z,lit);
}
export function turntable(el,bot,mode,reduced){
  const opening=mode==='assembly',garage=mode==='garage';
  const camera=new T.PerspectiveCamera(32,1,.1,70);
  let spec=bot,rig,tint=bot.color,target=-.39,yaw=target,zoom=1,want=1,action=0,start=0,explode=0,serial=0;
  const stage3d=stage(el,camera,(t,dt)=>{
    if(!rig)return;
    const f=reduced?1:1-Math.exp(-10*dt);
    const age=(performance.now()-start)*.001;
    const cycle=reduced?.46:age%1.63;
    const hit=action===2||action===3;
    const burst=hit?ease((cycle-.22)*5)*(1-ease((cycle-.53)*3.6)):0;
    yaw+=(target-yaw)*f;
    zoom+=(want-zoom)*f;
    explode+=((action===4?1:0)-explode)*f;
    const split=opening?(1-ease((t-1.55)/1.23))*2.6:explode;
    const root=rig.root;
    const height=spec.id==='bulwark'||spec.id==='titan'?1.73:1.72;
    const lift=action===3&&spec.id==='tempest'?burst*.63:0;
    root.position.set(-.18+burst*(action===3&&spec.id==='specter'?.31:-.13),.025+lift,0);
    root.rotation.y=opening?-.3-1.2*(1-ease((t-1.35)/1.75)):yaw+(reduced?0:Math.sin(t*.49)*.094);
    const distance=(garage?8.22:8.05)*Math.max(1,.96/camera.aspect)/zoom;
    camera.position.set(0,opening?height+.12:height+.91,opening?distance+4*(1-ease((t-1.15)/1.9)):distance+explode*2.7);
    camera.lookAt(0,height-split*.06,0);
    if(action===1)rig.pose(0,2,.87);
    else if(hit)rig.pose(0,action===2?3:4,burst);
    else rig.pose(0,1,reduced?.47:(Math.sin(t*3.8)+1)/2,split);
    ring.visible=action===3&&burst>.1;
    if(ring.visible){
      ring.scale.setScalar(.4+burst*.43);
      ring.rotation.y=cycle*4;
      ring.position.set(1.37,1.65+lift,.55);
      spark.position.copy(ring.position);
      spark.position.x+=spec.id==='helios'?cycle*1.6:0;
      spark.scale.setScalar((spec.id==='helios'?.28:.13)*burst);
    }
    spark.visible=ring.visible;
  },reduced);
  const {canvas,scene,wake}=stage3d;
  const ring=put(scene,new T.TorusGeometry(.55,.034,8,32),0xffd348,0,1,0);
  const spark=put(scene,new T.IcosahedronGeometry(1,1),0x8effff,0,1,0);
  ring.visible=spark.visible=false;
  if(garage){
    cylinder(scene,1.77,.23,0x131a2f,0,-.135,0);
    cylinder(scene,1.78,.045,0x247bff,0,-.094,0);
    cylinder(scene,1.72,.034,0x303d59,0,0,0);
    for(const r of [1.38,1.56]){
      const led=put(scene,new T.RingGeometry(r,r+.023,90),0x90dcff,0,.019,0);
      led.rotation.x=-Math.PI/2;
    }
    for(let i=0;i<48;i++){
      const a=i*Math.PI/24;
      const m=put(scene,new T.BoxGeometry(.02,.014,i%4?.045:.125),i%4?0xf5f2e8:0xffcc32,1.63*Math.sin(a),.023,1.63*Math.cos(a));m.rotation.y=a;
    }
    let last;
    canvas.onpointerdown=e=>{last=e.clientX;canvas.setPointerCapture(e.pointerId)};
    canvas.onpointermove=e=>{
      if(last===undefined)return;
      target+=(e.clientX-last)*.014;last=e.clientX;wake();
    };
    canvas.onlostpointercapture=()=>last=undefined;
    canvas.addEventListener('wheel',e=>{if(e.ctrlKey||e.metaKey)return;e.preventDefault();adjust(0,-e.deltaY*.0007)},{passive:false});
  }
  function adjust(angle,scale){target+=angle;want=clamp(want+scale,.7,1.48);wake()}
  async function change(next){
    const current=++serial;
    spec=next;tint=next.color;
    try{
      const file=await fetchRig(next.id);canvas.hidden=false;
      if(stage3d.gone||current!==serial)return;
      if(rig)release(rig.root);
      rig=model(file,tint);scene.add(rig.root);
      target=-.39;yaw=reduced?target:-1.2;want=1;el.classList.add('loaded');wake();
    }catch{el.classList.remove('loaded');canvas.hidden=true}
  }
  change(bot);
  return {model:change,pose(n){action=n;start=performance.now();wake()},color(v){tint=v;rig?.tint(v);wake()},adjust,dispose:stage3d.dispose};
}
export function bench(el,bot,pick,reduced){
  const camera=new T.OrthographicCamera(-5,5,3,-3,.1,60);
  const groups=[],ray=new T.Raycaster(),cursor=new T.Vector2(4,4);
  let hover=-1;
  const view=stage(el,camera,(t,dt)=>{
    const parallax=reduced?0:clamp(cursor.x,-1,1);
    camera.position.set(parallax*.4,10,5.5);camera.lookAt(0,.45,0);
    ray.setFromCamera(cursor,camera);
    const hit=ray.intersectObjects(groups,true)[0];
    const focus=hit?groups.findIndex(g=>{let node=hit.object;while(node&&node!==g)node=node.parent;return !!node}):-1;
    if(focus!==hover){hover=focus;view.canvas.style.cursor=hover>=0?'pointer':'default'}
    groups.forEach((group,i)=>{
      const y=group.userData.home+(hover===i?.28:0);
      group.position.y+=(y-group.position.y)*(reduced?1:1-Math.exp(-14*dt));
    });
  },true);
  const {scene,canvas,wake}=view;
  const light=new T.DirectionalLight(0xffe1ac,2.55);light.position.set(-5,10,3);scene.add(light);
  scene.add(new T.HemisphereLight(0xfff9ef,0x617199,1.8));
  function group(x,z,a,y=.075){
    const g=new T.Group();groups.push(g);scene.add(g);g.position.set(x,y,z);g.rotation.y=a;g.userData.home=y;return g;
  }
  const box=(g,w,h,d,c,x=0,y=0,z=0)=>put(g,new T.BoxGeometry(w,h,d),c,x,y,z,true);
  const paper='#fff2c8',black='#162134',blue='#247bff',red='#f34336',yellow='#ffcc32';
  box(scene,20,.24,12,0x80503c,0,-.15,0);
  box(scene,9.9,.056,6.22,0x1c594e);
  for(let i=-19;i<=19;i++)box(scene,.009,.006,6.2,i%4?0x408376:0x7aa798,i/4,.031,0);
  for(let i=-12;i<=12;i++)box(scene,9.85,.007,.009,i%4?0x408376:0x7aa798,0,.031,i/4);
  function label(g,text,bg,fg,w,d,y){
    const canvas=document.createElement('canvas');canvas.width=512;canvas.height=256;
    const c=canvas.getContext('2d');c.fillStyle=bg;c.fillRect(0,0,512,256);
    c.fillStyle=fg;c.font='bold italic 43px sans-serif';c.textAlign='center';
    text.split('\n').forEach((s,i)=>c.fillText(s,256,85+i*60,470));
    const map=new T.CanvasTexture(canvas);map.colorSpace=T.SRGBColorSpace;
    const plane=new T.Mesh(new T.PlaneGeometry(w,d),new T.MeshBasicMaterial({map}));
    plane.rotation.x=-Math.PI/2;plane.position.y=y;g.add(plane);
  }
  const machine=group(-.42,-.14,-.26);
  cylinder(machine,1.23,.16,black,0,.08,0,true);
  cylinder(machine,1.17,.045,blue,0,.18,0,true);
  const portable=group(-3.05,1.83,.13);
  box(portable,2.63,.28,1.39,paper,0,.12);box(portable,1.42,.072,1.12,black,0,.28);
  box(portable,1.23,.06,.91,0x8fbd62,0,.32);
  label(portable,'OVERDRIVE\n▶ START','#8fbd62','#152c24',1.17,.77,.36);
  box(portable,.17,.16,.59,black,-1,.33);box(portable,.56,.16,.18,black,-1,.33);
  for(const i of [-1,1])cylinder(portable,.119,.13,red,.99+i*.142,.32,-i*.109,true);
  const arms=group(1.35,-1.98,-.31);
  const legs=group(2.37,.03,.25);
  fetchRig(bot.id).then(sheet=>{
    if(view.gone)return;
    const toy=model(sheet,bot.color);toy.root.position.y=.21;toy.root.rotation.x=.26;
    toy.root.scale.setScalar(.91);machine.add(toy.root);
    for(const [g,index] of [[arms,8],[legs,12]])for(const i of [0,1]){
      const part=toy.parts[index+i].clone();part.scale.setScalar(.89);
      part.position.set(i*.71-.35,.41,0);part.rotation.set(.34,.24,0);
      g.add(part);
    }
    wake();
  }).catch(()=>{});
  const pack=group(3.68,-1.9,-.12);
  box(pack,1.36,.45,1,black,0,.24);
  for(let i=0;i<3;i++)box(pack,.24,.06,.6,i===2?yellow:0x8bec9a,(i-1)*.33,.49);
  for(const n of [-1,1])box(pack,.15,.12,.19,0xcfa452,n*.34,.31,-.57);
  const paint=group(3.39,1.93,-.11);
  for(let i=0;i<3;i++){
    cylinder(paint,.354,.64,0xe6e0d2,(i-1)*.78,.36,0,true);
    cylinder(paint,.363,.22,[blue,red,yellow][i],(i-1)*.78,.76,0,true);
    cylinder(paint,.36,.21,[blue,red,yellow][i],(i-1)*.78,.39,0,true);
  }
  const drawing=group(-3.04,-1.925,-.12);
  box(drawing,2.84,.06,2.08,0x175993);
  label(drawing,'OD–01  /  FRAME\n◇     ▣     ◇\n01 : 12    +   +','#165881','#b5ebff',2.6,1.69,.035);
  const invite=group(-.28,2.03,.12);
  box(invite,2.19,.06,1.11,yellow);label(invite,'CIRCUIT PASS\n★   001   ★',yellow,black,2.07,.97,.039);
  const driver=group(3.99,-.04,-.32);
  const shaft=cylinder(driver,.075,1.87,0xaaaec3,0,.17,-.19,true);
  shaft.rotation.x=Math.PI/2;
  const handle=cylinder(driver,.194,1.03,red,0,.18,.54,true);handle.rotation.x=Math.PI/2;
  const notes=group(-2.81,-.114,.14);
  box(notes,1.71,.04,1.06,paper);label(notes,'Save first!\n  5 wins = ★',paper,black,1.6,.86,.032);
  const move=e=>{
    const r=canvas.getBoundingClientRect();
    cursor.set(2*(e.clientX-r.left)/r.width-1,1-2*(e.clientY-r.top)/r.height);wake();
  };
  canvas.onpointermove=move;
  canvas.onpointerleave=()=>{cursor.set(4,4);wake()};
  canvas.onclick=e=>{
    move(e);ray.setFromCamera(cursor,camera);
    const result=ray.intersectObjects(groups,true)[0];if(!result)return;
    let obj=result.object;while(obj&&obj.parent!==scene)obj=obj.parent;
    const i=groups.indexOf(obj);if(i>=0)pick(i);
  };
  return {dispose:view.dispose};
}
