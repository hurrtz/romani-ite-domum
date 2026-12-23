shader_type canvas_item;
render_mode unshaded;
#include "wind.gdshaderinc"
// Fog of the early morning: banks over the water, along the shore and in
// the hollows, drawn on the ground itself.
uniform sampler2D height_map : filter_nearest, repeat_disable;
uniform sampler2D hollows : filter_linear, repeat_disable;
uniform sampler2D vapour : filter_linear, repeat_enable;
uniform float side;
uniform float elapsed;
uniform float thick;      // 0 to 1
uniform float most = .6;  // the thickest place
uniform float raised;     // the upper sheet lies this much higher
uniform vec3 light = vec3(1.);
uniform vec4 bearing = vec4(1.,0.,0.,1.);
varying vec2 world;
varying vec2 seat;

void vertex() {
	world = VERTEX;
	VERTEX = vec2(dot(world,bearing.xy),dot(world,bearing.zw));
	VERTEX.y -= texture(height_map,UV).r+raised;
	seat = VERTEX;
}
void fragment() {
	// Blocks of one unit, two dots of a picture, in every bearing.
	float span = dFdx(seat).x;
	vec2 v = floor(seat)+.5;
	vec2 rest = (v-seat)/span;
	vec2 w = world+dFdx(world)*rest.x+dFdy(world)*rest.y;
	float row = w.y*2./(64.*.8660254);
	vec2 cell = vec2(w.x/64.+.5*row,row);
	// Long banks that travel with the wind and change on the way.
	vec2 st = vec2(w.x,w.y*2.)/1500.;
	vec2 going = towards*vec2(1.,2.)*elapsed*.016;
	float broad = texture(vapour,st-going+raised*.013).r;
	vec2 bend = vec2(broad-.5,.5-broad)*.09;
	float fine = texture(vapour,st*2.7-going*1.9+bend).r;
	float wisp = texture(vapour,st*vec2(6.,7.5)-going*4.1-bend*2.).r;
	float roll = broad*.55+fine*.3+wisp*.15;
	float low = texture(hollows,cell/side+.5+.5/side).r;
	float dense = smoothstep(.34,.80,low*.62+(roll-.5)*1.15+thick*.32)*thick;
	// Twelve steps of thickness with a frayed edge between two of them.
	ivec2 b = ivec2(v)&ivec2(1);
	float order = float(((b.x^b.y)&1)*2+(b.y&1))/4.-.375;
	dense = floor(dense*12.+.5+order*.5)/12.;
	if (dense <= 0.) { discard; }
	float above = texture(vapour,st*2.7-going*1.9+bend-vec2(.004,.012)).r;
	float lit = clamp(.55+(fine-above)*4.,0.,1.);
	vec3 colour = mix(vec3(.72,.79,.87),vec3(.98,.98,.96),lit*.7+dense*.3);
	COLOR = vec4(colour*light,dense*most);
}
