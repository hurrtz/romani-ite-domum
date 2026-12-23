shader_type canvas_item;
render_mode unshaded;

uniform sampler2D height_map : filter_nearest, repeat_disable;
// Terrain per triangle (core/terrain.gd): R the right triangle of each
// lattice cell, G the left one, as codes 0-6.
uniform sampler2D ground_map : filter_nearest, repeat_disable;
uniform float tree_line = 28.;
// Painted materials (artwork/ground.mjs), two texels to a pixel of the
// world like the buildings. Alpha is the light within each material.
uniform sampler2DArray cloth : filter_nearest_mipmap, repeat_enable;
uniform vec4 bearing = vec4(1.,0.,0.,1.);
// Where the sun throws the shadow of something one unit high, and how
// strongly (shade.gd).
uniform vec3 sunfall = vec3(0.);
varying vec2 world;
// Where the point is drawn, before the camera: height and bearing applied.
varying vec2 seat;
varying vec4 earth;
varying vec2 hillside;
uniform float island_seed;
uniform float extent = 1.0;
uniform float island_radius = 13.9;
uniform int landscape = 0;
uniform int part_count = 0;
uniform vec4 profile[8];
uniform float year;
uniform float snow;
uniform float shower;
// Rain only: how much falls, the seconds of this shower, and how wet the
// ground is, which lasts longer than the rain (weather.gd).
uniform float rainfall;
uniform float moment;
uniform float wet;
uniform float elapsed;
uniform vec4 tint : source_color;

const int FJORDS = 1;
const int SAVANNA = 2;
const int WETLANDS = 3;
const int STRAIT = 4;
#include "wind.gdshaderinc"
// core/terrain.gd codes.
const int T_MEADOW = 1;
const int T_MOUNTAIN = 2;
const int T_DESERT = 3;
const int T_SWAMP = 4;
const int T_LAVA = 5;
const int T_SNOW = 6;
// Layers of the painted materials.
const int GRASS = 0;
const int ROCK = 1;
const int SAND = 2;
const int BOG = 3;
const int SNOW = 4;
const int EMBER = 5;
const int SOIL = 6;


float rand_at(vec2 p) {
	vec3 v = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	v += dot(v, v.yzx + 33.33);
	return fract((v.x + v.y) * v.z);
}

float noise_at(vec2 p) {
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec2 i = floor(p);
	return mix(
		mix(rand_at(i), rand_at(i + vec2(1.0, 0.0)), f.x),
		mix(rand_at(i + vec2(0.0, 1.0)), rand_at(i + vec2(1.0)), f.x),
		f.y);
}

// Ground coordinates in edge lengths from world pixels at bearing zero,
// and the lattice address under them. Rows of the triangle lattice run
// along x; the 2:1 projection halves the depth.
vec2 ground_of(vec2 w) { return vec2(w.x, w.y*2.)/64.; }
vec2 lattice_of(vec2 g) { float y = g.y/.8660254; return vec2(g.x+.5*y, y); }

// One painted material. The repeat is broken up by a few shifted copies
// that take turns over broad patches; they change places along the forms
// of the picture, so that no copy ends in a visible line.
vec4 paint(int layer, vec2 v, float span) {
	float size = float(textureSize(cloth,0).x);
	float turn = noise_at(v*vec2(.0055,.0085) + float(layer)*19.)*6.;
	float n = floor(turn);
	float f = turn-n;
	vec2 uv = v*2./size;
	vec2 dx = vec2(span*2./size,0.);
	float id = float(layer);
	vec2 a = floor(vec2(rand_at(vec2(n,id+3.)),rand_at(vec2(n,id+8.)))*size)/size;
	vec4 here = textureGrad(cloth,vec3(uv+a,id),dx,dx.yx);
	if (f < .2) { return here; }
	n += 1.;
	a = floor(vec2(rand_at(vec2(n,id+3.)),rand_at(vec2(n,id+8.)))*size)/size;
	vec4 next = textureGrad(cloth,vec3(uv+a,id),dx,dx.yx);
	return f + (next.a-here.a)*.3 > .5 ? next : here;
}

// The terrain of the triangle under a ground pixel. A little noise frays
// the straight edges between triangles, as Settlers II blends them.
int terrain_at(vec2 w) {
	vec2 l = lattice_of(ground_of(w));
	vec2 o = floor(l);
	vec2 f = l - o;
	ivec2 t = ivec2(o) + ivec2(67);
	if (t.x < 0 || t.y < 0 || t.x >= 135 || t.y >= 135) { return 0; }
	vec4 c = texelFetch(ground_map,t,0);
	return int(round((f.x >= f.y ? c.r : c.g)*255.));
}

// Match Shores.shape on the ground. The signs distinguish capes and bays.
float mainland(vec2 p, float level) {
	for (int i = 0; i < 8; i++) {
		if (i >= part_count) { break; }
		vec4 q = profile[i];
		vec2 radii = abs(q.zw);
		float value = (1.0 - length((p - q.xy) / radii)) * min(radii.x, radii.y);
		if (q.z > 0.0) {
			float taper = max(0.0, 1.9 - abs(value - level));
			level = max(level, value) + taper * taper / 7.6;
		} else {
			float taper = max(0.0, 1.1 - abs(value + level));
			level = min(level, -value) - taper * taper / 4.4;
		}
	}
	float cape = min(9.8 - p.x, 16.3 - p.x * 0.88 + p.y * 0.9);
	float edge = max(0.0, 2.4 - abs(cape - level));
	return min(cape, level) - edge * edge / 9.6;
}

