extends RefCounted

const SiteMark=preload("../view/site_mark.gd")
const Grove = preload("../view/grove.gd")
const Paper = preload("cartography.gd")
const Atlas = preload("../core/landmarks.gd")
const Guard = preload("../core/garrison.gd")
const Book = preload("../core/catalog.gd")
const Pen = preload("../view/brush.gd")
const G = preload("../core/grid.gd")
const Visits = preload("../view/visits.gd")
const Gateway = preload("../view/gateway.gd")
const Gate = Gateway.Gate
enum { TOWNS, SUPPLY, TRAFFIC, BORDER }
enum { WORKING, BUILDING, SHORT, ISOLATED, PAUSED }
const LAYERS := ["Settlements","Supply","Roads","Frontier"]
const ICONS := ["home","board","road","shield"]
const CONDITION := [Color("81edbe"),Color("ffdc6b"),Color("ff864c"),Color("ee5553"),Color("b8add2")]
const NOTES := [
	"Select any plot. The cream rectangle is your view. Gold lines trace the border.",
	"Orange marks shortages. Red means no road. Gold is construction and lilac is paused.",
	"Mint roads are quiet. Orange is busy. Dots mark flags and gold rings mark donkey routes.",
	"Select a garrison to see its reach. The first guard to arrive claims all of it."
]
var box := Rect2()
var layer := TOWNS
var pin := G.HOME
var extent:=1.0
var focus:=Vector2.INF
var district:=Paper.new()
var checks := {}
var places := []
var lines := {}
var shortages := 0
var tags := {}
var last_box := Rect2()

static func gate(s: Dictionary, cell: int) -> bool:
	return Gate.covers(s,cell)

static func known(s: Dictionary, cell: int) -> bool:
	return s.landmarks.get(cell,{}).get("found",-1)>=0 and Atlas.blocks(s,cell)

static func condition(sim,cell: int) -> int:
	var b: Dictionary = sim.s.sites[cell]
	if b.closing or b.paused:
		return PAUSED
	if not sim.connected(cell):
		return ISOLATED
	if not sim.missing(cell,true).is_empty():
		return SHORT
	return WORKING if b.ready else BUILDING

func open(game) -> void:
	var sim = game.shown()
	var s: Dictionary = sim.s
	focus=Vector2.INF
	extent=G.Options.scale_of(s)
	pin = game.selected if s.land.has(game.selected) else G.HOME
	checks.clear()
	tags.clear()
	places.clear()
	lines.clear()
	shortages = 0
	for cell in s.sites:
		checks[cell] = condition(sim,cell)
		if checks[cell] in [SHORT,ISOLATED]:
			shortages += 1
	for hand in s.carriers:
		for tile in hand.line:
			if not lines.has(tile):
				lines[tile] = []
			lines[tile].append(hand.id)
	for cell in s.landmarks:
		if known(s,cell):
			places.append(cell)
	game.modal = "chart"

func visitable(sim) -> Array:
	var s: Dictionary = sim.s
	var cells := []
	for cell in s.sites:
		if layer==TOWNS or (layer==SUPPLY and checks.get(cell) in [SHORT,ISOLATED]) or (layer==BORDER and s.sites[cell].has("beds")):
			cells.append(cell)
	if layer==TRAFFIC:
		cells = s.roads.keys()
	if layer in [BORDER,TOWNS]:
		cells.append_array(places)
		if Gate.found(s):cells.append(Gate.at(s))
	cells.sort()
	return cells

