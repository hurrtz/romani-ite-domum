extends Node2D

const Lens=preload("lens.gd")

const Relief=preload("../core/relief.gd")
const G = preload("../core/grid.gd")
const Calendar = preload("../core/calendar.gd")
const Climate = preload("../core/climate.gd")
const Visits = preload("visits.gd")
const Display = preload("display.gd")
const Gateway = preload("gateway.gd")
const Anchors = preload("../art/sockets.gd")
const Pen = preload("brush.gd")
const Breeze = preload("breeze.gd")
const Showers = preload("showers.gd")
const Litter = preload("litter.gd")
const Watch = preload("watch.gd")

var sim
# The other towns on the same land.
var others := []
var seconds := 0.0
var night := 0.0
var precipitation := 0.0
# How much falls at the strongest moment of this shower, .55 to 1.
var plenty := 1.
var snowing := false
var wet := 0.0
var fog := 0.0
var light := Color.WHITE
var showers := Showers.new()
var litter := Litter.new()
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
	add_child(litter)
	add_child(showers)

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

# A few in spring, most in summer. Autumn and winter nights have none.
static func fireflies(season: int) -> int:
	return [18,44,0,0][season]

# Snow falls without the sound of rain.
static func pouring(town) -> bool:
	var now := Calendar.cycle(town.s.seed,float(town.s.tick)/Calendar.HZ)
	return town.raining() and not Calendar.frozen(town.s.seed,int(now.x),Climate.year(town.s))

# The ground is wet soon after the first drops and dries slowly.
static func wetness(island: int, seconds: float, year := Calendar.ALIKE) -> float:
	var now := Calendar.cycle(island,seconds)
	var number := int(now.x)
	if now.y>=Calendar.STARTS:
		return 0. if Calendar.frozen(island,number,year) or Calendar.dry(island,number,year) else smoothstep(Calendar.STARTS+1.,Calendar.STARTS+8.,now.y)
	if number<1 or Calendar.frozen(island,number-1,year) or Calendar.dry(island,number-1,year):return 0.
	return 1.-smoothstep(3.,34.,now.y)

# Fog rises before sunrise and is gone by the middle of the morning.
# Autumn mornings are nearly always foggy, summer mornings seldom.
static func morning_fog(island: int, seconds: float, year := Calendar.ALIKE) -> float:
	var turn := seconds/Calendar.DAY+.5
	var day := floori(turn)
	if day<1 or Calendar.air_at(year,day*Calendar.DAY)==Calendar.Air.HOT:return 0.
	var phase := turn-day-.5
	var n := hash(Vector3i(island,day,29))&255
	var odds: int = [150,80,230,120][Calendar.season_at(day*Calendar.DAY,year)]
	if n>=odds:return 0.
	return lerpf(1.,.62,float(n)/odds)*smoothstep(-.19,-.05,phase)*(1.-smoothstep(.015,.105,phase))

func update_time(model, t: float, bounds: Rect2) -> Color:
	sim = model
	seconds = t
	area = bounds
	var phase := fmod(seconds / Calendar.DAY,1.0)
	night = smoothstep(0.5,0.66,phase) * (1.0 - smoothstep(0.8,0.99,phase))
	var dusk := smoothstep(0.34,0.5,phase) * (1.0-smoothstep(0.51,0.66,phase))
	dusk += smoothstep(0.83,0.94,phase) * (1.0-smoothstep(0.94,1.0,phase))*0.6
	var island: int = sim.s.seed
	var shower := Calendar.cycle(island,seconds)
	var year := Climate.year(sim.s)
	precipitation = Calendar.downfall(island,seconds,year)
	plenty = Calendar.abundance(island,int(shower.x))
	snowing = Calendar.frozen(island,int(shower.x),year)
	wet = wetness(island,seconds,year)
	fog = morning_fog(island,seconds,year)*(1.-.8*precipitation)
	queue_redraw()
	var color := Color.WHITE.lerp(Color("ffbe8b"),dusk)
	light = color.lerp(Color("7b85ae"),night).lerp(Color("becfdf"),precipitation*0.47)
	return light

