shader_type canvas_item;
render_mode unshaded;

uniform sampler2D height_map : filter_nearest, repeat_disable;
// Terrain per triangle (core/terrain.gd): R the right triangle of each
// lattice cell, G the left one, as codes 0-6.
uniform sampler2D ground_map : filter_nearest, repeat_disable;
uniform float tree_line = 28.;
uniform vec4 bearing = vec4(1.,0.,0.,1.);
varying vec2 world;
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
uniform float elapsed;
uniform vec4 tint : source_color;

const int FJORDS = 1;
const int SAVANNA = 2;
const int WETLANDS = 3;
const int STRAIT = 4;
// core/terrain.gd codes.
const int T_MEADOW = 1;
const int T_MOUNTAIN = 2;
const int T_DESERT = 3;
const int T_SWAMP = 4;
const int T_LAVA = 5;
const int T_SNOW = 6;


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

// The shore is continuous in grid space. Paint material in world pixels.
// Patches range from hollows through grass to high, dry ground.
vec3 upland(vec2 w, float shore, float grain, float detail, float slope) {
	float wash = noise_at(w * vec2(.0038, .0065) + mod(island_seed,113.0));
	float patch = noise_at(w * vec2(.008, .014)) * .51 + slope * .29 + wash * .13;
	patch += (detail - .5) * .155 + grain * .118;
	patch = floor(patch * 16.0) / 16.0;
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
		float bare = wash*.44 + slope*.20 + detail*.075 + grain*.04 + (.9-patch)*.4;
		vec3 ochre = mix(vec3(.672,.335,.164), vec3(.967,.656,.283), slope*.6 + detail*.27 + grain*.13);
		grass = mix(grass,ochre,smoothstep(.537,.643,bare));
		late = vec3(.066,-.062,.018);
	} else if (landscape == WETLANDS) {
		grass = mix(vec3(.084,.36,.225), vec3(.689,.849,.285), patch);
		float damp = .72*smoothstep(.2,.8,wash+detail*.16) + .28*(1.0-slope);
		grass = mix(grass, vec3(.116,.424,.289),smoothstep(.31,.9,damp)*.54);
		grass += vec3(.086,.048,.02) * step(.61,patch);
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
		frost += grain*.13 - (1.0-snow)*.6;
		grass *= mix(vec3(1.0), vec3(.88,.89,1.22), snow);
		vec3 ice = mix(vec3(.648,.753,.81), vec3(.98,.986,.894),floor(detail*4.0)*.15+grain*.39+.14);
		grass = mix(grass,ice,smoothstep(.314,.568,frost));
	}
	float blade = rand_at(floor(w / vec2(3.0,1.0)));
	if (blade > .967) { grass += vec3(.09,.085,.02); }
	if (blade < .024) { grass -= vec3(.074,.065,0.0); }
	return grass;
}

// A broken line of projecting and recessed crags. Vertical joints run
// through several layers. Shade the little ledges on their lower edge.
vec3 shingle(vec2 w, float face, float grain, float detail, float slope, vec2 normal) {
	float x = w.x + w.y*.118 + (detail-.5)*2.0 + slope*5.0;
	float y = w.y - slope*2.7 + detail*1.6;
	float pitch = noise_at(vec2(x*.032,0.0));
	float joint = x*.064 + 1.43*pitch + noise_at(vec2(y*.022,x*.027))*.96;
	float block = rand_at(vec2(floor(joint),5.0));
	float layer = y*.121 + block*1.92 - x*.021 + grain*.15 + .63*noise_at(w*.082);
	float split = rand_at(vec2(floor(joint),floor(layer)));
	float edge = fract(joint+floor(layer*.4)*.123);
	float lit = .45 + .32*(block-.47) + .25*(split-.5) + .14*detail + grain*.072;
	lit += clamp(normal.x*.19,-.165,.175);
	if (edge < .28) { lit += .093; }
	if (edge > .67) { lit -= .144; }
	if (fract(layer) < .24) { lit += .121; }
	if (edge > .92 || (fract(layer) > .827 && split < .64)) { lit -= .18; }
	if (edge < .115 && split > .4) { lit += .141; }
	lit *= .59 + .41*smoothstep(0.0,.38,face);
	if (face > .86) { lit-=.176; }
	if (face < .062 || face > .969) { lit-=.101; }
	lit = clamp(floor(lit*8.0)*.125,.0,1.0);
	vec3 result = mix(vec3(.091,.133,.191),vec3(.765,.814,.777),lit);
	if (landscape == STRAIT) { result = mix(vec3(.174,.148,.176),vec3(.904,.776,.606),lit); }
	if (landscape == SAVANNA) { result = mix(vec3(.327,.108,.103),vec3(.994,.716,.36),lit); }
	if (landscape != SAVANNA && face+slope*.55-grain*.2 > 1.17) { result *= vec3(.84,.95,.66); }
	return result;
}

