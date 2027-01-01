// Enamel cel renderer for the public Overdrive figures.
// The moulding index rides in UV2.x*10 (palette order from tools/figures/sculpt.py):
//   0 carbon · 1 rubber · 2 paint · 3 shell · 4 accent · 5 trim
//   6 ceramic · 7 lens glass · 8 steel joints · 9 textile
// quality: 0 Low · 1 Medium · 2 High · 3 Ultra. Vertex colour only, no textures,
// no screen effects: two fighters and the garage turntable share this pass.
shader_type spatial;
render_mode unshaded,cull_disabled;
uniform int quality = 2;

void fragment(){
  vec3 n=normalize(NORMAL);
  if(n.z<0.)n=-n;
  vec3 light=normalize(vec3(-.42,.78,.48));
  float d=dot(n,light);
  float edge=abs(dot(n,VIEW));
  float role=round(UV2.x*10.);
  vec3 ink=COLOR.rgb;

  float matte=(role==1.||role==9.)?1.:0.;
  float glass=(role==7.)?1.:0.;
  float armor=(role==2.||role==3.)?1.:0.;
  float metal=(role==8.)?1.:0.;
  float ceramic=(role==6.)?1.:0.;
  float hard=1.-matte;

  // Crisp readable cel bands with cool shadows on hard enamel. The visor glass
  // stays flat and bright so the face lights survive every tier.
  float lit=smoothstep(-.02,.03,d);
  float high=smoothstep(.46,.52,d);
  vec3 rgb;
  if(glass>.5){
    rgb=ink*1.17+vec3(.04,.07,.09);
  }else if(matte>.5){
    // Rubber and cloth: wide, soft, never glossy.
    float soft=smoothstep(-.55,.55,d);
    float rise=smoothstep(.05,.85,d);
    rgb=ink*(.72+.14*soft+.14*rise);
  }else{
    float shade=(.50+.12*ceramic)+.26*lit+.24*high;
    vec3 cool=mix(vec3(.60,.70,1.04),vec3(.52,.62,.98),metal);
    vec3 bright=mix(vec3(1.05,1.01,.95),vec3(.99,1.0,1.06),metal);
    vec3 tint=mix(cool,vec3(.94,.95,1.02),lit);
    tint=mix(tint,bright,high);
    rgb=ink*tint*shade;
  }

  // Panel seams only on the big painted mouldings, faded out of the lit band.
  if(quality>1 && armor>.5){
    rgb*=1.-.05*step(.9965,fract(UV.y*6.))*(1.-high);
  }

  if(quality>0){
    // Material specular: glass sweeps, metal and trim snap, enamel keeps a
    // thin sheen, rubber and cloth stay dead matte.
    vec3 h=normalize(light+VIEW);
    float g=dot(h,n);
    if(glass>.5){
      rgb+=vec3(.72,.86,1.)*smoothstep(.90,.988,g)*.38;
      if(quality>1)rgb+=vec3(.88,.94,1.)*smoothstep(.988,.9985,g)*.75;
    }else if(matte<.5){
      float gloss=.22;
      if(role==8.)gloss=.62;
      else if(role==5.)gloss=.55;
      else if(role==4.)gloss=.42;
      else if(role==6.)gloss=.20;
      rgb+=vec3(.85,.93,1.)*smoothstep(.964,.992,g)*gloss;
    }
    // Cool rim sitting just inside the ink line.
    rgb+=vec3(.24,.48,.88)*(1.-smoothstep(.085,.40,edge))*.28;
    // Selective ink: one clean line on every moulding, never across the glass.
    rgb=mix(rgb,vec3(.043,.061,.116),(1.-smoothstep(.048,.105,edge))*(1.-glass));
  }

  if(quality>2){
    // Ultra: cooler shadows on hard parts, a narrow warm kiss on upturned
    // edges and fine secondary seams on the painted mouldings.
    float warm=hard*(1.-glass);
    rgb*=mix(vec3(1.),vec3(.94,.96,1.03),(1.-lit)*warm);
    rgb+=vec3(.32,.21,.08)*pow(1.-edge,3.)*max(n.y,0.)*warm;
    if(armor>.5)rgb*=1.-.025*step(.9985,fract(UV.y*13.))*(1.-high);
  }
  ALBEDO=rgb;
}