shader_type canvas_item;
render_mode unshaded;
// Pictures carry a faint patch of shade at the foot. It is no part of
// the figure and casts nothing.
void fragment(){
	if(COLOR.a<.8)discard;
	COLOR=vec4(1.);
}
