// Three increasing street edges per point, in lattice order. Measure
// on the ground, where all six edges have the same length, before the
// projection squashes the far side.
uniform sampler2D streets : filter_nearest, repeat_disable;
// Where the way to a building ends: its doorstep, seen from the middle of
// its plot, in lattice steps. The road leads there and not to the middle.
uniform sampler2D sills : filter_nearest, repeat_disable;

vec2 flat_of(vec2 v) { return vec2(v.x-.5*v.y,.8660254*v.y); }

void nearer(inout vec4 hit, vec2 p, vec2 q, vec2 step_by, int edge, ivec2 node) {
	if ((edge & 1) != 0) {
		vec2 from = (edge&16)!=0 ? texelFetch(sills,node,0).rg : vec2(0.);
		vec2 to = step_by+((edge&32)!=0 ? texelFetch(sills,node+ivec2(step_by),0).rg : vec2(0.));
		p = flat_of(p);
		q = flat_of(q-from);
		step_by = flat_of(to-from);
		float t = clamp(dot(q,step_by)/dot(step_by,step_by),0.,1.);
		vec2 rest = q - step_by*t;
		float dist = dot(rest,rest);
		if (dist < hit.x) {
			bool paved = (edge & (t<.5 ? 2 : 4))!=0;
			bool busy = (edge & 8)!=0;
			float material = paved ? (busy ? 3. : 2.) : (busy ? 1. : .5);
			vec2 axis = normalize(step_by);
			hit = vec4(dist,dot(q,vec2(-axis.y,axis.x)),dot(p,axis),material);
		}
	}
}

// The two faces of one chart square share the x+y edge.
vec4 street_at(vec2 p) {
	ivec2 cell=ivec2(floor(p)) + textureSize(streets,0)/2;
	ivec4 a=ivec4(round(texelFetch(streets,cell,0)*255.));
	ivec4 b=ivec4(round(texelFetch(streets,cell+ivec2(1,0),0)*255.));
	ivec4 c=ivec4(round(texelFetch(streets,cell+ivec2(0,1),0)*255.));
	ivec2 far=ivec2(round(texelFetch(streets,cell+ivec2(1,1),0).rg*255.));
	int d=far.x;
	vec4 hit = vec4(1.,0.,0.,0.);
	if ((a.x|a.y|a.z|b.x|b.y|c.x|d)==0) {return hit;}
	vec2 q=fract(p);
	vec2 x=vec2(1.,0.);
	vec2 y=vec2(0.,1.);
	nearer(hit,p,q,x,a.x,cell);
	nearer(hit,p,q,y,a.y,cell);
	nearer(hit,p,q,x+y,a.z,cell);
	nearer(hit,p,q-x,y,b.y,cell+ivec2(1,0));
	nearer(hit,p,q-y,x,c.x,cell+ivec2(0,1));
	// Round the end of a street entering from just outside this cell.
	// The nearest corner on the ground: the cell is a rhombus whose short
	// diagonal joins its first and last corner.
	vec2 corner = vec2(0.);
	float closest = dot(flat_of(q),flat_of(q));
	for (int k = 1; k < 4; k++) {
		vec2 option = vec2(float(k&1),float(k>>1));
		vec2 off = flat_of(q-option);
		float span = dot(off,off);
		if (span < closest) { closest = span; corner = option; }
	}
	int flag = corner.y<.5 ? (corner.x<.5 ? a.x : b.x) : (corner.x<.5 ? c.x : d);
	if ((flag&64)!=0) {
		vec2 end = q-corner;
		vec2 reach = flat_of(end);
		float dist = dot(reach,reach);
		// A diagonal extends either side of the square at a joint.
		// Include its continuation to avoid a pinch in a straight road.
		if (dist<.11) {
			ivec2 node = cell+ivec2(corner);
			ivec4 hub=ivec4(round(texelFetch(streets,node,0)*255.));
			nearer(hit,p,end,x+y,hub.z,node);
			nearer(hit,p,end+x+y,x+y,int(round(texelFetch(streets,node-ivec2(1,1),0).b*255.)),node-ivec2(1,1));
		}
		if (dist<hit.x) {
			hit=vec4(dist,reach.x,reach.y,flag>=128 ? 2. : .5);
		}
	}
	hit.x=sqrt(hit.x);
	// The trodden or paved place around a flag, wide enough for its eight
	// goods and whoever comes to them (material 1.25: without wheel ruts).
	int place = corner.y<.5 ? (corner.x<.5 ? a.y : b.y) : (corner.x<.5 ? c.y : far.y);
	if ((place&64)!=0) {
		vec2 reach = flat_of(q-corner);
		float dist = length(reach)*.52;
		if (dist<hit.x || (hit.w<1. && dist<.2)) {
			hit=vec4(dist,reach.x,reach.y,flag>=128 ? 2. : 1.25);
		}
	}
	hit.xyz*=64.;
	return hit;
}