float height_at(vec2 p) {
	float a = mod(island_seed, 1009.0) * 0.063;
	vec2 q = p / extent;
	vec2 v = q + vec2(1.7, 1.8);
	float angle = atan(v.y, v.x);
	float r = island_radius + 1.15 * sin(5.0 * angle + a) + 0.73 * cos(8.0 * angle - a);
	r += 0.45 * sin(q.x * 1.25 - q.y * 0.62 + a) + 0.35 * sin(q.y * 1.65 + a);
	float level = r - length(v);
	if (part_count > 0) { level = mainland(q, level); }
	float inlet = length(p - vec2(10.3, 0.55)) - 5.38;
	float reef = 0.24 * sin(p.y * 1.3 + a) * smoothstep(0.0, 4.0, abs(p.y));
	if (extent > 1.0) {
		level = level*extent+.32*sin(p.y*1.1+a)*cos(p.x*.9-a)+.17*sin(p.x*1.55+p.y*.63);
	}
	level = min(level, inlet + reef);
	if (island_radius > 15.0 || part_count > 0) {
		float rim = 17.76 * extent - max(abs(p.x), abs(p.y));
		float roll = max(0.0, 1.6 - abs(level - rim));
		level = min(level, rim) - roll * roll / 6.4;
		if (p.x > 10.3) {
			float gulf = p.y - .55;
			float width = 3.5;
			if (extent > 1.0) {
				float east = p.x - 10.3;
				gulf -= 2.2*sin(east*.23)*smoothstep(0.0,8.0,east);
				width += east*.22;
			}
			level = min(level, abs(gulf) - width + reef);
		}
	}
	return level;
}

// Snow on level ground: wide soft drifts, bluish where it is thin.
vec3 drift(vec2 v, float span, float detail, float slope, float cover) {
	vec4 snowfield = paint(SNOW,v,span);
	float light = .60 + (snowfield.a-.5)*.52 + (slope-.5)*.34 + (detail-.5)*.12 + (cover-1.)*.35;
	return mix(vec3(.61,.71,.87),vec3(.985,.988,.965),clamp(light,0.,1.));
}

// Bare rock in the colour of the landscape. The painted light and shadow
// carry the crags; snow stays on the lit side first.
vec3 crag(vec4 stone, float white, vec2 v, float span) {
	float l = stone.a;
	vec3 dark = vec3(.135,.165,.245);
	vec3 middle = vec3(.415,.435,.480);
	vec3 bright = vec3(.875,.855,.785);
	float own = .34;
	if (landscape == FJORDS) {
		dark = vec3(.105,.155,.225); middle = vec3(.365,.425,.480); bright = vec3(.820,.865,.850); own = .2;
	} else if (landscape == SAVANNA) {
		dark = vec3(.285,.095,.110); middle = vec3(.690,.330,.175); bright = vec3(1.0,.765,.430); own = .1;
	} else if (landscape == STRAIT) {
		dark = vec3(.170,.145,.185); middle = vec3(.485,.415,.385); bright = vec3(.930,.830,.680);
	}
	vec3 result = l < .5 ? mix(dark,middle,l*2.) : mix(middle,bright,l*2.-1.);
	result = mix(result,stone.rgb,own);
	if (white > .01 && white*1.12 + (l-.5)*.85 > .68) {
		float light = .02 + .78*l + .36*paint(SNOW,v,span).a;
		result = mix(vec3(.47,.58,.80),vec3(1.,.995,.965),clamp(light,0.,1.));
	}
	return result;
}

