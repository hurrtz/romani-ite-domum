shader_type canvas_item;
render_mode unshaded;
#include "wind.gdshaderinc"
// What a gust picks up: leaves, petals, seeds, dust and loose snow. One
// rectangle each, on the map, so that they turn with the view.
uniform vec4 bearing = vec4(1.,0.,0.,1.);
uniform sampler2D height_map : filter_nearest, repeat_disable;
uniform sampler2D ground_map : filter_nearest, repeat_disable;
uniform vec2 lattice = vec2(1.,3.);   // terrain_mesh.gd: water, samples across
uniform int first;                    // number of the first gust
uniform int season;
uniform int landscape;
uniform float snow;
uniform float wet;
uniform vec3 light = vec3(1.);
const vec2 TILE = vec2(640.,320.);
uniform bool dusty;                   // dust and loose snow, not leaves
const float FLIGHTS = 20.;            // from one gust to the next
const int SAVANNA = 2;
const int T_MEADOW = 1;
const int T_DESERT = 3;
const int T_SNOW = 6;
varying vec2 place;
varying flat vec2 heart;
varying flat vec4 tone;
varying flat vec3 form;               // half length, half width, turn; a puff has no turn

vec2 lattice_of(vec2 w) {
	vec2 g = vec2(w.x,w.y*2.)/64.;
	float y = g.y/.8660254;
	return vec2(g.x+.5*y,y);
}
float ground_at(vec2 w) {
	vec2 at = lattice_of(w)*3.+lattice.x;
	ivec2 o = clamp(ivec2(floor(at)),ivec2(0),ivec2(int(lattice.y)-2));
	vec2 f = clamp(at-vec2(o),0.,1.);
	float a = texelFetch(height_map,o,0).r;
	float b = texelFetch(height_map,o+ivec2(1,0),0).r;
	float c = texelFetch(height_map,o+ivec2(0,1),0).r;
	float d = texelFetch(height_map,o+ivec2(1),0).r;
	return mix(mix(a,b,f.x),mix(c,d,f.x),f.y);
}
int terrain_at(vec2 w) {
	vec2 l = lattice_of(w);
	vec2 o = floor(l);
	ivec2 t = ivec2(o)+ivec2(67);
	if (t.x < 0 || t.y < 0 || t.x >= 135 || t.y >= 135) { return 0; }
	vec4 c = texelFetch(ground_map,t,0);
	return int(round((l.x-o.x >= l.y-o.y ? c.r : c.g)*255.));
}