func handle(game, action: String,arg: String) -> void:
	var sim = game.shown()
	if action=="chart":
		if game.modal=="chart":
			game.cancel()
		else:
			open(game)
		return
	if game.modal!="chart":
		return
	match action:
		"district":
			focus=Vector2.INF if focus.is_finite() else G.pos(pin)
			extent=Paper.DETAIL if focus.is_finite() else G.Options.scale_of(sim.s)
			tags.clear()
		"layer":
			layer=posmod(int(arg),LAYERS.size())
		"maptag":
			if int(arg) in places:
				pin = int(arg)
		"point":
			var cell := G.pick(Paper.world_at(box,game.down_at,extent,focus))
			if sim.s.land.has(cell):
				pin = cell
				if focus.is_finite() and not box.grow(-38).has_point(Paper.pos(box,pin,extent,focus)):
					focus=G.pos(pin)
					tags.clear()
		"nextpin":
			var cells := visitable(sim)
			if not cells.is_empty():
				var i := cells.find(pin)
				if i<0 and int(arg)<0:
					i=0
				pin=cells[posmod(i+int(arg),cells.size())]
				if focus.is_finite() and not box.grow(-48).has_point(Paper.pos(box,pin,extent,focus)):
					focus=G.pos(pin)
					tags.clear()
		"travel":
			game.modal=""
			if game.idle():
				game.reset_tools()
			game.center = game.Lens.pos(pin)
			game.magnification = maxf(game.magnification,game.DEFAULT_ZOOM)
		"staffing":
			if not game.watching and sim.s.sites.get(pin,{}).has("beds"):
				game.act("inspect/"+str(pin))
				game.act("garrison")

func title(sim, cell: int) -> String:
	var s: Dictionary = sim.s
	if not s.land.has(cell):
		return ""
	if gate(s,cell):return "The old gate"
	if not sim.sees(cell) and not known(s,cell):return "Last surveyed" if sim.charted(cell) else "Unexplored"
	if s.sites.has(cell):
		return Book.NAMES[s.sites[cell].kind]
	if s.roads.has(cell):
		if sim.sections.flags.has(cell):
			return sim.sections.flags[cell]+" flag"
		return "Stone road" if G.stone(s.paving,cell) else "Dirt road"
	if known(s,cell):
		return Atlas.NAMES[s.landmarks[cell].id]
	var sign:Dictionary=sim.Patrol.signs(s).get(cell,{})
	if sign:return (sim.Geology.LABEL[sign.ore]+" sign" if sign.ore else "Empty sign")
	if sim.veins.has(cell) and not s.land[cell]:return "Mountain ground"
	var ground:String=sim.Geology.Terrain.glyph(s,cell)
	if not s.land[cell] and ground in ["d","w","L","S"]:return {"d":"Desert","w":"Swamp","L":"Beside lava","S":"Beside snow"}[ground]
	if s.land[cell]=="rock":
		return "Granite"
	if s.stumps.has(cell):return "Clearing"
	if s.land[cell]=="tree":
		return Grove.label(s,cell)
	return "Coast" if G.coast(s.land,cell) else "Meadow"

func draw(on) -> void:
	var sim = on.sim
	var s: Dictionary = sim.s
	var page := Rect2(on.size/2-Vector2(650,379),Vector2(1300,758))
	var x := page.position.x
	var y := page.position.y
	on.window(page,"Island chart   ·   "+sim.town_name())
	on.button(Rect2(x+536,y+12,192,42),"Whole island" if focus.is_finite() else "Zoom to plot","district",focus.is_finite(),"Toggle chart scale  ·  Z","chart")
	on.write("The clock is paused    /    M to return",x+796,y+39,16,on.FAINT,on.normal,on.R,408)
	for i in LAYERS.size():
		on.button(Rect2(x+25+i*234,y+78,226,43),LAYERS[i],"layer/%d"%i,layer==i,"Layer %d"%(i+1),ICONS[i])
	box = Rect2(x+25,y+136,928,544)
	on.plate(box.grow(3),on.LINE)
	var paper:Paper=district if focus.is_finite() else on.coast
	paper.paper(on,box,s,focus,on.sim.revealed)
	paper.boundary(on,box,sim,true,focus)
	if layer==BORDER and s.sites.get(pin,{}).has("beds"):
		reach(on,pin)
	roads(on)
	Paper.camera(on,box,true,focus)
	outline(on,pin,on.GOLD,3.0)
	towns(on)
	waterfront(on)
	neighbours(on)
	if not s.mission.is_empty():
		journey(on,s.mission)
	Paper.compass(on,box.position+Vector2(61,74),1.18)
	selection(on)
	var hover := G.pick(Paper.world_at(box,on.pointer,extent,focus))
	if on.register(box,"point",title(sim,hover)) and s.land.has(hover) and box.grow(-16).has_point(on.pointer):
		outline(on,hover,on.IVORY,1.3)
	on.write(NOTES[layer],x+26,y+721,16,on.IVORY,on.heavy)
	if layer==BORDER:
		labels(on)
	var a := x+971
	var targets := visitable(sim)
	var noun: String = ["place","issue","road plot","place"][layer]
	if targets.size()!=1:
		noun += "s"
	if not targets.is_empty():
		on.button(Rect2(a,y+78,46,43),"‹","nextpin/-1",false,"Previous  ·  Left arrow","",22)
		on.button(Rect2(a+258,y+78,46,43),"›","nextpin/1",false,"Next  ·  Right arrow","",22)
	on.centered("%d %s" % [targets.size(),noun],Rect2(a+49,y+78,205,43),17,on.MINT)
	detail(on,Vector2(a,y+136))
	on.button(Rect2(a,y+694,304,42),"Go to this plot","travel",true,"Move camera  ·  Return")