// The shore is continuous in grid space. Paint material in world pixels.
// Patches range from hollows through grass to high, dry ground.
vec3 upland(vec2 w, float shore, float grain, float detail, float slope, float blades, vec2 v, float span) {
	float wash = noise_at(w * vec2(.0038, .0065) + mod(island_seed,113.0));
	float patch = noise_at(w * vec2(.008, .014)) * .51 + slope * .29 + wash * .13;
	patch += (detail - .5) * .10 + (blades - .5) * .54 + .05;
	vec3 grass = mix(vec3(.155,.391,.222), vec3(.641,.771,.264), patch);
	grass += vec3(.093,.039,-.02) * smoothstep(.58,.83,patch);
	vec3 late = vec3(.215,.018,-.015);
	if (landscape == FJORDS) {
		grass = mix(vec3(.102,.306,.309),vec3(.562,.726,.352), patch);
		grass += vec3(.11,.06,-.034) * smoothstep(.51,.84,patch);
		float lichen = wash*.7 + slope*.2 + grain*.1;
		grass = mix(grass,vec3(.54,.65,.53),smoothstep(.65,.94,lichen)*.65);
		late = vec3(.18,.022,-.042);
	} else if (landscape == SAVANNA) {
		float gold = smoothstep(.20,.82,patch);
		grass = mix(vec3(.464,.483,.184),vec3(.952,.788,.305),gold);
		float bare = smoothstep(.45,.70,wash*.55 + slope*.30 + detail*.15);
		if (bare > .01) {
			vec4 soil = paint(SOIL,v,span);
			vec3 ochre = mix(vec3(.60,.29,.14), vec3(.98,.69,.31), clamp(slope*.30 + detail*.12 + soil.a*.62,0.,1.));
			// The stalks of the grass stand on the soil at the edge.
			if (bare + (.5-blades)*.8 > .5) { grass = mix(ochre,soil.rgb,.35); }
		}
		late = vec3(.066,-.062,.018);
	} else if (landscape == WETLANDS) {
		grass = mix(vec3(.084,.36,.225), vec3(.689,.849,.285), patch);
		float damp = .72*smoothstep(.2,.8,wash+detail*.16) + .28*(1.0-slope);
		grass = mix(grass, vec3(.116,.424,.289),smoothstep(.31,.9,damp)*.54);
		grass += vec3(.086,.048,.02) * smoothstep(.55,.70,patch);
		late = vec3(.213,.043,-.055);
	} else if (landscape == STRAIT) {
		grass = mix(vec3(.156,.322,.283), vec3(.697,.704,.296), patch);
		float heather = noise_at(w*vec2(.01,.027)+slope*.07)*.45 + wash*.4 + detail*.12 + grain*.09;
		grass = mix(grass,vec3(.604,.403,.395),.62*smoothstep(.63,.86,heather));
		late = vec3(.142,.044,.017);
	}
	if (year == 1.0) { grass += vec3(.06,.018,-.026); }
	if (year == 2.0) { grass += late; }
	if (year == 3.0) {
		float frost = noise_at(w * vec2(.012,.023))*.73 + noise_at(w*.066)*.27;
		frost += .06 - (1.0-snow)*.6;
		// Grass that is still free is wilted and touched by rime.
		grass = mix(grass,vec3(dot(grass,vec3(.35,.5,.15)))*vec3(.98,1.0,.90)+vec3(.02,.03,.05),snow*.55);
		grass += snow*step(.72,blades)*vec3(.16,.18,.20);
		// The blades come through where the cover is thin.
		float cover = smoothstep(.27,.56,frost);
		if (cover + (.5-blades)*.75 > .5) { grass = drift(v,span,detail,slope,cover); }
	}
	return grass;
}

// The cliff above a beach: the same rock, darker towards its foot and
// under the overhanging turf.
vec3 cliff(vec4 stone, float face, float slope, vec2 normal, vec2 v, float span) {
	float l = stone.a*.82 + .12 + clamp(normal.x*.19,-.165,.175);
	l *= .59 + .41*smoothstep(0.0,.38,face);
	if (face > .86) { l -= .15; }
	if (face < .062 || face > .969) { l -= .1; }
	return crag(vec4(stone.rgb*(.7+.3*l),clamp(l,0.,1.)),snow*.5,v,span);
}

vec3 bank(vec2 w, float level, float grain, float detail, float slope, vec2 normal, float apron, float blades, vec2 v, float span) {
	vec4 beach = level < 1.2 ? paint(SAND,v,span) : vec4(.5);
	float texture_shade = clamp(.22*detail+.86*beach.a-.04,0.,1.);
	float shelf = .39 + (.43-detail)*.255 + (.5-grain)*.088 + (.5-slope)*.21;
	float face = 0.0;
	vec3 sand = mix(vec3(.83,.624,.329),vec3(1.0,.88,.569),texture_shade);
	float block = noise_at(w*vec2(.0043,.009)+.57) * .74 + slope*.26;
	if (landscape == FJORDS || landscape == STRAIT) {
		float ledge = smoothstep(.16,.60,block)*apron;
		face = max(0.0,-normal.y + .16)*ledge*(landscape == FJORDS ? .53 : .42);
		sand = mix(vec3(.514,.474,.424),vec3(.857,.827,.682),texture_shade);
		if (landscape == STRAIT) { sand += vec3(.082,.043,.005); }
		shelf += .04*face;
	} else if (landscape == SAVANNA) {
		face = max(0.0,-normal.y)*smoothstep(.44,.67,block)*apron*.275;
		sand = mix(vec3(.77,.436,.20),vec3(1.0,.844,.50),texture_shade);
		shelf *= 1.18;
	} else if (landscape == WETLANDS) {
		shelf *= .49;
		sand = mix(vec3(.341,.443,.246),vec3(.774,.772,.404),texture_shade);
	}
	float crag = smoothstep(.015,.205,face);
	float lip = .318 + (.5-slope)*.085 + (.5-detail)*.062 + (.5-grain)*.036;
	float turf = mix(shelf,lip,crag);
	face = min(face,turf-.036);
	float line = turf-level;
	if (line < 0.0) {
		vec3 grass = upland(w,level,grain,detail,slope,blades,v,span);
		if (line > -.095 && snow < .65) { grass += vec3(.084,.047,-.01); }
		if (line > -.034 && crag > .5) { grass += vec3(.085,.075,.035); }
		return grass;
	}
	if (line < face && level > .044) {
		return cliff(paint(ROCK,v,span),1.0-line/face,slope,normal,v,span);
	}
	if (line-face < .06) { sand *= vec3(.87,.86,.81); }
	if (level < .087 + .048*detail) { sand *= vec3(.858,.889,.936); }
	sand = mix(sand,beach.rgb*(landscape == WETLANDS ? vec3(.72,.84,.70) : vec3(1.)),.28);
	return sand;
}

