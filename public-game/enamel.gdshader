shader_type spatial;
render_mode unshaded,cull_disabled;
uniform int quality = 2;
void fragment(){
  vec3 n=normalize(NORMAL);
  if(n.z<0.)n=-n;
  vec3 light=normalize(vec3(-.42,.78,.48));
  float d=dot(n,light);
  float shade=.51+.23*smoothstep(-.04,.03,d)+.26*smoothstep(.46,.52,d);
  vec3 ink=COLOR.rgb;
  vec3 rgb=ink*mix(vec3(.64,.73,1.0),vec3(1.06,1.02,.96),shade)*shade;
  float edge=abs(dot(n,VIEW));
  float role=round(UV2.x*10.);
  if(quality>0){
    float glint=dot(normalize(light+VIEW),n);
    float gloss=(role==5. || role==7. || role==8.)?.51:(role==1.||role==9.?.04:.21);
    rgb+=vec3(.85,.93,1.)*smoothstep(.958,.97,glint)*gloss;
    rgb+=vec3(.28,.54,.9)*smoothstep(.74,.95,1.-edge)*.31;
  }
  if(quality>1){
    rgb=mix(vec3(.043,.061,.116),rgb,smoothstep(.055,.12,edge));
    rgb*=1.-.07*step(.996,fract(UV.y*6.));
  }
  if(quality>2)rgb+=vec3(.32,.21,.08)*pow(1.-edge,3.)*max(n.y,0.);
  if(role==7.)rgb=ink*1.17+vec3(.04,.07,.09);
  ALBEDO=rgb;
}