func selection(on) -> void:
	var p := Paper.pos(box,pin,extent,focus)
	for side in [-1,1]:
		var dir := Vector2(side,0)
		var a := p+dir*17
		var b := p+dir*24
		var h := Vector2(0,6)
		var points := PackedVector2Array([a,b+h,b-h,a])
		on.draw_polyline(points,on.INK,2.4,true)
		on.draw_colored_polygon(points,on.GOLD)

func outline(on,cell: int,tone: Color,w: float) -> void:
	var p := Paper.pos(box,cell,extent,focus)
	var radius := Paper.scale_for(box,extent)
	var corners := PackedVector2Array()
	for i in G.FAN.size()+1:
		corners.append(p+G.corner(i)*radius)
	on.draw_polyline(corners,on.INK,w+2.2,true)
	on.draw_polyline(corners,tone,w,true)

func reach(on,cell: int) -> void:
	var sim = on.sim
	var b: Dictionary = sim.s.sites[cell]
	var present := Guard.roster(sim.s,cell).size()
	var now := Guard.radius(b.kind,present)
	var total := Guard.radius(b.kind,Book.GARRISONS[b.kind].capacity)
	for n in G.within(cell,total):
		if not sim.s.land.has(n):
			continue
		var point := Paper.pos(box,n,extent,focus)
		if not box.grow(-4).has_point(point):continue
		var dist := G.hops(cell,n)
		var full := dist>now
		on.draw_circle(point,2.1 if full else 2.7,on.INK)
		on.draw_circle(point,1.3 if full else 1.9,on.GOLD if full else on.MINT)

func roads(on) -> void:
	var sim = on.sim
	var s: Dictionary = sim.s
	var transport := layer==TRAFFIC
	var line_keys: Array = lines.get(pin,[])
	for hand in s.carriers:
		var points := PackedVector2Array()
		for r in hand.line:
			points.append(Paper.pos(box,r,extent,focus))
		var color := Color("fbce83")
		if transport:
			var pressure := 0.0
			for r in hand.line:
				pressure = maxf(pressure,s.traffic.get(r,0.0))
			color = Color("6cf6d4").lerp(Color("ff8737"),minf(1,pressure/8))
		var outside:=6.2 if transport else 4.0
		var inside:=3.8 if transport else 2.0
		if extent>1.:
			outside*=.68
			inside*=.68
		for stroke in Paper.visible(box.grow(-4),points):
			if stroke.size()<2:continue
			on.draw_polyline(stroke,Color("3b302f"),outside,true)
			on.draw_polyline(stroke,color,inside,true)
			if transport and hand.id in line_keys:
				for i in range(1,stroke.size()):
					on.draw_dashed_line(stroke[i-1],stroke[i],on.IVORY,2.0,4)
		if transport and hand.mule:
			var mid := floori((points.size()-1)*.5)
			var at := points[mid].lerp(points[mid+1],.5 if points.size()%2==0 else .0)
			if not box.grow(-6).has_point(at):continue
			on.draw_circle(at,5.2,on.INK)
			on.draw_arc(at,3.8,0,TAU,18,on.GOLD,1.8,true)
	for cell in s.roads:
		if lines.has(cell) and (not transport or not sim.sections.flags.has(cell)):
			continue
		var point := Paper.pos(box,cell,extent,focus)
		if not box.grow(-10).has_point(point):continue
		on.draw_circle(point,3.1,on.INK)
		on.draw_circle(point,1.9,on.IVORY)
		if s.markers.has(cell):
			on.draw_line(point,point+Vector2(0,-9),on.INK,2)
			on.draw_rect(Rect2(point+Vector2(0,-9),Vector2(7,4)),on.ORANGE)