// Sand as it lies on the beach and on the sea bed before it.
vec3 strand(float light) {
	vec3 sand = mix(vec3(.83,.624,.329),vec3(1.0,.88,.569),light);
	if (landscape == FJORDS || landscape == STRAIT) {
		sand = mix(vec3(.514,.474,.424),vec3(.857,.827,.682),light);
		if (landscape == STRAIT) { sand += vec3(.082,.043,.005); }
	} else if (landscape == SAVANNA) { sand = mix(vec3(.77,.436,.20),vec3(1.0,.844,.50),light); }
	else if (landscape == WETLANDS) { sand = mix(vec3(.341,.443,.246),vec3(.774,.772,.404),light); }
	return sand;
}

// Waves of the open water: direction on the ground, radians to a pixel and
// radians to a second, from 78 pixels down to 5. The long ones are faster,
// as on deep water, and every one is back at its start after LOOP seconds.
const float LOOP = 240.;
const vec4 TRAIN[13] = {
	vec4(0.3310,0.9436,0.08055,4.39823), vec4(0.9449,0.3273,0.10069,4.92183),
	vec4(-0.1322,0.9912,0.12587,5.49779), vec4(0.9862,-0.1658,0.15733,6.15229),
	vec4(-0.5750,0.8181,0.19666,6.85914), vec4(0.7085,0.7057,0.24583,7.67072),
	vec4(-0.4010,0.9161,0.30729,8.58702), vec4(0.9965,0.0833,0.38411,9.60804),
	vec4(0.1369,0.9906,0.48014,10.73377), vec4(-0.7911,0.6117,0.60017,11.99041),
	vec4(0.8854,0.4648,0.75021,13.43031), vec4(-0.4905,0.8715,0.93777,15.00110),
	vec4(0.9766,-0.2149,1.17221,16.78134)
};

// Sum of sharp-crested waves. Each drags the following ones towards its
// crest, which leaves broad troughs and narrow broken ridges. Waves too
// short to be drawn at this distance are left out. Height 0-1 and slope.
vec3 chop(vec2 w, float time, float span) {
	vec2 g = vec2(w.x,w.y*2.);
	float part = 1.;
	vec3 sum = vec3(0.);
	float whole = 0.;
	for (int i = 0; i < 13; i++) {
		vec4 q = TRAIN[i];
		if (q.z*span > 1.6) { break; }
		float phase = dot(g,q.xy)*q.z-time*q.w;
		float up = exp(sin(phase)-1.);
		float rise = up*cos(phase);
		g += q.xy*rise*part*.62/q.z;
		// The short ones are low but as steep as the long ones.
		sum += vec3(up*part,q.xy*rise*(.35+.65*part)*1.15);
		whole += part;
		part *= .88;
	}
	return sum/whole;
}

// Veins between bubbles: the lace of old foam and the net of light on the
// bed. 1 on a vein.
float lace(vec2 p) {
	float a = noise_at(p)+.5*noise_at(p*2.1+7.);
	return 1.-abs(a-.75)*2.7;
}

// The surf before a coast. d is the distance from the waterline in edges.
// Returns foam 0-1, the light on the face of the wave, and how far up the
// beach the last wave has run.
vec3 surf(vec2 w, float d, float time, float force, float span) {
	float bend = noise_at(w*vec2(.0052,.0104))*2.6;
	float x = d*1.05+time*.44+bend+(noise_at(w*vec2(.03,.06))-.5)*.16;
	float n = floor(x);
	float f = x-n;
	float set = noise_at(w*vec2(.013,.026)+vec2(mod(n,64.)*17.3,mod(n,64.)*5.1));
	float power = force*smoothstep(.30,.68,set);
	// Out there the crest only bends the light. It breaks near the beach.
	float near = 1.-smoothstep(.55+.65*power,1.0+.75*power,d);
	float born = 1.-smoothstep(1.3,2.3,d);
	float face = smoothstep(.80,.97,f)*(1.-smoothstep(.97,1.,f));
	float back = (1.-smoothstep(0.,.20,f));
	float light = born*(back*.42-face*.55)*min(1.,power*1.25);
	vec2 q = w*vec2(.115,.23)+vec2(0.,mod(n,64.)*9.);
	float net = lace(q);
	float lip = 1.-smoothstep(.0,.045+.05*power,f);
	float trail = 1.-smoothstep(.02,.70,f);
	float foam = near*power*max(lip*1.6,trail*(.42+net*.85));
	return vec3(foam,light,0.);
}

// The wave that has reached the beach runs up quickly and drains slowly.
// x: how far it stands up the sand, y: how far it came, z: 1 while it rises.
vec3 swash(vec2 w, float time, float force) {
	float bend = noise_at(w*vec2(.0052,.0104))*2.6;
	float x = time*.44+bend;
	float n = floor(x);
	float u = x-n;
	float set = noise_at(w*vec2(.013,.026)+vec2(mod(n,64.)*17.3,mod(n,64.)*5.1));
	float reach = (.035+.115*force*smoothstep(.1,.8,set))*(.75+.5*noise_at(w*vec2(.09,.18)));
	float rise = u < .28 ? sin(u/.28*1.5708) : 1.-smoothstep(.28,1.,u)*1.15;
	return vec3(reach*rise,reach,u < .28 ? 1. : 0.);
}

