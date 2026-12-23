shader_type canvas_item;
render_mode unshaded;
// Slow fog over the land nobody has seen. What is hidden and what shows
// through depends on the chart alone; the drift only frays the edge.
uniform sampler2D height_map : filter_nearest, repeat_disable;
uniform sampler2D chart : filter_linear, repeat_disable;
uniform sampler2D vapour : filter_linear, repeat_enable;
uniform float side;
uniform float elapsed;
uniform float night;
uniform float rain;
uniform vec2 towards = vec2(.91,.41);
uniform vec4 bearing = vec4(1.,0.,0.,1.);
varying vec2 world;
varying vec2 seat;

void vertex() {
	world=VERTEX;
	// Keep texture and height samples tied to the unturned ground.
	VERTEX = vec2(dot(world,bearing.xy),dot(world,bearing.zw));
	VERTEX.y -=texture(height_map,UV).r;
	seat=VERTEX;
}
// Billows: a broad swell, rolls that bend with it and wisps on top.
vec2 billows(vec2 st, vec2 going) {
	float broad=texture(vapour,st*.31-going*.5).r;
	vec2 bend=vec2(broad-.5,.5-broad)*.06;
	float rolls=texture(vapour,st*.74-going+bend).r;
	float wisps=texture(vapour,st*vec2(1.7,2.1)-going*1.9-bend*1.5).r;
	return vec2(broad*.42+rolls*.44+wisps*.14,wisps);
}
void fragment() {
	float span=dFdx(seat).x;
	vec2 v=floor(seat)+.5;
	vec2 rest=(v-seat)/span;
	vec2 p=world+dFdx(world)*rest.x+dFdy(world)*rest.y;
	float row=p.y*2./(64.*.8660254);
	vec2 cell=vec2(p.x/64.+.5*row,row);
	vec2 st=vec2(p.x,p.y*2.)/1500.;
	vec2 going=towards*vec2(1.,2.)*elapsed*.0085;
	vec2 cloud=billows(st,going);
	float roll=cloud.x;
	// Tongues of fog cross the edge, never by more than a quarter of a plot.
	float tongue=texture(vapour,st*3.1-going*1.4).r;
	vec2 uv=(cell+clamp((vec2(tongue,cloud.y)-.5)*2.4,-.5,.5)*.49)/side+.5;
	vec2 survey=texture(chart,uv).rg;
	float land=smoothstep(.04,.93,survey.r);
	float live=smoothstep(.38,.98,survey.g);
	float vapor=1.-live;
	float rim=land*(1.-land);
	// Light from the upper left on every roll. bearing has determinant
	// one, so its adjugate leads from the view back to the map.
	vec2 toward=vec2(-16.,-20.);
	toward=vec2(bearing.w*toward.x-bearing.y*toward.y,bearing.x*toward.y-bearing.z*toward.x);
	float behind=billows(st+vec2(toward.x,toward.y*2.)/1500.,going).x;
	float lit=clamp(.5+(roll-behind)*4.,0.,1.);
	float depth=smoothstep(.26,.74,roll);
	float tone=clamp(depth*.62+lit*.38+rim*.5+land*.10,0.,1.);
	// A handful of tones with a frayed edge, as in the painted pictures.
	ivec2 b=ivec2(v)&ivec2(1);
	tone=floor(tone*11.+.5+(float(((b.x^b.y)&1)*2+(b.y&1))/4.-.375)*.8)/11.;
	vec3 shade=tone<.5 ? mix(vec3(.205,.285,.350),vec3(.325,.415,.480),tone*2.)
		: mix(vec3(.325,.415,.480),vec3(.530,.612,.655),tone*2.-1.);
	shade*=1.-night*.5;
	shade*=1.-rain*.14;
	COLOR=vec4(shade,vapor*(1.-.44*land));
}