func towns(on) -> void:
	var s: Dictionary = on.sim.s
	for cell in s.sites:
		var b: Dictionary = s.sites[cell]
		var point := Paper.pos(box,cell,extent,focus)
		if not box.grow(-26).has_point(point):continue
		var prominent: bool = cell==G.HOME or b.has("beds")
		if extent>1.:
			var hue:Color=CONDITION[checks[cell]] if layer==SUPPLY else (on.GOLD if prominent else on.ORANGE)
			var size:=4.0 if prominent else 2.7
			on.draw_circle(point,size+1.,on.INK)
			on.draw_circle(point,size,hue)
			continue
		if layer==TOWNS or (layer==BORDER and prominent):
			var w := 35 if prominent else 25
			var rect := Rect2(point-Vector2(w*.5,w*.69),Vector2.ONE*w)
			on.draw_circle(point,7,on.SHADOW)
			Pen.miniature(on,b.kind if b.ready else "site",s.culture,rect)
		elif layer==SUPPLY:
			on.draw_circle(point,8.5,on.INK)
			on.draw_circle(point,6.6,CONDITION[checks[cell]])
			if checks[cell] in [SHORT,ISOLATED]:
				on.centered("!",Rect2(point-Vector2(8,9),Vector2(16,18)),14,on.INK)
		else:
			var rect := Rect2(point-Vector2(4,4),Vector2(8,8))
			on.draw_rect(rect,on.INK)
			on.draw_rect(rect.grow(-1.5),on.GOLD if prominent else on.FAINT)

# Harbour points on known shores and the town's own ships.
func waterfront(on) -> void:
	if layer not in [TOWNS,TRAFFIC]:return
	var s: Dictionary = on.sim.s
	var clear:=box.grow(-26)
	for cell in s.get("harbours",[]):
		var p := Paper.pos(box,cell,extent,focus)
		if s.sites.has(cell) or not on.sim.charted(cell) or not clear.has_point(p):continue
		SiteMark.anchor(on,p+Vector2(0,8),2.6 if extent>1. else 1.6)
	for ship in s.get("ships",[]):
		var p := Paper.pos(box,on.sim.Ships.whereabouts(ship),extent,focus)
		if clear.has_point(p):Pen.miniature(on,"skylark",s.culture,Rect2(p-Vector2(11,18),Vector2(22,22)) if extent>1. else Rect2(p-Vector2(17,28),Vector2(34,34)))

func neighbours(on) -> void:
	var s: Dictionary = on.sim.s
	if Gate.found(s):
		var arch := Paper.pos(box,Gate.at(s),extent,focus)
		if box.grow(-20).has_point(arch):Gateway.mark(on,arch,8. if extent>1. else 11.,Gate.awake(s))
	for cell in places:
		var p := Paper.pos(box,cell,extent,focus)
		var e: Dictionary = s.landmarks[cell]
		if not box.grow(-34).has_point(p):continue
		var tint: Color = on.GOLD if e.resolved<0 else on.MINT
		if extent>1.:
			on.draw_circle(p,7,on.INK)
			on.draw_circle(p,5,tint)
			on.draw_circle(p,2,on.JADE)
			continue
		if layer==BORDER or layer==TOWNS:
			on.draw_circle(p,12,on.SHADOW)
			on.draw_arc(p,11,0,TAU,28,tint,2,true)
			if e.id>=Atlas.CULTURE:
				Pen.miniature(on,"outpost",e.id-Atlas.CULTURE,Rect2(p-Vector2(21,33),Vector2(42,40)))
			else:
				Pen.icon(on,"chest",p-Vector2(0,7),26)
		else:
			on.draw_circle(p,6,on.INK)
			on.draw_circle(p,4,tint)

