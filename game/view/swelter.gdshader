shader_type canvas_item;
render_mode unshaded;
#include "wind.gdshaderinc"
// Trembling air of a heatwave: what lies behind it moves by single dots.
uniform sampler2D screen : hint_screen_texture, filter_nearest, repeat_disable;
uniform sampler2D height_map : filter_nearest, repeat_disable;
uniform sampler2D relief : filter_linear, repeat_disable;
uniform sampler2D vapour : filter_linear, repeat_enable;
uniform float side;
uniform float elapsed;
uniform float strength;   // 0 to 1
uniform vec4 bearing = vec4(1.,0.,0.,1.);
varying vec2 world;
varying vec2 seat;

void vertex() {
	world = VERTEX;
	VERTEX = vec2(dot(world,bearing.xy),dot(world,bearing.zw));
	VERTEX.y -= texture(height_map,UV).r;
	seat = VERTEX;
}
void fragment() {
	float row = world.y*2./(64.*.8660254);
	vec2 cell = vec2(world.x/64.+.5*row,row);
	float cool = texture(relief,cell/side+.5+.5/side).r;
	// Broad patches that drift with the wind.
	float patch = texture(vapour,vec2(world.x,world.y*2.)/900.-towards*elapsed*.006).r;
	float power = strength*(1.-smoothstep(.2,.8,cool))*smoothstep(.36,.62,patch);
	// Rows of dots, two to a unit, in bands that climb.
	float y = floor(seat.y*2.)*.5;
	float bend = texture(vapour,vec2(seat.x/340.,.5)).r*9.;
	float wave = sin(y*.42+bend+elapsed*1.3)+.6*sin(y*.19-bend*.7+elapsed*.83);
	float shift = floor(wave*power*.95+.5)*.5;
	float dots = 1./dFdx(seat).x;
	vec3 colour = texture(screen,SCREEN_UV+vec2(shift*dots*SCREEN_PIXEL_SIZE.x,0.)).rgb;
	COLOR = vec4(colour*mix(vec3(1.),vec3(1.05,1.01,.93),strength*(1.-.6*smoothstep(.2,.8,cool))),1.);
}