vec3 sea(vec2 w, float shore, float grain, float detail, float apron, vec2 v, float span) {
	vec3 shallows = vec3(.228,.786,.753);
	vec3 mid = vec3(.042,.568,.661);
	vec3 deep = vec3(.035,.272,.446);
	float wind = .79;
	float shelf = 1.0;
	if (landscape == FJORDS) {
		shallows = vec3(.337,.727,.714);
		mid = vec3(.061,.381,.531);
		deep = vec3(.048,.167,.268);
		shelf = .73;
		wind = .59;
	} else if (landscape == SAVANNA) {
		shallows = vec3(.269,.807,.711);
		mid = vec3(.034,.535,.623);
		deep = vec3(.044,.228,.364);
		shelf = .94;
		wind = .69;
	} else if (landscape == WETLANDS) {
		shallows = vec3(.417,.695,.451);
		mid = vec3(.061,.443,.418);
		deep = vec3(.042,.208,.281);
		shelf = 1.34;
		wind = .17;
	} else if (landscape == STRAIT) {
		shallows = vec3(.266,.748,.736);
		mid = vec3(.119,.459,.601);
		deep = vec3(.085,.175,.332);
		wind = 1.28;
	}
	float time = mod(elapsed,LOOP);
	wind *= .68 + .32*apron + shower*.29;
	vec3 wave = chop(w,time,span);
	vec2 tilt = vec2(dot(wave.yz,bearing.xy),dot(wave.yz,bearing.zw));
	float wide = noise_at(w*vec2(.004,.009)-vec2(.012,.006)*elapsed);
	float d = -shore;
	vec3 roll = d < 2.4 ? surf(w,d,elapsed,wind,span) : vec3(0.);
	float depth = d/shelf+.10*(detail-.5);

	// What the water itself looks like at this depth.
	vec3 blue = mix(shallows,mid,smoothstep(.04,2.1,depth));
	blue = mix(blue,deep,smoothstep(1.48,6.1,depth));
	// The bed shines through: ribbed sand, dark weed, a net of light.
	float clear = exp(-depth*1.55)*(landscape == WETLANDS ? .5 : 1.);
	if (clear > .03) {
		vec2 bent = v+floor(tilt*7.*min(1.,depth*2.)+.5)*.5;
		vec4 grit = paint(SAND,bent,span);
		vec3 bed = strand(clamp(.1+.86*grit.a,0.,1.));
		float weed = noise_at(w*vec2(.017,.034)+3.)*.7+detail*.3;
		weed = smoothstep(.52,.62,weed+(grit.a-.5)*.25)*smoothstep(.25,.7,depth);
		bed = mix(bed,vec3(.13,.30,.22),weed*.75);
		vec2 net = w*vec2(.075,.15)+tilt*1.4;
		float glow = lace(net+vec2(elapsed*.31,elapsed*.12))*.6+lace(net*1.31-vec2(elapsed*.22,-elapsed*.17)+9.)*.6;
		bed *= .86+.55*smoothstep(.62,1.05,glow)*smoothstep(.05,.35,depth);
		blue = mix(blue,bed*mix(vec3(1.),shallows*1.15,clamp(depth*2.4,0.,1.)),clear*.82);
	}
	// Slopes turned away mirror the sky, those turned here show the depth.
	float relief = (.35+.65*smoothstep(.1,1.5,d))*(.55+.6*wind)*(.75+.5*wide);
	// From afar only the colour of the water counts, not each wave.
	relief /= 1.+.55*max(0.,span-1.);
	float tone = (tilt.y*.85+tilt.x*.55)*relief*3.1+(wave.x-.42)*.55*relief+roll.y;
	tone = floor(tone*7.+grain*.12+.42)/7.;
	blue *= 1.+min(tone,0.)*vec3(.95,.62,.46);
	blue += max(tone,0.)*vec3(.24,.36,.33);
	// Sparks where a ridge throws the sun back.
	float spark = (tilt.x*.7+tilt.y*.7+(wave.x-.4)*.5)*relief;
	float glitter = smoothstep(.35,.75,wide);
	if (spark > .30-.09*glitter) { blue = mix(blue,vec3(.86,.99,.97),spark > .37-.10*glitter && grain > .3 ? .8 : .34); }
	// Foam: on the breaking wave, and as white caps in a strong wind.
	if (landscape != WETLANDS) {
		float foam = roll.x;
		foam = max(foam,(wave.x-.80)*6.*smoothstep(.85,1.2,wind));
		if (foam > .52) { blue = mix(blue,vec3(.93,.985,.96)-vec3(.13,.07,.05)*step(foam,.72)*(1.-grain*.5),foam > .72 ? .95 : .78); }
		else if (foam > .34) { blue += vec3(.10,.15,.13); }
	}
	return blue;
}

// Water on the beach: a thin sheet that comes and goes, and sand that it
// has left wet behind it.
vec3 lapped(vec3 base, vec2 w, float shore, float detail, float grain, float apron) {
	float wind = landscape == WETLANDS ? .12 : landscape == STRAIT ? 1.28 : landscape == FJORDS ? .59 : .75;
	vec3 run = swash(w,elapsed,wind*(.68+.32*apron+shower*.29));
	float at = shore+(detail-.5)*.02;
	if (at < run.x) {
		float thin = clamp((run.x-at)*9.,0.,1.);
		base = mix(base*vec3(.80,.86,.86),vec3(.52,.82,.78),.25+.4*thin);
		float edge = run.x-at;
		if (landscape != WETLANDS && (edge < .012+.014*run.z || lace(w*vec2(.13,.26))*.8+grain*.2 > 1.02-.35*run.z)) { base = mix(base,vec3(.95,.99,.96),.85); }
		return base;
	}
	if (at < run.y) {
		// Wet sand is dark and mirrors a little of the sky.
		base = base*vec3(.70,.72,.76)+vec3(.05,.08,.10)*(1.-smoothstep(0.,.05,at-run.x));
		if (landscape != WETLANDS && run.y-at < .010 && noise_at(w*vec2(.21,.4)+floor(elapsed*.44)) > .52) { base = mix(base,vec3(.93,.97,.93),.6); }
	}
	return base;
}

