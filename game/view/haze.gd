extends MeshInstance2D

# The fog of an early morning. The lower sheet lies on the ground under
# everything that stands there; the upper one is thin and passes in front.
# Neither ever hides a flag, a building or a person.
const G:=preload("../core/grid.gd")
const Breeze:=preload("breeze.gd")
const LOWER:=.58
const UPPER:=.20

var above:=MeshInstance2D.new()
var town_state
var hollows:ImageTexture

# One picture of drifting vapour for the fog and for the veil over the
# undiscovered land. It repeats without a seam.
static func vapour() -> ImageTexture:
	var noise:=FastNoiseLite.new()
	noise.seed=1409
	noise.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency=.014
	noise.fractal_type=FastNoiseLite.FRACTAL_FBM
	noise.fractal_octaves=4
	noise.fractal_gain=.5
	return ImageTexture.create_from_image(noise.get_seamless_image(512,512,false,false,.25))

func _init() -> void:
	for sheet in [self,above]:
		sheet.material=ShaderMaterial.new()
		sheet.material.shader=preload("haze.gdshader")
	above.material.set_shader_parameter("raised",11.)
	material.set_shader_parameter("most",LOWER)
	above.material.set_shader_parameter("most",UPPER)

# Where fog lies: 1 at the water's edge and in a hollow, 0 on a hill.
static func survey(s:Dictionary) -> ImageTexture:
	var ground:=Image.create(G.SIDE,G.SIDE,false,Image.FORMAT_RGF)
	for cell in s.land:
		ground.set_pixel(cell%G.SIDE,floori(cell/float(G.SIDE)),Color(1.,s.rise[cell],0.))
	var around:=blur(ground,17)
	var near:=blur(ground,34)
	var result:=Image.create(G.SIDE,G.SIDE,false,Image.FORMAT_R8)
	for y in G.SIDE:
		for x in G.SIDE:
			var here:=ground.get_pixel(x,y)
			var wide:=around.get_pixel(x,y)
			var close:=near.get_pixel(x,y)
			if wide.r<=0.:continue
			var shore:=clampf(5.2*close.r*(1.-close.r),0.,1.)
			if here.r<.5:shore=maxf(shore,.25)
			var hollow:=smoothstep(1.,14.,wide.g/maxf(wide.r,.2)-here.g)*here.r
			var hill:=smoothstep(9.,34.,here.g)
			result.set_pixel(x,y,Color(clampf(maxf(shore*(1.-hill),hollow*.9),0.,1.),0.,0.))
	return ImageTexture.create_from_image(result)

static func blur(picture:Image,size:int) -> Image:
	var small:Image=picture.duplicate()
	small.resize(size*2,size*2,Image.INTERPOLATE_BILINEAR)
	small.resize(size,size,Image.INTERPOLATE_BILINEAR)
	small.resize(G.SIDE,G.SIDE,Image.INTERPOLATE_CUBIC)
	return small

func refresh(town,ground,seconds:float,thick:float,light:Color,bearing:Vector4,cloud:Texture2D) -> void:
	visible=thick>.01
	above.visible=visible
	if not visible:return
	var fresh:=not is_same(town_state,town.s)
	if fresh:
		town_state=town.s
		hollows=survey(town.s)
	for sheet in [self,above]:
		if sheet.mesh!=ground.mesh or fresh:
			sheet.mesh=ground.mesh
			sheet.material.set_shader_parameter("height_map",ground.heights)
			sheet.material.set_shader_parameter("hollows",hollows)
			sheet.material.set_shader_parameter("vapour",cloud)
			sheet.material.set_shader_parameter("side",float(G.SIDE))
			sheet.material.set_shader_parameter("towards",Breeze.TOWARDS)
		sheet.material.set_shader_parameter("bearing",bearing)
		sheet.material.set_shader_parameter("elapsed",seconds)
		sheet.material.set_shader_parameter("thick",thick)
		sheet.material.set_shader_parameter("light",Vector3(light.r,light.g,light.b))
