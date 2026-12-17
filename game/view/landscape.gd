extends Node2D

const Paths = preload("roads.gd")
const Calendar = preload("../core/calendar.gd")
const Life = preload("life.gd")
const Weather = preload("weather.gd")
const Terrain = preload("land.gdshader")

var ground := ColorRect.new()
var roads := Paths.new()
var life := Life.new()
var weather := Weather.new()
var surface := ShaderMaterial.new()

func _ready() -> void:
	surface.shader = Terrain
	ground.size = Vector2(9216, 5120)
	ground.position = -ground.size / 2
	ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground.material = surface
	add_child(ground)
	add_child(roads)
	add_child(life)
	add_child(weather)

static func snow_cover(seconds: float) -> float:
	var day := fmod(seconds/Calendar.DAY,8.0)
	return smoothstep(6.0,6.21,day)*(1.0-smoothstep(7.78,8.0,day))

func render(town, center: Vector2, zoom: float, size: Vector2, fraction: float) -> void:
	scale = Vector2.ONE * zoom
	position = (size / 2 - center * zoom).round()
	var seconds: float = (town.s.tick + fraction) * town.STEP
	surface.set_shader_parameter("elapsed", seconds)
	surface.set_shader_parameter("island_seed", float(town.s.seed))
	surface.set_shader_parameter("island_radius", town.Options.RADII[town.s.options["size"]])
	surface.set_shader_parameter("year", float(town.season()))
	life.frost = snow_cover(seconds)
	surface.set_shader_parameter("snow",life.frost)
	var bounds := Rect2(center - size / zoom / 2, size / zoom)
	var light := weather.update_time(town, seconds, bounds)
	surface.set_shader_parameter("tint",light)
	surface.set_shader_parameter("shower",weather.precipitation)
	roads.modulate = light
	life.modulate = light
	life.night = weather.night
	roads.refresh(town)
	life.refresh(town, bounds, fraction)
	weather.sight = life.sight
	weather.field_mask = life.field_mask
