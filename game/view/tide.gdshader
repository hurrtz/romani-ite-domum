shader_type canvas_item;
render_mode unshaded;
uniform float seconds;

void fragment() {
	vec2 pixel = floor(UV/TEXTURE_PIXEL_SIZE);
	vec2 uv = UV;
	float shimmer = 0.0;
	if (pixel.y > 249.0) {
		float depth = clamp((pixel.y-249.0)/130.0,0.0,1.0);
		float phase = pixel.y*4.74 + pixel.x*.042;
		float wave = sin(phase+seconds*1.52) + cos(pixel.y*2.18-seconds*1.84+pixel.x*.018);
		float crest = sin(pixel.y*.93+seconds*1.6)+sin(pixel.x*.02+seconds*1.6+pixel.y*1.47);
		uv.x += round(wave*(.56+depth*1.84))*TEXTURE_PIXEL_SIZE.x;
		uv.y += round(crest*(.18+depth*.39))*TEXTURE_PIXEL_SIZE.y;
		uv = clamp(uv,2.0*TEXTURE_PIXEL_SIZE,vec2(1.0)-2.0*TEXTURE_PIXEL_SIZE);
		float ray = clamp(1.0-abs(pixel.x-612.0)/115.0,0.0,1.0);
		shimmer = max(0.0,wave+crest-2.6)*(.07+ray*.39);
	}
	vec4 water = texture(TEXTURE,uv);
	COLOR = vec4(water.rgb+vec3(1.0,.82,.39)*shimmer, water.a);
}
