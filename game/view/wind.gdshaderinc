// The gusts of breeze.gd for everything that is drawn on the graphics
// chip. breeze.gd is the only place that sets these values.
uniform vec4 forces;      // strength of four gusts in a row
uniform float since;      // seconds since the first of them left the Hall
uniform vec3 pace = vec3(26.,5.5,260.);     // EVERY, LASTS, SPEED
uniform vec2 towards = vec2(.91,.41);       // on the map

// The time of the wind at a place on the map: a gust travels downwind.
float wind_clock(vec2 w) { return since-dot(w,towards)/pace.z; }

// How hard it blows, 0 between two gusts.
float gust(float clock) {
	int n = int(floor(clock/pace.x));
	if (n < 0 || n > 3) { return 0.; }
	float age = clock-float(n)*pace.x;
	if (age >= pace.y) { return 0.; }
	float swell = sin(PI*age/pace.y);
	return forces[n]*swell*swell;
}

// How far the gusts have carried something since the first of them.
float blown(float clock) {
	int n = clamp(int(floor(clock/pace.x)),0,3);
	float far = 0.;
	for (int i = 0; i < n; i++) { far += forces[i]*pace.y*.5; }
	float age = clamp(clock-float(n)*pace.x,0.,pace.y);
	return far+forces[n]*(age*.5-pace.y*sin(TAU*age/pace.y)/(4.*PI));
}

// Three even random numbers from three whole ones (Jarzynski, Olano:
// Hash Functions for GPU Rendering, 2020: pcg3d).
vec3 dice(int a, int b, int c) {
	uvec3 v = uvec3(ivec3(a,b,c))*1664525u+1013904223u;
	v.x += v.y*v.z; v.y += v.z*v.x; v.z += v.x*v.y;
	v ^= v >> uvec3(16u);
	v.x += v.y*v.z; v.y += v.z*v.x; v.z += v.x*v.y;
	return vec3(v)*(1./4294967296.);
}