func labels(on) -> void:
	if last_box!=box or tags.is_empty():
		tags = arrange(on,on.sim.s,places,box,focus)
		last_box = box
	for cell in tags:
		var e: Dictionary = on.sim.s.landmarks[cell]
		var tag: Rect2 = tags[cell]
		var hot: bool = on.register(tag,"maptag/%d"%cell,"Select "+Atlas.NAMES[e.id])
		var color: Color = on.GOLD if e.resolved<0 else on.MINT
		var point := Paper.pos(box,cell,extent,focus)
		var endpoint := point.clamp(tag.position,tag.end)
		var start := point+point.direction_to(endpoint)*13
		on.draw_line(start,endpoint,on.INK,3,true)
		on.draw_line(start,endpoint,color,1.3,true)
		on.plate(tag,on.JADE if hot or cell==pin else on.DEEP)
		on.centered(Atlas.NAMES[e.id],tag,15,color)

static func arrange(on,s: Dictionary, visible: Array, frame: Rect2,anchor:=Vector2.INF) -> Dictionary:
	var spread:=Paper.DETAIL if anchor.is_finite() else G.Options.scale_of(s)
	var reserved := [Rect2(frame.position+Vector2(12,9),Vector2(98,107))]
	var widths := {}
	for cell in visible:
		var e: Dictionary = s.landmarks[cell]
		reserved.append(Rect2(Paper.pos(frame,cell,spread,anchor)-Vector2(25,36),Vector2(50,53)))
		widths[cell] = ceilf(on.length_of(Atlas.NAMES[e.id],15,on.heavy))+24
	var sites := []
	for cell in s.sites:
		var at := Paper.pos(frame,cell,spread,anchor)
		var large: bool = cell==G.HOME or s.sites[cell].has("beds")
		sites.append(Rect2(at-Vector2(17,26),Vector2(34,37)) if large else Rect2(at-Vector2(5,5),Vector2(10,10)))
	for cell in s.roads:
		sites.append(Rect2(Paper.pos(frame,cell,spread,anchor)-Vector2(5,5),Vector2(10,10)))
	var by_length := visible.duplicate()
	by_length.sort_custom(func(a,b): return widths[a]>widths[b])
	var placed := {}
	for cell in by_length:
		var a := Paper.pos(frame,cell,spread,anchor)
		if not frame.grow(-34).has_point(a):continue
		var w: float = widths[cell]
		var span := Vector2(w,29)
		var dir := (a-frame.get_center()).normalized()
		var best := INF
		var selected := Rect2()
		# Prefer a short leader pointing away from the village. Try a wider
		# ring only if every nearby position would hide an icon or road.
		for extra in [0,34,68,102,136,170]:
			for u in 16:
				var v := Vector2.from_angle(PI*u/8)
				var offset: Vector2 = v*(Vector2(31+w*.5,47)+Vector2.ONE*extra)
				var rect := Rect2((a+offset-span*.5-Vector2(0,8)).round(),span)
				if not frame.grow(-6).encloses(rect):
					continue
				var cost: float = offset.length()*.28 - dir.dot(v)*10.0 + extra
				if cost>=best:
					continue
				if reserved.any(func(r): return r.intersects(rect.grow(3))):
					continue
				if sites.any(func(r): return r.intersects(rect.grow(2))):
					cost+=1000
				if cost<best:
					best=cost
					selected=rect
			if best<1000:
				break
		if selected.has_area():
			placed[cell]=selected
			reserved.append(selected)
	return placed

func journey(on,m: Dictionary) -> void:
	if m.stage=="packing":return
	if m.has("columns"):
		for post in m.columns:journey(on,Visits.Party.column(m,post))
		return
	var route:Array=on.sim.s.people[m.scout].path if m.stage=="delivery" else m.route
	for i in range(1,route.size()):
		var a := Paper.pos(box,route[i-1],extent,focus)
		var b := Paper.pos(box,route[i],extent,focus)
		for segment in Paper.visible(box.grow(-3),PackedVector2Array([a,b])):
			if segment.size()<2:continue
			on.draw_line(segment[0],segment[-1],on.SHADOW,4)
			on.draw_dashed_line(segment[0],segment[-1],on.GOLD,2.5,4)
	var p := Paper.point(box,Visits.point(m,on.game.accumulator/on.sim.STEP,on.sim.s),extent,focus)
	if not box.grow(-8).has_point(p):return
	on.draw_circle(p,7,on.INK)
	on.draw_circle(p,5,on.GOLD)
	on.draw_circle(p,2,on.INK)