void vertex() {
	int id = int(round(VERTEX.x));
	ivec2 tile = ivec2(round(INSTANCE_CUSTOM.xy));
	vec3 own = dice(id+(dusty ? 5000 : 0),tile.x,tile.y);
	bool puff = dusty;
	float lasts = pace.x/FLIGHTS*(puff ? 1.25 : 1.);
	float turn = since/lasts+own.x;
	int fresh = int(floor(turn));
	float u = turn-float(fresh);
	int flights = int(round(pace.x/lasts));
	vec3 at = dice(id+(fresh+first*flights)*131,tile.x,tile.y+4096);
	vec2 home = (vec2(tile)+at.xy)*TILE;
	float clock = wind_clock(home);
	float push = gust(clock+(.3-u)*lasts);
	vec2 box = vec2(0.);
	vec2 middle = vec2(0.);
	heart = vec2(0.);
	tone = vec4(0.);
	form = vec3(2.7,1.3,0.);
	int soil = push > .1+.35*at.z ? terrain_at(home) : 0;
	if (soil > 0) {
		float dry = landscape == SAVANNA || soil == T_DESERT ? 1. : 0.;
		float share = 0.;
		if (puff) {
			if (snow > .5 || soil == T_SNOW) {
				tone = vec4(.95,.97,1.,.62);
				share = soil == T_SNOW ? 1. : snow;
			} else if (dry > 0.) {
				tone = vec4(.93,.76,.50,.50);
				if (landscape == SAVANNA) { tone.rgb = vec3(1.,.82,.57); }
				share = 1.-wet;
			}
		} else if (soil == T_MEADOW && snow < .5) {
			vec3 hue = dice(id,tile.y,77);
			if (season == 0) {
				tone.rgb = hue.x < .4 ? vec3(1.,.88,.92) : (hue.x < .75 ? vec3(1.,.98,.95) : vec3(.98,.70,.80));
				share = .75;
				form.xy = vec2(1.35,.9);
			} else if (season == 1) {
				tone.rgb = vec3(.99,.99,.93);
				share = .22;
				form.xy = vec2(.8,.8);
			} else if (season == 2) {
				tone.rgb = hue.x < .28 ? vec3(.86,.38,.10) : (hue.x < .52 ? vec3(.95,.63,.16) : (hue.x < .70 ? vec3(.68,.20,.12) : (hue.x < .86 ? vec3(.70,.46,.18) : vec3(.97,.80,.30))));
				share = 1.;
			} else {
				tone.rgb = vec3(.62,.44,.24);
				share = .35;
			}
			if (landscape == SAVANNA) {
				tone.rgb = mix(tone.rgb,vec3(.93,.78,.42),.7);
				share = max(share,.4);
				if (season == 0) { form.xy = vec2(1.9,.7); }
			}
			share *= 1.-.45*wet;
			tone.a = 1.;
		}
		if (own.y < share) {
			// It goes as far as the wind goes from the moment it takes off.
			float up = clamp(u/.86,0.,1.);
			float far = blown(clock-max(u-.86,0.)*lasts)-blown(clock-u*lasts);
			far *= puff ? 300. : 330.+130.*own.z;
			vec2 way = home+towards*far;
			float rise = 0.;
			if (puff) {
				tone.a *= sin(PI*u);
				rise = 2.;
				box = vec2(26.+20.*own.z,3.5+3.*at.z);
				form.xy = box;
			} else {
				float loop = since*(7.+5.*own.z)+own.x*TAU;
				rise = 1.+(10.+46.*at.z*push)*pow(4.*up*(1.-up),.8)*(1.+.22*sin(loop));
				way += vec2(-towards.y,towards.x)*(6.*sin(loop*.6));
				if (u > .94) { tone.a = 0.; }
				// It turns in eighths and shows its edge now and then.
				if (up < 1.) {
					form.z = floor(loop*1.7+own.y*8.)*PI*.25;
					form.y *= .35+.65*abs(cos(loop*1.1));
				}
				box = vec2(4.);
			}
			tone.rgb *= light;
			middle = vec2(dot(way,bearing.xy),dot(way,bearing.zw));
			middle.y -= ground_at(way)+rise;
			heart = middle;
		} else { tone.a = 0.; }
	}
	if (tone.a <= 0.) { box = vec2(0.); }
	// The instance already stands at its tile, still unturned.
	vec2 corner = vec2(tile)*TILE;
	VERTEX = middle+(UV*2.-1.)*box-corner;
	place = VERTEX+corner;
}

void fragment() {
	float dot_size = abs(dFdx(place.x));
	float cell = .5*max(1.,ceil(dot_size*2.-.05));
	vec2 at = floor(place/cell);
	if (dusty) {
		// A long low wisp in three steps, frayed at both ends.
		vec2 q = ((at+.5)*cell-heart)/form.xy;
		float torn = sin(at.y*cell*1.9+heart.y)*.22+sin(at.x*cell*.33+at.y*cell*.8)*.12;
		float dense = tone.a*(1.-abs(q.x+torn)-q.y*q.y);
		dense = floor(dense*8.)/8.;
		if (dense <= 0.) { discard; }
		COLOR = vec4(tone.rgb,min(dense*1.15,.5));
	} else {
		vec2 q = (at-floor(heart/cell))*cell;
		q = vec2(q.x*cos(form.z)+q.y*sin(form.z),q.y*cos(form.z)-q.x*sin(form.z));
		vec2 r = q/max(form.xy,vec2(cell*.6));
		if (dot(r,r) > 1.) { discard; }
		// The half behind the rib lies in its own shade.
		COLOR = vec4(tone.rgb*(q.y > cell*.2 ? .74 : 1.),1.);
	}
}
