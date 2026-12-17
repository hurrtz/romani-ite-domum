shader_type canvas_item;
render_mode unshaded;

uniform float island_seed;
uniform float island_radius = 13.9;
uniform int landscape = 0;
uniform int part_count = 0;
uniform vec4 profile[8];
uniform float year;
uniform float snow;
uniform float shower;
uniform float elapsed;
uniform vec4 tint : source_color;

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

// Match Shores.shape in grid space. The signs distinguish capes and bays.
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
	vec2 v = p + vec2(1.7, 1.8);
	float angle = atan(v.y, v.x);
	float r = island_radius + 1.15 * sin(5.0 * angle + a) + 0.73 * cos(8.0 * angle - a);
	r += 0.45 * sin(p.x * 1.25 - p.y * 0.62 + a) + 0.35 * sin(p.y * 1.65 + a);
	float inlet = length(p - vec2(10.3, 0.55)) - 5.38;
	float reef = 0.24 * sin(p.y * 1.3 + a) * smoothstep(0.0, 4.0, abs(p.y));
	float level = r - length(v);
	if (part_count > 0) { level = mainland(p, level); }
	level = min(level, inlet + reef);
	if (island_radius > 15.0 || part_count > 0) {
		float rim = 17.76 - max(abs(p.x), abs(p.y));
		float roll = max(0.0, 1.6 - abs(level - rim));
		level = min(level, rim) - roll * roll / 6.4;
		if (p.x > 10.3) {
			level = min(level, abs(p.y - .55) - 3.5 + reef);
		}
	}
	return level;
}

vec3 meadow(vec2 w, float shore, float grain, float detail, float slope) {
	float patch = noise_at(w * vec2(0.008, 0.014)) * 0.56 + slope * 0.32;
	patch += (detail - 0.5) * 0.16 + grain * 0.14;
	patch = floor(patch * 16.0) / 16.0;
	vec3 grass = mix(vec3(0.155, 0.391, 0.222), vec3(0.641, 0.771, 0.264), patch);
	grass += vec3(0.093, 0.039, -0.02) * smoothstep(0.58, 0.83, patch);
	if (year == 1.0) { grass += vec3(0.064, 0.012, -0.033); }
	if (year == 2.0) { grass += vec3(0.215, 0.018, -0.015); }
	if (year == 3.0) {
		float frost = noise_at(w * vec2(0.012,0.023))*0.73 + noise_at(w*0.066)*0.27;
		frost += grain * 0.13 - (1.0-snow)*0.6;
		grass *= mix(vec3(1.0), vec3(0.88, 0.89, 1.22), snow);
		vec3 ice = mix(vec3(0.648,0.753,0.81),vec3(0.98, 0.986, 0.894),floor(detail*4.0)*0.15+grain*0.39+0.14);
		grass = mix(grass,ice,smoothstep(0.314,0.568,frost));
	}
	float blade = rand_at(floor(w / vec2(3.0, 1.0)));
	if (blade > 0.97) { grass += vec3(0.09, 0.085, 0.02); }
	if (blade < 0.025) { grass -= vec3(0.074, 0.065, 0.0); }
	vec3 sand = mix(vec3(0.83, 0.624, 0.329), vec3(1.0, 0.88, 0.569), detail * 0.7 + grain * 0.3);
	if (shore < 0.11) { sand *= vec3(0.91, 0.92, 0.93); }
	if (shore + (detail - 0.52) * 0.25 + 0.07 * grain < 0.46) { return sand; }
	if (shore < 0.64) { grass = mix(grass, vec3(0.84, 0.77, 0.34), 0.36); }
	return grass;
}

vec3 sea(vec2 w, float shore, float grain, float detail) {
	float swell = noise_at(w * vec2(0.026, 0.074) + vec2(elapsed * 0.13, 0.0));
	float d = -shore + (detail - 0.5) * 0.18 + (swell - 0.5) * 0.2;
	vec3 shallow = vec3(0.25, 0.79, 0.755);
	vec3 mid = vec3(0.047, 0.56, 0.659);
	vec3 deep = vec3(0.045, 0.293, 0.456);
	vec3 blue = mix(shallow, mid, smoothstep(0.15, 2.2, d));
	blue = mix(blue, deep, smoothstep(1.6, 6.8, d));
	blue += vec3(0.035, 0.07, 0.07) * (floor(swell * 6.0) / 6.0 - 0.5);
	float wave = sin(12.0 * shore + elapsed * 1.85 + detail * 2.0);
	if (d < 0.035 || (d < 0.9 && wave > 0.84 && swell > 0.37)) {
		blue = mix(blue, vec3(0.91, 0.994, 0.87), 0.65 + 0.31 * grain);
	}
	float glint = rand_at(floor(w * vec2(0.133, 0.7) + vec2(floor(elapsed * 3.0) * 0.161, 0.0)));
	if (glint > 0.975 && swell > 0.62) { blue += vec3(0.35, 0.35, 0.30); }
	return blue;
}

void fragment() {
	vec2 w = floor((UV - vec2(0.5)) * vec2(9216.0, 5120.0));
	vec2 p = vec2(w.x / 128.0 + w.y / 64.0, w.y / 64.0 - w.x / 128.0);
	float detail = noise_at(w * vec2(0.076, 0.124));
	float slope = noise_at(w * vec2(0.021, 0.038));
	float grain = rand_at(w);
	float shore = height_at(p) + 0.17 * (slope - 0.5) + 0.055 * (detail - 0.5);
	vec3 pigment;
	if (shore >= 0.0) {
		pigment = meadow(w, shore, grain, detail, slope);
	} else {
		pigment = sea(w, shore, grain, detail);
	}
	float cloud = noise_at(w * vec2(0.0033, 0.006) + vec2(elapsed*0.026, elapsed*0.012));
	pigment *= 1.0 - 0.125 * smoothstep(0.63, 0.93, cloud);
	pigment *= vec3(1.0 - 0.12 * shower, 1.0 - 0.055 * shower, 1.0);
	COLOR = vec4(pigment * tint.rgb, 1.0);
}
