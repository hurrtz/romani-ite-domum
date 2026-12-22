extends Node2D

const Lens=preload("lens.gd")

const Relief=preload("../core/relief.gd")
const G = preload("../core/grid.gd")
const Calendar = preload("../core/calendar.gd")
const Visits = preload("visits.gd")
const Gateway = preload("gateway.gd")
const Anchors = preload("../art/sockets.gd")
const Pen = preload("brush.gd")

var sim
var seconds := 0.0
var night := 0.0
var precipitation := 0.0
var area: Rect2
var sight := Rect2()
var field_mask := Rect2()
var bloom := GradientTexture2D.new()
var halo := GradientTexture2D.new()

func _ready() -> void:
	var blend := CanvasItemMaterial.new()
	blend.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = blend
	soften(bloom,Color(1.0,0.59,0.17))
	soften(halo,Color(0.25,0.72,1.0))

func soften(light: GradientTexture2D, tone: Color) -> void:
	light.gradient = Gradient.new()
	light.gradient.offsets = PackedFloat32Array([0.0,0.17,0.34,0.50,0.67,0.83,1.0])
	var levels := PackedColorArray()
	for intensity in [0.76,0.57,0.36,0.22,0.12,0.05,0.0]:
		levels.append(Color(tone,intensity))
	light.gradient.colors = levels
	light.fill = GradientTexture2D.FILL_RADIAL
	light.fill_from = Vector2(0.5,0.5)
	light.fill_to = Vector2(1.0,0.5)

func update_time(model, t: float, bounds: Rect2) -> Color:
	sim = model
	seconds = t
	area = bounds
	var phase := fmod(seconds / Calendar.DAY,1.0)
	night = smoothstep(0.5,0.66,phase) * (1.0 - smoothstep(0.8,0.99,phase))
	var dusk := smoothstep(0.34,0.5,phase) * (1.0-smoothstep(0.51,0.66,phase))
	dusk += smoothstep(0.83,0.94,phase) * (1.0-smoothstep(0.94,1.0,phase))*0.6
	var wet_phase := fmod(seconds + sim.s.seed % 45,122.0)
	precipitation = smoothstep(100.0,104.0,wet_phase)*(1.0-smoothstep(118.0,122.0,wet_phase))
	queue_redraw()
	var color := Color.WHITE.lerp(Color("ffbe8b"),dusk)
	return color.lerp(Color("7b85ae"),night).lerp(Color("becfdf"),precipitation*0.47)

func glow(p: Vector2, width: float, energy: float, light := bloom) -> void:
	var radius := Vector2(width,width)
	draw_texture_rect(light,Rect2(p-radius,2.0*radius),false,Color(Color.WHITE,energy))

# The open gate shines by day too, and far into the night.
func gateway() -> void:
	var cell: int = Gateway.Gate.at(sim.s)
	if cell<0 or not sim.charted(cell) or not area.grow(220).has_point(Lens.pos(cell)):return
	var power: float = Gateway.light(sim.s)
	var breath := .9+.1*sin(Gateway.moment()*2.1)
	var p := Lens.ground(sim.s,cell)
	glow(p+Gateway.HEART,80,(power*(.3+.5*night)+(1.-power)*.1*night)*breath,halo)
	glow(p+Vector2(0,6),118,power*(.1+.3*night)*breath,halo)

# A concealed landing has no night lights. Once found, the windows follow
# the host architecture and the standards double as lamps at the gate.
func neighbours(padded: Rect2) -> void:
	for cell in sim.s.landmarks:
		var e: Dictionary = sim.s.landmarks[cell]
		var p := Lens.pos(cell)
		if e.found<0 or e.id<Visits.Atlas.CULTURE or not padded.has_point(p):
			continue
		if Visits.screened(p,sight):
			continue
		p=Lens.ground(sim.s,cell)
		var meeting: bool = sim.s.mission.get("cell")==cell and sim.s.mission.stage=="meet"
		for offset in Anchors.WINDOWS.get(Pen.key(e.id-Visits.Atlas.CULTURE,"outpost"),[]):
			if offset.y < -10 and (offset.x<34 or offset.y < -16):
				glow(p+offset,14,night*.42)
			else:
				glow(p+offset,13,night*.28)
		glow(p+Visits.MAST[e.id-Visits.Atlas.CULTURE]-Vector2(0,34),19,night*.6)
		if meeting:
			for side in [-1,1]:
				glow(p+Vector2(side*43,9),76,night*.29)


func _draw() -> void:
	if not sim:
		return
	gateway()
	if night > 0.03:
		var padded := area.grow(220)
		for cell in sim.s.sites:
			var p := Lens.pos(cell)
			var site: Dictionary = sim.s.sites[cell]
			if site.has("ruined") or not site.ready or not padded.has_point(p) or field_mask.has_point(p):
				continue
			p=Lens.ground(sim.s,cell)
			var face:=Pen.profile(sim.s.culture,Lens.side(site.facing))
			var sign_xy:=Pen.direction(sim.s.culture,site.kind,Lens.side(site.facing))
			for offset in Anchors.WINDOWS.get(Pen.key(face,site.kind),[]):
				glow(p+offset*sign_xy,14,night*.39)
			if site.kind == "light":
				var origin := p + Pen.beacon(sim.s.culture,Lens.side(site.facing))
				var a := seconds * 0.68
				for f in [0.09,0.16,0.21]:
					var u := Vector2.from_angle(a-f)*Vector2(234,117)
					var v := Vector2.from_angle(a+f)*Vector2(234,117)
					draw_colored_polygon(PackedVector2Array([origin,origin+u,origin+v]),Color(1.0,0.83,0.47,0.073*night))
				glow(origin,45,night)
		neighbours(padded)
		if sight.has_area():
			glow(Lens.lift(sim.s,sight.get_center()),maxf(64,sight.size.x*.85),night*.29)
		for r in sim.sections.flags:
			if r%4==2 and padded.has_point(Lens.pos(r)):
				glow(Lens.ground(sim.s,r)+Pen.SCONCE,22,night*.46)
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