#include "streets.gdshaderinc"

// Each sample cell holds two equilateral triangles of a third of an
// edge: 64/3 world pixels across and 9.24 pixels from row to row. The
// right one has its flat side on top, the left one at the bottom.
// Recover the exact plane from the three corners, even at a shared
// edge on a tile GPU.
vec2 face_slope(vec2 uv) {
	ivec2 size = textureSize(height_map,0);
	vec2 at = uv*vec2(size)-.5;
	ivec2 origin = clamp(ivec2(floor(at)),ivec2(0),size-ivec2(2));
	bool right = fract(at.x) >= fract(at.y);
	float a = texelFetch(height_map,origin,0).r;
	float c = texelFetch(height_map,origin+ivec2(1),0).r;
	float e = 64./3.;
	float row = e*.4330127;
	if (right) {
		float b = texelFetch(height_map,origin+ivec2(1,0),0).r;
		return vec2((b-a)/e,(c-(a+b)*.5)/row);
	}
	float d = texelFetch(height_map,origin+ivec2(0,1),0).r;
	return vec2((c-d)/e,((c+d)*.5-a)/row);
}
// How much of the ground around a pixel is of each kind: rock, snow, sand
// and swamp, and lava apart. Six probes on a ring frame the pixel.
vec4 mixture(vec2 at, out float lava) {
	vec4 sum = vec4(0.);
	lava = 0.;
	for (int i = 0; i < 7; i++) {
		vec2 step_by = i == 6 ? vec2(0.) : vec2(cos(float(i)*1.0471976),sin(float(i)*1.0471976)*.5)*8.5;
		int kind = terrain_at(at+step_by);
		if (kind == T_MOUNTAIN || kind == T_SNOW || kind == T_LAVA) { sum.x += 1.; }
		if (kind == T_SNOW) { sum.y += 1.; }
		if (kind == T_DESERT) { sum.z += 1.; }
		if (kind == T_SWAMP) { sum.w += 1.; }
		if (kind == T_LAVA) { lava += 1.; }
	}
	lava /= 7.;
	return sum/7.;
}

vec3 highland(vec3 base, vec2 w, vec2 incline, float detail, float grain, float patch, float blades, vec2 v, float span) {
	float h = earth.r;
	float till = earth.g;
	vec3 normal = normalize(vec3(-incline*vec2(2.85,1.52),1.));
	vec3 sun = normalize(vec3(-.84,-.64,1.));
	float light = dot(sun,normal)-sun.z;
	float strata = h + (patch-.5)*8.4 + (grain-.5)*2.8;
	vec2 at = w + (vec2(noise_at(w*.043),noise_at(w*.043+vec2(17.,5.)))-.5)*17.
		+ (vec2(noise_at(w*.17+31.),noise_at(w*.17+vec2(7.,50.)))-.5)*8.;
	float lava;
	vec4 part = mixture(at,lava);
	bool stony = false;
	if (part.z > 0.) {
		vec4 dune = paint(SAND,v,span);
		vec3 sand = dune.rgb*mix(vec3(.93,.90,.86),vec3(1.06,1.04,1.),patch);
		if (landscape == SAVANNA) { sand *= vec3(1.04,.90,.76); }
		// Tufts of grass run out into the sand.
		if (part.z + (.5-blades)*.7 > .5) {
			base = sand;
			if (snow > .3 && snow*.55 + (dune.a-.5)*.5 + (patch-.5)*.5 > .42) { base = drift(v,span,detail,patch,.8); }
		}
	}
	if (part.w > 0.) {
		vec4 marsh = paint(BOG,v,span);
		if (part.w + (.5-blades)*.45 > .5) {
			base = marsh.rgb*mix(vec3(.80,1.02,.84),vec3(.98,1.20,.92),patch);
			// Open water between the hummocks has no colour of its own.
			float water = smoothstep(.13,.05,max(max(marsh.r,marsh.g),marsh.b)-min(min(marsh.r,marsh.g),marsh.b));
			float gleam = noise_at(v*vec2(.05,.21)+vec2(elapsed*.19,elapsed*.07));
			base = mix(base,vec3(.09,.19,.21)+marsh.a*vec3(.20,.29,.31),water*(1.-snow)*.8);
			base += water*(1.-snow)*vec3(.07,.11,.12)*smoothstep(.5,.8,gleam);
			if (snow > .2) {
				if (water > .5) { base = mix(base,vec3(.58,.71,.80)+.12*marsh.a,snow*.75); }
				else if (snow*.75 + (marsh.a-.5)*.7 > .5) { base = drift(v,span,detail,patch,.85); }
			}
		} else { base = mix(base,base*vec3(.70,.72,.60),smoothstep(.1,.5,part.w)*(1.-snow)); }
	}
	if (part.x > 0.) {
		vec4 stone = paint(ROCK,v,span);
		if (part.x + (stone.a-.5)*.55 > .5) {
			stony = true;
			float course = noise_at(w * vec2(.021,.071) + vec2(.043,-.044)*h);
			float white = part.y;
			if (landscape != SAVANNA) {
				white = max(white,smoothstep(tree_line+4.,tree_line+30.,strata+course*9.+snow*14.)*.86);
				white = max(white,snow*(.50+.22*course));
			}
			vec3 rock = crag(stone,white,v,span);
			// Turf holds on where the foot of the mountain is not steep.
			float turf = (1.-smoothstep(4.,17.,strata+course*9.))*(1.-snow);
			if (landscape != SAVANNA && stone.a > .22 && turf*.9 + (blades-.5)*.35 + (.5-abs(stone.a-.5))*.2 > .78) {
				rock = mix(rock,base*(.72+.40*stone.a),.8);
			}
			base = rock;
			if (lava > 0.) {
				vec4 flow = paint(EMBER,v,span);
				if (lava + (.5-stone.a)*.4 > .5) {
					float heat = smoothstep(.25,.7,flow.r-flow.b);
					float pulse = noise_at(v*vec2(.03,.05)+vec2(elapsed*.11,elapsed*.05));
					base = flow.rgb*(1.+heat*(pulse-.4)*.7);
				}
			}
		}
	}
	float soil = smoothstep(.04,.91,till+.28*(patch-.5)+.09*(grain-.5));
	if (till > 0.) {
		vec4 earthen = paint(SOIL,v,span);
		vec3 loam = mix(vec3(.36,.215,.10),vec3(.835,.63,.33),clamp(patch*.30+earthen.a*.62,0.,1.));
		if (landscape==SAVANNA) { loam*=vec3(1.06,.87,.81); }
		base = mix(base,loam,soil*(1.-snow*.8));
	}
	base = trackway(base,grain,detail,patch);
	float tone = floor((light+.04*(grain-.5))*25.+.5)/25.;
	if (stony) { tone *= tone > 0. ? 1.25 : .82; }
	base *= vec3(1.)+min(tone,0.)*vec3(.74,.67,.40);
	base += max(tone,0.)*vec3(.42,.34,.15);
	// A mountain throws a short shadow on the ground beside it.
	if (!stony && sunfall.z > 0.) {
		vec2 off = -11.*sunfall.xy;
		off = vec2(bearing.w*off.x-bearing.y*off.y,bearing.x*off.y-bearing.z*off.x);
		int above = terrain_at(at+off);
		if (above == T_MOUNTAIN || above == T_SNOW) { base *= mix(vec3(1.),vec3(.62,.66,.74),sunfall.z); }
	}
	return base;
}