func detail(on,p: Vector2) -> void:
	var sim = on.sim
	var s: Dictionary = sim.s
	var x := p.x+21
	var y := p.y
	on.plate(Rect2(p,Vector2(304,544)),on.LINE)
	on.plate(Rect2(p+Vector2.ONE,Vector2(302,542)),on.OCEAN)
	var label := title(sim,pin)
	on.centered(label,Rect2(x,y+15,262,42),23,on.GOLD,on.display)
	var tagline := "Inside the border" if sim.territory.has(pin) else "Outside the border"
	if pin!=G.HOME:
		tagline = Atlas.direction(pin)+"   ·   "+tagline
	on.centered(tagline,Rect2(x,y+54,262,29),15,on.FAINT)
	var spot := Rect2(x,y+100,262,143)
	on.plate(spot,on.DEEP)
	var command := ""
	var action := ""
	var status := ""
	var description := ""
	if s.sites.has(pin):
		var b: Dictionary = s.sites[pin]
		Pen.miniature(on,b.kind,s.culture,spot.grow(-10),1.36)
		command = "inspect/%d"%pin
		action = "Inspect building" if b.ready else "Inspect construction"
		status = sim.status(pin)
		description = Book.DESCRIPTIONS[b.kind]
		if b.has("beds") and b.ready and not b.closing:
			var count := Guard.roster(s,pin).size()
			var max_staff: int = Book.GARRISONS[b.kind].capacity
			description = "%d of %s present. From the first guard on the border reaches %d plots." % [count,Book.numbered(max_staff,"guard"),Guard.radius(b.kind,max_staff)]
			if not on.game.watching:
				command = "staffing"
				action = "Staffing and ranks"
			if layer==BORDER:
				description += " Mint dots mark current reach."
				if count<max_staff:
					description += " Gold dots need more staff."
		if pin==G.HOME:
			description = "%d buildings and sites, %d carriers and %d guards. " % [s.sites.size(),s.carriers.size(),s.guards.size()]
			if shortages==0:
				description += "All current orders are covered."
			else:
				description += ("One place needs" if shortages==1 else "%d places need" % shortages)+" supplies or a road."
	elif s.roads.has(pin):
		var hands: Array = lines.get(pin,[])
		var teams := 0
		for i in hands:
			if s.carriers[i].mule:
				teams+=1
		var origin := spot.get_center()+Vector2(-20,33)
		Pen.person(on,s.culture,0,0,Pen.Pose.IDLE,0,origin,2.45)
		if teams:
			Pen.mover(on,Pen.MULES,0,0,origin+Vector2(72,10),1.9)
		else:
			Pen.mover(on,Pen.FLAGS,s.culture,1,origin+Vector2(44,0),2.6)
		status = on.road_use(pin)+" traffic"
		description = "Carriers here   %d   ·   Pack donkeys   %d" % [hands.size(),teams]
		command = "inspect/%d"%pin
		action = "Inspect road"
	elif gate(s,pin):
		var awake: bool = Gate.awake(s)
		Gateway.icon(on,spot.get_center()+Vector2(0,4),122.,awake,Time.get_ticks_msec()*.001)
		status = "Open" if awake else "%d points beyond your border"%Gate.gap(sim)
		description = "The light in the arch leads to the next island." if awake else "Bring its ground inside your border and it wakes. That wins the chapter."
		if not on.game.watching:
			command = "gate"
			action = "Read the reply" if awake else "Look closer"
	elif known(s,pin):
		var e: Dictionary = s.landmarks[pin]
		if e.id>=Atlas.CULTURE:
			Pen.miniature(on,"outpost",e.id-Atlas.CULTURE,spot.grow(-15),1.3)
		else:
			Pen.cache(on,e.id,0,spot.get_center()+Vector2(0,41 if e.id==Atlas.TRADE else 21),1.42)
		status = Atlas.RELICS[e.id]
		description = Atlas.description(e.id)
		if not on.game.watching:
			command = "landmark/%d"%pin
			action = "Visit council"
	elif sim.sees(pin) and sim.veins.has(pin) and not s.land[pin]:
		# Signs are only information: any mine may stand on any mountain point.
		var sign:Dictionary=sim.Patrol.signs(s).get(pin,{})
		var ore:String=sign.get("ore","")
		if ore:
			Pen.icon(on,Book.RECIPES[ore].out,spot.get_center(),63.)
			status="%s · %s"%[sim.Geology.LABEL[ore],["","little","little","little","some","some","some"][sign.units] if sign.units<7 else "plenty"]
			description="A geologist found this. A "+Book.NAMES[ore].to_lower()+" digs within two points of its site."
			if not on.game.watching and sim.territory.has(pin):
				command="choose/"+ore
				action="Plan mine"
		else:
			Pen.icon(on,"chart",spot.get_center(),64.)
			status="Mountain ground" if not sign else "Nothing found here"
			description="Mines stand on mountain ground. Send a geologist from a nearby flag to see where the ore lies."
	elif not sim.sees(pin):
		Pen.icon(on,"chart",spot.get_center(),74)
		status="Out of sight" if sim.charted(pin) else "Unexplored"
		description="Send a scout from a connected flag or staff a lookout to see this ground."
	else:
		var feature: String = "tree" if s.stumps.has(pin) else s.land[pin]
		if feature=="rock":
			Pen.rock(on,s,pin,spot.get_center()+Vector2(0,15),1.55,on.game.world.life.frost)
		elif feature!="tree":
			Pen.Frames.draw(on,Pen.NATURE,15,spot.get_center(),1.55)
		status = "In the wild" if not sim.territory.has(pin) else "Within your lands"
		if feature=="rock":
			description = "%d stone blocks left. A stonecutter can work this outcrop from up to eight points away. The final block clears the ground."%sim.Granite.left(s,pin)
		elif feature=="tree":
			var form := Grove.form(s,pin)
			var art := form+Grove.MODELS if s.stumps.has(pin) else form
			var bounds := Pen.Frames.bounds(Grove.STANDING,art)
			var factor := minf(1.7,(spot.size.y-16)*2/bounds.size.y)
			description = "Woodcutters can reach trees from up to six points away."
			if s.stumps.has(pin):
				var hut: int = sim.Forester.coverage(sim,[pin]).hut
				status = "Clearing"
				description = "You can build on this clearing. A forester can also plant a sapling within six points of the hut."
				if hut>=0:
					description = "This plot is free for construction. A nearby forester can also plant and water a new tree."
				if not on.game.watching:
					command = "inspect/%d"%hut if hut>=0 else "choose/forester"
					action = "Visit forester" if hut>=0 else "Build a forester’s hut"
			elif s.regrowth.has(pin):
				var age:float=(s.tick-s.regrowth[pin])*sim.STEP
				var time:float=sim.Woodland.REGROW*sim.STEP
				factor *= lerpf(.25,1.0,smoothstep(.05,1,age/time))
				status = "Sapling  ·  %d s to maturity"%ceili(time-age)
				description = "The forester has finished planting. Woodcutters will wait until the tree is full grown."
			var center := spot.get_center()+(Grove.STANDING.PIVOT-bounds.get_center())*factor*.5
			Grove.paint(on,art,center,factor,sim.season(),on.game.world.life.frost)
		else:
			description = "New buildings need a clear patch of meadow with a path back to the Hall."
		if not sim.territory.has(pin) and not on.game.watching:
			command = "choose/post"
			action = "Place a guardhouse"
	on.lines(status,x,y+281,262,18,on.MINT,23)
	on.lines(description,x,y+359,262,16,on.IVORY,22)
	if action:
		on.button(Rect2(x,y+478,262,46),action,command)
	else:
		on.centered("Choose a plot on the chart",Rect2(x,y+478,262,46),15,on.FAINT)