vec3 bank(vec2 w, float level, float grain, float detail, float slope, vec2 normal, float apron) {
	float texture_shade = .76*detail+.24*grain;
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
		vec3 grass = upland(w,level,grain,detail,slope);
		if (line > -.095 && snow < .65) { grass += vec3(.084,.047,-.01); }
		if (line > -.034 && crag > .5) { grass += vec3(.085,.075,.035); }
		return grass;
	}
	if (line < face && level > .044) {
		return shingle(w,1.0-line/face,grain,detail,slope,normal);
	}
	if (line-face < .06) { sand *= vec3(.87,.86,.81); }
	if (level < .087 + .048*detail) { sand *= vec3(.858,.889,.936); }
	if (grain > .963) { sand += vec3(.081,.089,.073); }
	if (grain < .028 && detail < .33) {sand *= .83;}
	return sand;
}

// The long swell goes inshore while the wind travels across it. Break
// a crest into foam only in the shallows. All motion uses the village clock.
vec3 sea(vec2 w, float shore, float grain, float detail, float apron) {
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
	// Keep phase independent of weather and position over a long game.
	float time = elapsed * (.55 + wind*.52);
	wind *= .68 + .32*apron + shower*.29;
	float swell = noise_at(w * vec2(.021,.055) - vec2(time*.133,time*.047));
	float ripple = noise_at(w * vec2(.032,.277) + vec2(time*.104,time*.32));
	float d = -shore + (detail-.5)*.117 + (swell-.5)*.18 + (ripple-.5)*.053;
	// Darker sandbars under the outer ripples. Turquoise over shallow water.
	float depth = d/shelf + .195*(detail-.5) + .36*(swell-.5);
	vec3 blue = mix(shallows,mid,smoothstep(.04,2.1,depth));
	blue = mix(blue,deep,smoothstep(1.48,6.1,depth));
	float sun = noise_at(w*vec2(.004,.009) - vec2(.012,.006)*time);
	float flicker = floor((swell*.64+ripple*.36)*8.0)*.125;
	blue += vec3(.077,.127,.123)*(flicker-.474)*(.6+wind*.55);
	blue += vec3(.04,.087,.064)*(sun-.42);
	float wave = sin(10.49*d + time*1.95 + 1.06*swell + .37*ripple);
	float crest = wave + .38*(swell-.5) + .16*(grain-.5);
	float surge = smoothstep(.28,.99,crest) * (1.0-smoothstep(.5,1.92,d))*wind;
	blue += vec3(.079,.129,.114)*surge;
	float wash = .024 + .053*wind*(.5+.5*wave) + .017*swell;
	if (landscape == WETLANDS) {
		if (d < wash) { blue = mix(blue,vec3(.731,.865,.521),.23+.6*swell); }
		if (d > .08 && d < .48 && crest > 1.045) { blue += vec3(.091,.133,.119); }
	} else {
		float beach = 1.0-smoothstep(.04,.138,d-wash);
		float foam = max(beach,surge);
		if (d < wash || (foam > .328 && crest > .975-wind*.038 && swell > .36)) {
			blue = mix(blue,vec3(.889,.992,.925),.59+.34*grain);
		} else if (foam > .28 && detail+grain*.28 > .78) {
			blue += vec3(.163,.221,.19)*foam;
		}
	}
	// Thin broken lines on the surface. Avoid a field of independent
	// blinking dots by sampling an advancing crest at two scales.
	float glint = noise_at(w*vec2(.092,.704)-vec2(time*.248,time*.477));
	if (ripple > .687 && glint+swell*.34 > .968) {
		blue += vec3(.36,.342,.286)*(.12+wind*.26+sun*.74);
	} else if (glint < .26 && ripple < .339) {
		blue *= vec3(.956,.918,.941);
	}
	if (wind > 1.0 && d > 1.2 && ripple > .83 && swell > .719 && glint > .34) {
		blue = mix(blue,vec3(.804,.958,.985),.56);
	}
	return blue;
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
vec3 highland(vec3 base, vec2 w, vec2 incline, float detail, float grain, float patch, int kind) {
	float h = earth.r;
	float till = earth.g;
	vec3 normal = normalize(vec3(-incline*vec2(2.85,1.52),1.));
	vec3 sun = normalize(vec3(-.84,-.64,1.));
	float light = dot(sun,normal)-sun.z;
	float strata = h + (patch-.5)*8.4 + (grain-.5)*2.8;
	// Rock only where the terrain is mountain, snow or lava (RttR).
	float outcrop = (kind == T_MOUNTAIN || kind == T_SNOW || kind == T_LAVA) ? 1. : 0.;
	if (kind == T_DESERT) {
		float ripple = noise_at(w * vec2(.05,.16) + vec2(0.,patch*3.));
		vec3 sand = mix(vec3(.80,.66,.42),vec3(.94,.83,.58),floor((ripple*.6+patch*.25+grain*.15)*6.)/6.);
		base = mix(base,sand,.93);
	} else if (kind == T_SWAMP) {
		vec3 bog = mix(vec3(.21,.28,.17),vec3(.33,.38,.21),floor((patch*.5+grain*.5)*4.)/4.);
		float pool = smoothstep(.58,.62,detail*.7+noise_at(w*vec2(.04,.08))*.5);
		base = mix(bog,vec3(.16,.27,.30)+.05*grain,pool);
		if (grain > .93 && pool < .5) { base = vec3(.45,.50,.24); }
	}
	if (outcrop > .01) {
		float face = clamp(.54-incline.y*.3+patch*.12,0.,1.);
		float course = noise_at(w * vec2(.021,.071) + vec2(.043,-.044)*h);
		float stone = smoothstep(.18,.55,outcrop*.39+course*.36+detail*.18-.05);
		vec3 bed = shingle(w + vec2(0.,-.56*h),face,grain,detail,patch,normal.xy);
		vec3 heath = base * vec3(1.11,1.01,1.17);
		if (landscape != SAVANNA) {
			float cap = smoothstep(tree_line+18.2,tree_line+28.7,strata+course*6.3+snow*22.4);
			vec3 frost = mix(vec3(.64,.74,.84),vec3(.99,.97,.86),floor(5.*course)*.18+grain*.14);
			bed = mix(bed,frost,cap);
		}
		base = mix(base,mix(heath,bed,stone),outcrop);
		if (kind == T_SNOW) {
			base = mix(vec3(.70,.79,.88),vec3(.98,.97,.93),floor((course*.6+grain*.25+patch*.15)*5.)/5.);
		} else if (kind == T_LAVA) {
			float flow = noise_at(w * vec2(.035,.07) + vec2(elapsed*.02,0.));
			float glow = smoothstep(.5,.75,flow*.7+detail*.3);
			base = mix(vec3(.17,.09,.08)+.06*grain,mix(vec3(.86,.25,.06),vec3(1.,.72,.24),grain),glow);
		}
	}
	float soil = smoothstep(.04,.91,till+.28*(patch-.5)+.09*(grain-.5));
	if (till > 0.) {
		vec3 loam = mix(vec3(.40,.242,.112),vec3(.855,.653,.342),floor((patch*.45+detail*.31+grain*.24)*9.)/9.);
		if (landscape==SAVANNA) { loam*=vec3(1.06,.87,.81); }
		base = mix(base,loam,soil*(1.-snow*.8));
	}
	base = trackway(base,grain,detail,patch);
	float tone = floor((light+.04*(grain-.5))*25.+.5)/25.;
	base *= vec3(1.)+min(tone,0.)*vec3(.74,.67,.40);
	base += max(tone,0.)*vec3(.42,.34,.15);
	return base;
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
}

void fragment() {
	vec2 w = floor(world);
	vec2 p = ground_of(w);
	float elevation = height_at(p);
	float detail = noise_at(w * vec2(.076,.124));
	float slope = noise_at(w * vec2(.021,.038));
	float grain = rand_at(w);
	float shore = elevation + .17*(slope-.5) + .055*(detail-.5);
	float apron = smoothstep(2.6,7.8,distance(p,vec2(4.0,0.0)));
	vec3 pigment;
	if (shore >= 0.0) {
		// One pixel east and south on the unprojected coast. Inland
		// grass never uses this direction.
		vec2 facing = vec2(0.);
		if (shore < 1.) {
			vec2 grad = vec2(height_at(p+vec2(1.,0.)/64.),height_at(p+vec2(0.,2.)/64.))-elevation;
			facing = grad/max(.002,length(grad));
		}
		pigment = bank(w,shore,grain,detail,slope,facing,apron);
		// Preserve the terrace without exposing the diagonal of every
		// underlying triangle through the compacted soil.
		float cut = smoothstep(.04,.54,earth.g);
		vec2 incline = mix(hillside,face_slope(UV),.085+cut*(.13+.10*detail));
		incline=vec2(dot(incline,bearing.wz*vec2(1.,-1.)),dot(incline,bearing.yx*vec2(-1.,1.)));
		vec2 fray = (vec2(noise_at(w*.11),noise_at(w*.11+vec2(17.,5.)))-.5)*9.;
		pigment = highland(pigment,w,incline,detail,grain,slope,terrain_at(w+fray));
	} else {
		pigment = sea(w,shore,grain,detail,apron);
	}
	float cloud = noise_at(w * vec2(0.0033, 0.006) + vec2(elapsed*0.026, elapsed*0.012));
	pigment *= 1.0 - 0.125 * smoothstep(0.63, 0.93, cloud);
	pigment *= vec3(1.0 - 0.12 * shower, 1.0 - 0.055 * shower, 1.0);
	COLOR = vec4(pigment * tint.rgb, 1.0);
}
