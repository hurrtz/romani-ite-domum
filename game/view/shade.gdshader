shader_type canvas_item;
render_mode unshaded;
// All shadows are painted solid into one layer first, so that two that
// overlap are no darker than one. Only then does the layer take its tone.
uniform sampler2D layer:hint_screen_texture,repeat_disable,filter_nearest;
uniform vec4 tone=vec4(0.);
void fragment(){
	COLOR=vec4(tone.rgb,tone.a*step(.5,textureLod(layer,SCREEN_UV,0.).a));
}