vec3 paving(vec2 pos, float d, float fortified, float grain, float detail, float patch) {
	float curb=fortified*step(9.7,d);
	// A running bond with the odd long sett, chipped arrises and
	// slightly different slab sizes on the two outside courses.
	vec2 cell=vec2(mix(8.5,10.6,curb),mix(6.61,4.5,curb));
	if (curb>.5) {pos.y=(d-11.95);}
	float row=floor(pos.y/cell.y+.5);
	pos.x+=mod(row,2.)*cell.x*.5+sin(row*17.4)*1.25;
	vec2 id=floor(pos/cell+.5);
	float mixin=rand_at(id+42.);
	vec2 rel=fract(pos/cell+.5)-.5;
	vec2 face=rel*cell;
	float chip=(grain-.5)*.8+(detail-.5)*1.1;
	vec2 rim=.5*cell-abs(face);
	float inset=min(min(rim.x,rim.y),.7*(rim.x+rim.y)-.67)+chip;
	vec3 mortar=mix(vec3(.31,.252,.203),vec3(.487,.444,.37),grain);
	vec3 slab=mix(vec3(.576,.553,.513),vec3(.82,.785,.698),floor(mixin*6.)*.2);
	slab+=vec3(.047,.031,.0)*patch;
	slab+=vec3(.067,.029,-.021)*step(.86,rand_at(id+29.));
	slab+=.079*(grain-.5)+.095*(detail-.5);
	slab=mix(slab,slab*vec3(1.25,1.074,.789),curb);
	float bevel = rim.x<rim.y ? -.71*sign(face.x) : -sign(face.y);
	slab+=vec3(.145,.13,.105)*bevel*(1.-smoothstep(.85,1.65,inset));
	return mix(mortar,slab,smoothstep(.21,.89,inset));
}
vec3 trackway(vec3 meadow, float grain, float detail, float patch) {
	vec2 w=floor(world*2.)*.5;
	vec2 plane=lattice_of(ground_of(w));
	vec4 trail=street_at(plane);
	if (trail.w==0. || trail.x>18.) {return meadow;}
	float grit=rand_at(w+vec2(273.,125.));
	float edge=trail.x+(patch-.5)*3.9+(detail-.5)*3.4+(grain-.5)*3.6;
	// A narrow trampled strip with alternating heel marks. Only
	// links in the road graph leave this imprint on the ground.
	if (trail.w<1.) {
		float scuff=1.-smoothstep(3.,7.8,edge);
		vec3 soil=mix(vec3(.48,.31,.16),vec3(.98,.77,.44),.36*patch+.64*detail);
		vec2 foot=vec2(trail.y-1.6*sign(mod(trail.z,16.)-8.),mod(trail.z,8.)-4.);
		float heel=1.-smoothstep(.85,1.55,length(foot*vec2(1.,.51)));
		soil=mix(soil,vec3(.29,.175,.1),.54*heel);
		soil*=1.-.24*shower;
		soil=mix(soil,vec3(.87,.86,.82),snow*.48);
		return mix(meadow,soil,scuff*(.54+.34*grit+.08*heel));
	}
	float rut=abs(trail.x-5.8+(patch-.5)*2.8+(detail-.5)*.8);
	vec3 dirt=mix(vec3(.604,.357,.182),vec3(.959,.781,.456),
		floor((.35*patch+.39*detail+.26*grain)*8.)/8.);
	dirt+=.051*(grain-.5);
	if (trail.w==1.25) {rut=9.;}
	dirt-=vec3(.105,.099,.063)*(1.-smoothstep(.0,1.52,rut));
	dirt+=vec3(.094,.085,.061)*(1.-smoothstep(.1,1.,abs(rut-1.6)));
	dirt=mix(dirt,vec3(.48,.379,.156),smoothstep(8.,13.,edge)*.87);
	dirt*=1.-.235*shower;
	// Flecks of pale crushed stone and dark pebbles. The track is
	// trampled in the middle even through a winter snow.
	float pebble=step(.954-.052*smoothstep(7.,10.,trail.x),grit);
	dirt=mix(dirt,grain>.44 ? vec3(.99,.835,.556) : vec3(.409,.287,.188),pebble*.72);
	float coverage=1.-smoothstep(10.,15.4,edge);
	vec3 colour=dirt;
	if (trail.w>=2.) {
		float strong=step(2.5,trail.w);
		float joint=1.-smoothstep(10.24+2.9*strong,11.8+2.9*strong,trail.x+grain*.72);
		vec3 rock=paving(trail.zy,trail.x,strong,grain,detail,patch);
		colour=mix(dirt,rock,joint);
		coverage=max(coverage,joint);
	}
	float powder=snow*smoothstep(7.,14.,edge+2.*grit+2.*patch);
	colour=mix(colour,vec3(.79,.84,.83)+.115*detail,powder*.9);
	return mix(meadow,colour,coverage);
}
