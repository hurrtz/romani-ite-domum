extends MultiMeshInstance2D

# Leaves in autumn, petals in spring, seeds in summer, loose snow in
# winter and dust on dry ground. A gust carries them; between gusts
# nothing flies.
const Breeze:=preload("breeze.gd")
const Lens:=preload("lens.gd")
const Showers:=preload("showers.gd")
const TILE:=Vector2(640,320)
const PIECES:=230
const WISPS:=90
const MOST:=160
# From where a leaf takes off to where it comes down, and hills.
const REACH:=420.

var covered:=Rect2i()
# Dust and loose snow stay on the ground, behind walls and people.
var dust:=MultiMeshInstance2D.new()

func _init() -> void:
	for sheet in [self,dust]:
		sheet.multimesh=Showers.tiles(WISPS if sheet==dust else PIECES,MOST)
		sheet.material=ShaderMaterial.new()
		sheet.material.shader=preload("litter.gdshader")
		sheet.material.set_shader_parameter("dusty",sheet==dust)

# Whether any place in the area feels a gust now, or has just felt one.
static func stirred(island:int,area:Rect2,seconds:float) -> bool:
	var near:=INF
	var far:=-INF
	for corner in [area.position,Vector2(area.end.x,area.position.y),area.end,Vector2(area.position.x,area.end.y)]:
		var delay:float=Lens.to_map(corner).dot(Breeze.TOWARDS)/Breeze.SPEED
		near=minf(near,delay)
		far=maxf(far,delay)
	var gust:=floori((seconds-near)/Breeze.EVERY)
	while gust*Breeze.EVERY+Breeze.LASTS+far+2.>seconds:
		if gust*Breeze.EVERY+near<=seconds and Breeze.strength(island,gust)>0.:return true
		gust-=1
	return false

func refresh(town,ground,seconds:float,area:Rect2,season:int,snow:float,wet:float,light:Color,bearing:Vector4) -> void:
	var wide:=area.grow(REACH)
	visible=stirred(town.s.seed,wide,seconds)
	dust.visible=visible
	if not visible:return
	var a:=Lens.to_map(wide.position)
	var b:=Lens.to_map(wide.end)
	var map:=Rect2(a,b-a).abs()
	Showers.cover(dust.multimesh,map,TILE,covered)
	covered=Showers.cover(multimesh,map,TILE,covered)
	for sheet in [self,dust]:
		RenderingServer.canvas_item_set_custom_rect(sheet.get_canvas_item(),true,area)
		var tell:ShaderMaterial=sheet.material
		Breeze.tell(tell,town.s.seed,seconds)
		tell.set_shader_parameter("bearing",bearing)
		tell.set_shader_parameter("height_map",ground.heights)
		tell.set_shader_parameter("ground_map",ground.kinds_map)
		tell.set_shader_parameter("lattice",Vector2(ground.water,2*ground.water+1))
		tell.set_shader_parameter("first",(floori(seconds/Breeze.EVERY)-1)&4095)
		tell.set_shader_parameter("season",season)
		tell.set_shader_parameter("landscape",town.s.options.get("landscape",0))
		tell.set_shader_parameter("snow",snow)
		tell.set_shader_parameter("wet",wet)
		tell.set_shader_parameter("light",Vector3(light.r,light.g,light.b))
