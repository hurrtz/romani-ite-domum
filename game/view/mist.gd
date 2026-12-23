extends MeshInstance2D

const G=preload("../core/grid.gd")
const Vision=preload("../core/vision.gd")
const Breeze=preload("breeze.gd")
var mask:=Image.create(G.SIDE,G.SIDE,false,Image.FORMAT_RG8)
var texture_map:=ImageTexture.create_from_image(mask)
var previous
var revision:=-1
var next_tick:=-1

func _init() -> void:
	material=ShaderMaterial.new()
	material.shader=preload("mist.gdshader")
	material.set_shader_parameter("chart",texture_map)
	material.set_shader_parameter("side",float(G.SIDE))
	material.set_shader_parameter("towards",Breeze.TOWARDS)
	z_index=2

func refresh(town,ground,seconds:float,night:float,rain:float) -> void:
	visible=not town.revealed
	if not visible:return
	if mesh!=ground.mesh:
		mesh=ground.mesh
		material.set_shader_parameter("height_map",ground.heights)
	material.set_shader_parameter("elapsed",seconds)
	material.set_shader_parameter("night",night)
	material.set_shader_parameter("rain",rain)
	var s:Dictionary=town.s
	if previous==town and revision==town.sight_revision and (next_tick<0 or s.tick<next_tick):return
	previous=town
	revision=town.sight_revision
	next_tick=-1
	mask.fill(Color.BLACK)
	for cell in s.sight:
		var light:=Vision.light(s,cell)
		if light>.38 and light<1. or s.sight[cell]==s.tick:next_tick=s.tick+1
		mask.set_pixel(cell%G.SIDE,floori(float(cell)/G.SIDE),Color(1.,light,0.))
	texture_map.update(mask)
