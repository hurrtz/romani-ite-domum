extends Node2D

const Lens=preload("lens.gd")

const Relief=preload("../core/relief.gd")
const Shores = preload("../core/shores.gd")
const Paths = preload("roads.gd")
const Calendar = preload("../core/calendar.gd")
const Life = preload("life.gd")
const Weather = preload("weather.gd")
const Shade = preload("shade.gd")
const Haze = preload("haze.gd")
const Breeze = preload("breeze.gd")
const Terrain = preload("land.gdshader")

var ground:=preload("terrain_mesh.gd").new()
var mist:=preload("mist.gd").new()
var roads := Paths.new()
var shade := Shade.new()
var life := Life.new()
var weather := Weather.new()
var haze := Haze.new()
var swelter:=preload("swelter.gd").new()
var vapour := Haze.vapour()
var surface := ShaderMaterial.new()
var last_turn:=-1
const BEARINGS:=[Vector4(1,0,0,1),Vector4(0,-2,.5,0),Vector4(-1,0,0,-1),Vector4(0,2,-.5,0)]
var chart := Vector3i(-1,-1,-1)

func _ready() -> void:
	surface.shader = Terrain
	surface.set_shader_parameter("cloth",preload("../art/ground.png"))
	ground.material = surface
	add_child(ground)
	add_child(roads)
	add_child(shade)
	add_child(weather.litter.dust)
	add_child(haze)
	life.shade=shade
	add_child(life)
	add_child(haze.above)
	add_child(swelter)
	add_child(weather)
	mist.material.set_shader_parameter("vapour",vapour)
	add_child(mist)

# Snow settles within the first morning of the cold and melts in the last
# night. An island opened in winter is white from the start.
static func snow_cover(seconds: float, year := Calendar.ALIKE) -> float:
	var turn := Calendar.turn(year,seconds)
	var spell := fmod(turn,Calendar.SPELLS)
	var first: float = Calendar.COLD_FROM[year.x] if year.x>=0 else 6.
	var settled := 1. if turn<Calendar.SPELLS and year.y>=first else smoothstep(first,first+.21,spell)
	return settled*(1.0-smoothstep(7.78,8.0,spell))

func render(town, center: Vector2, zoom: float, size: Vector2, fraction: float) -> void:
	scale = Vector2.ONE * zoom
	position = (size / 2 - Lens.lift(town.s,center) * zoom).round()
	var seconds: float = (town.s.tick + fraction) * town.STEP
	ground.refresh(town.s)
	if last_turn!=Lens.turn:
		last_turn=Lens.turn
		surface.set_shader_parameter("bearing",BEARINGS[last_turn])
		mist.material.set_shader_parameter("bearing",BEARINGS[last_turn])
		swelter.material.set_shader_parameter("bearing",BEARINGS[last_turn])
		ground.version+=1
	surface.set_shader_parameter("elapsed", seconds)
	var key:=Vector3i(town.s.seed,town.Options.chart(town.s),town.s.options.get("landscape",0))
	if chart!=key:
		chart=key
		var shape:=Shores.profile(key.x,town.s.options)
		surface.set_shader_parameter("island_seed",float(key.x))
		surface.set_shader_parameter("extent",town.Options.scale_of(town.s))
		surface.set_shader_parameter("island_radius",town.Options.RADII[key.y])
		surface.set_shader_parameter("landscape",key.z)
		surface.set_shader_parameter("part_count",shape.size())
		shape.resize(Shores.LIMIT)
		surface.set_shader_parameter("profile",shape)
	surface.set_shader_parameter("year", float(town.season()))
	life.frost = snow_cover(seconds,weather.Climate.year(town.s))
	surface.set_shader_parameter("snow",life.frost)
	var bounds := Rect2(center - size / zoom / 2, size / zoom)
	var light := weather.update_time(town,seconds,Rect2(-position/scale,size/scale))
	surface.set_shader_parameter("tint",light)
	surface.set_shader_parameter("shower",weather.precipitation)
	surface.set_shader_parameter("rainfall",0. if weather.snowing else weather.precipitation*weather.plenty)
	surface.set_shader_parameter("moment",Calendar.cycle(town.s.seed,seconds).y)
	surface.set_shader_parameter("wet",weather.wet)
	Breeze.tell(surface,town.s.seed,seconds)
	roads.modulate = light
	life.modulate = light
	life.night = weather.night
	# Only towns that share their land have to know about each other.
	var others:=Paths.Livery.worn(town.s)
	if others:life.memory.refresh(town,roads)
	roads.refresh(town,surface,ground.version,life.memory if others else null)
	life.stones=roads.stones
	shade.refresh(seconds,weather.night,maxf(weather.precipitation,weather.fog*.6),weather.area,weather.Climate.year(town.s))
	surface.set_shader_parameter("sunfall",Vector3(shade.reach.x,shade.reach.y,shade.strength))
	life.refresh(town, bounds, fraction)
	weather.others=town.rivals if others else []
	weather.sight = life.sight
	weather.field_mask = life.field_mask
	weather.stir(ground,BEARINGS[Lens.turn],zoom,life.frost)
	haze.refresh(town,ground,seconds,weather.fog,light,BEARINGS[Lens.turn],vapour)
	swelter.refresh(town,ground,seconds,swelter.heat(weather.Climate.year(town.s),seconds,weather.night),vapour)
	mist.refresh(town,ground,seconds,weather.night,weather.precipitation)