// How little grows here, from the colours of the painted ground: earth is
// redder than any grass and stone and shingle are greyer.
float barren(vec3 c) {
	vec2 q = c.rb/max(c.g,.01);
	return max(smoothstep(1.22,1.42,q.x),smoothstep(.55,.72,q.y)*smoothstep(.72,.86,q.x));
}

// A gust combs the meadow in light bands and roughens the water in dark
// ones. They run with it at half its speed.
vec3 combed(vec3 base, vec2 w, float shore, float blades) {
	float clock = wind_clock(w);
	float push = gust(clock);
	if (push <= 0.) { return base; }
	float n = floor(clock/pace.x);
	vec2 along = vec2(dot(w,towards)-pace.z*(clock-n*pace.x),dot(w,vec2(-towards.y,towards.x))*2.);
	float band = noise_at(along*vec2(.021,.013)+n*vec2(17.,5.))*.68+noise_at(along*vec2(.055,.026))*.32;
	if (shore < 0.) { return base*(1.-push*smoothstep(.46,.70,band)*vec3(.17,.11,.07)); }
	float green = (1.-barren(base))*(1.-snow);
	float bright = smoothstep(.47,.74,band+(blades-.5)*.22);
	return base*(1.+push*green*(bright*vec3(.27,.24,.14)-.05));
}

// Rain darkens the ground, most where nothing grows, and leaves shallow
// puddles there that mirror the grey sky.
vec3 soaked(vec3 base, vec2 w, vec2 v, float detail) {
	float bare = barren(base);
	bare *= 1.-smoothstep(.72,.95,min(base.r,min(base.g,base.b)))*snow;
	base *= 1.-wet*(.09+.15*bare)*vec3(1.05,.95,.78);
	float pool = noise_at(w*vec2(.031,.066)+41.)*.72+detail*.28;
	pool = step(.665-.05*wet,pool)*bare*smoothstep(.15,.7,wet);
	if (pool > .1) {
		// None on a mountain: there the water runs off.
		int kind = terrain_at(w);
		if (kind == T_MOUNTAIN || kind == T_SNOW || kind == T_LAVA) { pool = 0.; }
	}
	float gleam = noise_at(v*vec2(.06,.31)+7.);
	base = mix(base,vec3(.50,.60,.69)+.24*step(.66,gleam),pool*.46);
	return base+wet*(1.-bare)*step(.80,rand_at(floor(v)+9.))*step(.62,gleam)*vec3(.10,.12,.10);
}

