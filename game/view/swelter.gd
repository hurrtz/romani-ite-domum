extends MeshInstance2D

# The air over hot ground on a day of a heatwave. It trembles in slow bands
# that rise, a dot at a time, and lies still where a bathhouse gives relief.
const G:=preload("../core/grid.gd")
const Climate:=preload("../core/climate.gd")
const Breeze:=preload("breeze.gd")
var mask:=Image.create(G.SIDE,G.SIDE,false,Image.FORMAT_R8)
var relief:=ImageTexture.create_from_image(mask)
var shown:={}
var fresh:=true

func _init() -> void:
	material=ShaderMaterial.new()
	material.shader=preload("swelter.gdshader")
	material.set_shader_parameter("relief",relief)
	material.set_shader_parameter("side",float(G.SIDE))

# How hot it is: from the first morning to the last evening of the heatwave,
# and little at night.
static func heat(year:Vector3i,seconds:float,night:float) -> float:
	var day:float=Climate.Calendar.DAY
	var level:=0.
	for i in [-1,0,1]:level+=float(Climate.Calendar.air_at(year,seconds+i*day*.03)==Climate.Air.HOT)/3.
	return level*(1.-.75*night)

func refresh(town,ground,seconds:float,strength:float,cloud:Texture2D) -> void:
	visible=strength>.01
	if not visible:return
	if mesh!=ground.mesh:
		mesh=ground.mesh
		material.set_shader_parameter("height_map",ground.heights)
		material.set_shader_parameter("vapour",cloud)
		material.set_shader_parameter("towards",Breeze.TOWARDS)
	material.set_shader_parameter("elapsed",seconds)
	material.set_shader_parameter("strength",strength)
	if not fresh and is_same(shown,town.cosy):return
	fresh=false
	shown=town.cosy
	mask.fill(Color.BLACK)
	for cell in shown:mask.set_pixel(cell%G.SIDE,floori(float(cell)/G.SIDE),Color.WHITE)
	relief.update(mask)
