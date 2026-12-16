extends Node2D

const G = preload("../core/grid.gd")
const Anchors = preload("../art/sockets.gd")
const Pen = preload("brush.gd")

var sim
var seconds := 0.0
var night := 0.0
var precipitation := 0.0
var area: Rect2

func _ready() -> void:
	var blend := CanvasItemMaterial.new()
	blend.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = blend

func update_time(model, t: float, bounds: Rect2) -> Color:
	sim = model
	seconds = t
	area = bounds
	var phase := fmod(seconds / 150.0,1.0)
	night = smoothstep(0.5,0.66,phase) * (1.0 - smoothstep(0.8,0.99,phase))
	var dusk := smoothstep(0.34,0.5,phase) * (1.0-smoothstep(0.51,0.66,phase))
	dusk += smoothstep(0.83,0.94,phase) * (1.0-smoothstep(0.94,1.0,phase))*0.6
	var wet_phase := fmod(seconds + sim.s.seed % 45,122.0)
	precipitation = smoothstep(100.0,104.0,wet_phase)*(1.0-smoothstep(118.0,122.0,wet_phase))
	queue_redraw()
	var color := Color.WHITE.lerp(Color("ffbe8b"),dusk)
	return color.lerp(Color("7b85ae"),night).lerp(Color("becfdf"),precipitation*0.47)

func pool(p: Vector2, width: float, energy: float) -> void:
	for i in range(1,7):
		var r := width * (7.0 - i)/6.0
		draw_circle(p,r,Color(1.0,0.59,0.17,energy*0.033*i))
	draw_rect(Rect2(p.round() - Vector2(1,2),Vector2(3,4)), Color(1.0,0.79,0.32,energy))

func _draw() -> void:
	if not sim:
		return
	if night > 0.03:
		var padded := area.grow(140)
		for cell in sim.s.sites:
			var p := G.pos(cell)
			var site: Dictionary = sim.s.sites[cell]
			if not site.ready or not padded.has_point(p):
				continue
			for offset in Anchors.WINDOWS.get(Pen.TYPES.find(site.kind),[]):
				pool(p+offset,9,night*0.58)
			if site.kind == "light":
				var origin := p + Vector2(0,-82)
				var a := seconds * 0.68
				for f in [0.09,0.16,0.21]:
					var u := Vector2.from_angle(a-f)*Vector2(234,117)
					var v := Vector2.from_angle(a+f)*Vector2(234,117)
					draw_colored_polygon(PackedVector2Array([origin,origin+u,origin+v]),Color(1.0,0.83,0.47,0.073*night))
				pool(origin,45,night)
		for r in sim.s.roads:
			if r % 4 == 2 and padded.has_point(G.pos(r)):
				pool(G.pos(r)+Vector2(0,-29),23,night*0.57)
		for i in 44:
			var p := Vector2(sin(i*42.1)*720.0,cos(i*17.24)*380.0)
			p += Vector2(sin(seconds*0.8+i)*10,cos(seconds+i*0.4)*7)
			draw_circle(p,1.2,Color(1.0,0.88,0.28,night*maxf(0.0,sin(seconds*1.52+i))))
	if precipitation > 0.01:
		var snow: bool = sim.season()==3
		var particles := 420 if snow else 800
		var velocity := Vector2(-60,280) if not snow else Vector2(-11,44)
		for i in particles:
			var p := Vector2(i*307.13,i*i*23.49) + velocity * (seconds*(0.78+fmod(i*1.42,0.51)))
			var pt := area.position + p.posmodv(area.size)
			if snow:
				draw_circle(pt+Vector2(5*sin(i+seconds),0),1.85,Color(0.92,0.99,1.0,0.52*precipitation))
			else:
				draw_line(pt,pt+Vector2(-1.5,7.0),Color(0.65,0.8,1.0,0.26*precipitation),1.0)