// Where the drops strike: a little crown on land, a ring on the water.
// One place in each brick of a wall, never two at a time.
vec3 struck(vec3 base, vec2 v, bool afloat) {
	vec2 brick = vec2(19.,11.);
	float line = floor(v.y/brick.y);
	float push = floor(rand_at(vec2(line,3.))*19.);
	vec2 o = vec2(floor((v.x+push)/brick.x),line);
	vec3 own = dice(int(o.x),int(o.y),11);
	float turn = moment/(afloat ? .42 : .17)+own.x*7.;
	float n = floor(turn);
	float u = turn-n;
	vec3 now = dice(int(o.x),int(o.y),int(n)+100);
	if (now.z > rainfall*.8) { return base; }
	if (afloat) {
		vec2 q = v-(o*brick-vec2(push,0.)+brick*(.33+.34*now.xy));
		float r = length(q*vec2(1.,2.));
		float ring = 1.+5.*u;
		if (abs(r-ring) < .55) { return base+(1.-u)*(q.y < 0. ? vec3(.24,.25,.23) : vec3(.10,.12,.12)); }
		return base;
	}
	vec2 at = floor((o*brick-vec2(push,0.)+brick*(.15+.7*now.xy))*2.);
	ivec2 k = ivec2(floor(v*2.)-at);
	int x = abs(k.x);
	bool on = false;
	if (u < .22) { on = x == 0 && (k.y == 0 || k.y == -1); }
	else if (u < .46) { on = (x == 1 && k.y == -1) || (x == 2 && k.y == -2) || (x == 0 && k.y == 0); }
	else if (u < .72) { on = (x == 3 && k.y == -1) || (x == 2 && k.y == 0) || (x == 1 && k.y == 1); }
	return on ? mix(base,vec3(.84,.92,.97),u < .46 ? .62 : .36) : base;
}

void vertex() {
	earth = textureLod(height_map,UV,0.);
	// Central differences smooth the light across natural slopes.
	// Keep the crease of a terrace where the crew cuts into the hill.
	vec2 step_by = 1./vec2(textureSize(height_map,0));
	// One sample along a row is 64/3 pixels across; one step down x+2y
	// lies straight below, 18.48 pixels lower.
	vec2 east = vec2(step_by.x,0.);
	vec2 south = vec2(step_by.x,2.*step_by.y);
	hillside.x=(textureLod(height_map,UV+east,0.).r-textureLod(height_map,UV-east,0.).r)*.0234375;
	hillside.y=(textureLod(height_map,UV+south,0.).r-textureLod(height_map,UV-south,0.).r)*.0270633;
	world = VERTEX;
	// Keep texture and height samples tied to the unturned ground.
	VERTEX = vec2(dot(world,bearing.xy),dot(world,bearing.zw));
	VERTEX.y -= earth.r;
	seat = VERTEX;
}

void fragment() {
	// Half a pixel of the world is one texel, everywhere alike: find the
	// ground under the middle of the texel that is drawn here.
	float span = dFdx(seat).x;
	vec2 v = floor(seat*2.)*.5+.25;
	vec2 rest = (v-seat)/span;
	vec2 w = world+dFdx(world)*rest.x+dFdy(world)*rest.y;
	vec2 p = ground_of(w);
	float elevation = height_at(p);
	float detail = noise_at(w * vec2(.076,.124));
	float slope = noise_at(w * vec2(.021,.038));
	float grain = rand_at(floor(v*2.));
	float shore = elevation + .17*(slope-.5) + .055*(detail-.5);
	float apron = smoothstep(2.6,7.8,distance(p,vec2(4.0,0.0)));
	vec3 pigment;
	float turf = .5;
	if (shore >= 0.0) {
		// One pixel east and south on the unprojected coast. Inland
		// grass never uses this direction.
		vec2 facing = vec2(0.);
		if (shore < 1.) {
			vec2 grad = vec2(height_at(p+vec2(1.,0.)/64.),height_at(p+vec2(0.,2.)/64.))-elevation;
			facing = grad/max(.002,length(grad));
		}
		float blades = paint(GRASS,v,span).a;
		turf = blades;
		pigment = bank(w,shore,grain,detail,slope,facing,apron,blades,v,span);
		// Preserve the terrace without exposing the diagonal of every
		// underlying triangle through the compacted soil.
		float cut = smoothstep(.04,.54,earth.g);
		vec2 incline = mix(hillside,face_slope(UV),.085+cut*(.13+.10*detail));
		incline=vec2(dot(incline,bearing.wz*vec2(1.,-1.)),dot(incline,bearing.yx*vec2(-1.,1.)));
		pigment = highland(pigment,w,incline,detail,grain,slope,blades,v,span);
		if (shore < .24) { pigment = lapped(pigment,w,shore,detail,grain,apron); }
	} else {
		pigment = sea(w,shore,grain,detail,apron,v,span);
		if (shore > -.02) { pigment = lapped(pigment,w,shore,detail,grain,apron); }
	}
	pigment = combed(pigment,w,shore,turf);
	if (wet > 0. && shore >= 0.) { pigment = soaked(pigment,w,v,detail); }
	if (rainfall > .01) { pigment = struck(pigment,v,shore < 0.); }
	// The clouds go with the wind.
	float cloud = noise_at(w * vec2(0.0033, 0.006) - vec2(elapsed*0.026, elapsed*0.012));
	pigment *= 1.0 - 0.125 * smoothstep(0.63, 0.93, cloud);
	pigment *= vec3(1.0 - 0.12 * shower, 1.0 - 0.055 * shower, 1.0);
	COLOR = vec4(pigment * tint.rgb, 1.0);
}
