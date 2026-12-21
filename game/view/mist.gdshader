shader_type canvas_item;
render_mode unshaded;
uniform sampler2D height_map : filter_nearest, repeat_disable;
uniform sampler2D chart : filter_linear, repeat_disable;
uniform float side;
uniform float elapsed;
uniform float night;
uniform vec4 bearing = vec4(1.,0.,0.,1.);
varying vec2 world;

float grain(vec2 p) {
	vec3 v = fract(p.xyx * vec3(0.1031,0.1030,0.0973));
	v += dot(v,v.yzx + 33.33);
	return fract((v.x+v.y)*v.z);
}
float cloud(vec2 p) {
	vec2 i=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(grain(i),grain(i+vec2(1.,0.)),f.x),
	           mix(grain(i+vec2(0.,1.)),grain(i+vec2(1.)),f.x),f.y);
}
void vertex() {
	world=VERTEX;
	// Keep texture and height samples tied to the unturned ground.
	VERTEX = vec2(dot(world,bearing.xy),dot(world,bearing.zw));
	VERTEX.y -=texture(height_map,UV).r;
}
void fragment() {
	vec2 p=floor(world*.5)*2.;
	float row=p.y*2./(64.*.8660254);
	vec2 cell=vec2(p.x/64.+.5*row,row);
	vec2 drift=vec2(-elapsed*.032,elapsed*.014);
	vec2 st=p/vec2(144.,93.);
	float roll=cloud(st+drift)*.57+cloud(st*2.35-drift*.53)*.28+cloud(st*5.+drift)*.15;
	vec2 uv=(cell+vec2(roll-.5,cloud(st*3.-drift)-.5)*.49)/side+.5;
	vec2 survey=texture(chart,uv).rg;
	float land=smoothstep(.04,.93,survey.r);
	float live=smoothstep(.38,.98,survey.g);
	float vapor=1.-live;
	float rim=land*(1.-land);
	vec3 shade=mix(vec3(.051,.116,.168),vec3(.195,.318,.378),roll);
	shade+=vec3(.20,.24,.25)*rim+vec3(.065,.092,.10)*land;
	shade*=1.-night*.5;
	COLOR=vec4(shade,vapor*(1.-.44*land));
}