# All that moves through the air, after the light of this moment is known.
func stir(ground, bearing: Vector4, zoom: float, snow: float) -> void:
	var shower := Calendar.cycle(sim.s.seed,seconds)
	showers.refresh(sim,seconds,area,precipitation*plenty,shower,snowing,light,bearing,zoom)
	litter.refresh(sim,ground,seconds,area,sim.season(),snow,wet,light,bearing)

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

# The lantern and the festival glass beside the Hall.
func treasures() -> void:
	for lamp in Display.lights(sim.s):
		if area.grow(60).has_point(lamp[0]):glow(Lens.lift(sim.s,lamp[0]),24,(.08+lamp[1]*night)*(.94+.06*sin(seconds*5.)))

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


# The lights of a town, for another one only as far as the player can see.
func windows(town, padded: Rect2) -> void:
	for cell in town.s.sites:
		var p := Lens.pos(cell)
		var site: Dictionary = town.s.sites[cell]
		if site.has("ruined") or not site.ready or not padded.has_point(p) or field_mask.has_point(p):
			continue
		if town!=sim and not sim.sees(cell):continue
		p=Lens.ground(sim.s,cell)
		var walls:=Pen.style(town.s,site)
		var face:=Pen.profile(walls,Lens.side(site.facing))
		var sign_xy:=Pen.direction(walls,site.kind,Lens.side(site.facing))
		p+=Pen.Approach.seat(walls,site.kind,Lens.side(site.facing))
		for offset in Anchors.WINDOWS.get(Pen.key(face,site.kind),[]):
			glow(p+offset*sign_xy,14,night*.39)
		if site.kind == "light":
			var origin := p + Pen.beacon(walls,Lens.side(site.facing))
			var a := seconds * 0.68
			for f in [0.09,0.16,0.21]:
				var u := Vector2.from_angle(a-f)*Vector2(234,117)
				var v := Vector2.from_angle(a+f)*Vector2(234,117)
				draw_colored_polygon(PackedVector2Array([origin,origin+u,origin+v]),Color(1.0,0.83,0.47,0.073*night))
			glow(origin,45,night)

func lamps(town, padded: Rect2) -> void:
	for r in town.sections.flags:
		if r%4==2 and padded.has_point(Lens.pos(r)) and (town==sim or sim.sees(r)):
			glow(Lens.ground(sim.s,r)+Pen.SCONCE,22,night*.46)
	for cell in town.s.sites:
		var p:Vector2=Lens.pos(cell)
		if town.s.sites[cell].has("beds") and padded.has_point(p) and (town==sim or sim.sees(cell)) and Watch.signalling(town.s,cell):
			glow(Watch.beside(town.s,cell,Watch.BASKET)-Vector2(0,24),52,night*(.72+.05*sin(seconds*9.+cell)))

func _draw() -> void:
	if not sim:
		return
	gateway()
	treasures()
	if night > 0.03:
		var padded := area.grow(220)
		var dry := 1.-smoothstep(0.,.3,precipitation)
		windows(sim,padded)
		for town in others:windows(town,padded)
		neighbours(padded)
		if sight.has_area():
			glow(Lens.lift(sim.s,sight.get_center()),maxf(64,sight.size.x*.85),night*.29)
		lamps(sim,padded)
		for town in others:lamps(town,padded)
		for i in fireflies(sim.season()):
			var p := Vector2(sin(i*42.1)*720.0,cos(i*17.24)*380.0)
			p += Vector2(sin(seconds*0.8+i)*10,cos(seconds+i*0.4)*7)
			draw_circle(p,1.2,Color(1.0,0.88,0.28,night*dry*maxf(0.0,sin(seconds*1.52+i))))
