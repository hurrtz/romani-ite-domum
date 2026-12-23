shader_type canvas_item;
render_mode unshaded;
#include "wind.gdshaderinc"
// One rectangle per drop or flake: VERTEX.x is its number, UV the corner.
// Every fall starts from a fresh place in its tile of the ground.
uniform vec4 bearing = vec4(1.,0.,0.,1.);
uniform float moment;     // seconds in the present cycle of weather
uniform int spell;        // the number of that cycle
uniform float amount;     // share of the drops that are in the air
uniform bool snow;
uniform vec3 light = vec3(1.);
const float TILE = 512.;
varying vec2 place;
varying flat vec2 head;
varying flat vec2 shape;  // rain: slope and length, snow: size
varying flat vec4 tone;

void vertex() {
	int id = int(round(VERTEX.x));
	ivec2 tile = ivec2(round(INSTANCE_CUSTOM.xy));
	int name = id+spell*977;
	vec3 own = dice(name,tile.x,tile.y);
	vec3 kind = dice(name,tile.x+4096,tile.y);
	// Far, middle and near.
	int layer = kind.x < .52 ? 0 : (kind.x < .86 ? 1 : 2);
	vec2 box = vec2(0.);
	vec2 middle = vec2(0.);
	head = vec2(0.);
	shape = vec2(0.);
	tone = vec4(0.);
	if (own.z < amount) {
		vec2 heading = vec2(dot(towards,bearing.xy),dot(towards,bearing.zw));
		float fall = snow ? (layer == 0 ? 72. : (layer == 1 ? 115. : 170.)) : (layer == 0 ? 980. : (layer == 1 ? 1280. : 1700.));
		float lasts = (snow ? 165. : 120.)/fall;
		float turn = moment/lasts+own.x;
		int fresh = int(floor(turn));
		float u = turn-float(fresh);
		vec3 at = dice(name+fresh*7919,tile.x,tile.y+4096);
		vec2 home = at.xy*TILE;
		vec2 seen = home+vec2(tile)*TILE;
		// bearing has determinant one: its inverse is its adjugate.
		float clock = wind_clock(vec2(bearing.w*seen.x-bearing.y*seen.y,bearing.x*seen.y-bearing.z*seen.x));
		if (snow) {
			float age = u*lasts;
			head = home+vec2(0.,fall*(age-lasts*.5));
			head += heading*(24.*(age-lasts*.5)+(230.+90.*float(layer))*(blown(clock)-blown(clock-age)));
			head.x += (2.5+4.*at.z)*sin(moment*(2.6+2.4*own.y)+own.x*TAU);
			head.y += 1.6*sin(moment*(4.+2.*own.x)+own.y*TAU);
			shape = vec2(layer == 0 ? 1. : (layer == 1 ? 1.6 : 2.5));
			tone = layer == 0 ? vec4(.90,.94,1.,.80) : (layer == 1 ? vec4(.93,.96,1.,.86) : vec4(1.,1.,1.,.95));
			tone.a *= smoothstep(0.,.14,u)*(1.-smoothstep(.88,1.,u));
			middle = head+.75;
			box = vec2(4.5);
		} else {
			vec2 speed = heading*(120.+560.*gust(clock))*(.8+.2*float(layer))+vec2(0.,fall);
			head = home+speed*lasts*(u-.5);
			float size = layer == 0 ? 7. : (layer == 1 ? 11. : 18.);
			shape = vec2(speed.x/speed.y,size);
			tone = vec4(.84,.91,.98,layer == 0 ? .42 : (layer == 1 ? .62 : .40));
			middle = head-vec2(shape.x,1.)*size*.5;
			box = vec2(abs(shape.x)*size*.5+2.,size*.5+2.);
		}
		tone.rgb *= mix(vec3(1.),light,snow ? .4 : .75);
	}
	VERTEX = middle+(UV*2.-1.)*box;
	place = VERTEX;
}

void fragment() {
	// Half a pixel of the world is one texel. Far out, where a texel is
	// smaller than a dot of the screen, a drop is one dot wide.
	float dot_size = abs(dFdx(place.x));
	float cell = .5*max(1.,ceil(dot_size*2.-.05));
	vec2 at = floor(place/cell);
	if (snow) {
		vec2 k = at-floor(head/cell);
		float n = max(1.,round(shape.x/cell));
		if (k.x < 0. || k.y < 0. || k.x >= n || k.y >= n) { discard; }
		// The larger flakes are round.
		vec2 out_by = abs(k-(n-1.)*.5);
		if (n > 2.5 && out_by.x+out_by.y > n*.5+.1) { discard; }
		COLOR = tone;
	} else {
		float up = head.y-(at.y+.5)*cell;
		if (up < 0. || up > shape.y) { discard; }
		if (floor((head.x-up*shape.x)/cell) != at.x) { discard; }
		COLOR = vec4(tone.rgb,tone.a*(up < shape.y*.35 ? 1. : (up < shape.y*.7 ? .7 : .4)));
	}
}
