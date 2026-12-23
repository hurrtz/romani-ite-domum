shader_type canvas_item;
render_mode unshaded;
// A corner of a building stands at VERTEX on the ground, UV.x above it.
uniform vec2 reach=vec2(0.);
void vertex(){
	VERTEX+=UV.x*reach;
}
void fragment(){
	COLOR=vec4(1.);
}
