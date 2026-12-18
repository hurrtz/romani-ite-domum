extends RefCounted

const G=preload("../core/grid.gd")
const Book=preload("../core/catalog.gd")
const Residents=preload("../core/residents.gd")
const Trades=Residents.Trades
const Life=preload("../view/life.gd")
const Errands=Life.Errands
const Outfit=Errands.Outfit
const Pen=Life.Pen
const Workers=Life.Workers
const Carrier=preload("carrier.gd")
const Duties=preload("duties.gd")

static func assignment(s: Dictionary, p: Dictionary) -> int:
	if p.phase=="watch": return s.guards[p.seat].station
	return p.site

static func station(s: Dictionary, p: Dictionary) -> String:
	if p.phase=="idle": return Book.NAMES[s.sites[p.home].kind]
	if p.phase in ["fetch","collect"]: return Book.NAMES.hall
	if p.phase=="back": return Book.NAMES[s.sites[p.home].kind]
	if p.duty in ["flag","field"]:
		var xy:=G.offset(p.site)
		return ("Road" if p.duty=="flag" else "Flag")+"  ·  %d, %d"%[int(xy.x),int(xy.y)]
	return Book.NAMES[s.sites[assignment(s,p)].kind]

static func job(p: Dictionary) -> String:
	return p.role if p.role else (p.trade if p.trade else "Untrained")

static func task(town,p: Dictionary,alpha:=0.0) -> String:
	var s: Dictionary=town.s
	match p.phase:
		"idle": return "At home" if town.connected(p.home) else "Home needs a road"
		"fetch": return "Going to the Hall" if p.since<=s.tick else "Leaving home"
		"collect": return "Collecting "+Trades.LABELS[Trades.KIT[p.role]].to_lower()
		"out": return "Leaving home" if p.since>s.tick and p.path.front()==p.home else ("Going to the road" if p.duty=="flag" else "Going to work")
		"back": return "Walking home"
		"post": return "Walking along the road" if p.duty=="flag" else "Returning to flag"
		"watch":
			var guard: Dictionary=s.guards[p.seat]
			if guard.path: return "On the march"
			if p.seat in s.mission.get("crew",[]): return "With the expedition"
			return "In reserve" if guard.station==G.HOME else "On watch"
		"carry":
			for lane in s.carriers:
				if p.id in lane.get("staff",[]): return Carrier.status(s,lane,alpha)
		"ready":
			if p.duty=="field":return town.Patrol.status(s.patrols[p.site])
			if p.duty=="flag":
				if Errands.care(s,p,alpha): return "Tending the mule"
				var stage:=Errands.Breaks.action(s,p,alpha)
				return Errands.Breaks.description(stage) if stage>=0 else "Waiting by the road"
			return Duties.task(town,p.site,Errands.team(p),p.seat,alpha)
	return "On duty"

static func lane_for(s: Dictionary, id: int) -> int:
	if s.people[id].phase!="carry": return -1
	return s.carriers.find_custom(func(l):return id in l.get("staff",[]))

static func active_person(life, lane: Dictionary, at: Vector2) -> int:
	if not lane.has("staff"): return -1
	var id: int=lane.staff[0]
	var best:=INF
	var feet: Array=life.lifters.get(lane.id,[])
	for i in mini(lane.staff.size(),feet.size()):
		var d: float=life.elevated(feet[i]).distance_squared_to(at+Vector2(0,16))
		if d<best:
			id=lane.staff[i]
			best=d
	return id

static func walker(life, s: Dictionary, at: Vector2) -> int:
	var id:=-1
	var best:=1.
	# During a shift change a passing walker may overlap a worker. Hit
	# whichever body is closer, including a worker in the field.
	var worker: Vector3i=life.staff.find(at,true)
	if worker!=Workers.NONE:
		var offset: Vector2=(life.staff.projected[worker]-at-Vector2(0,17))/Vector2(9,19)
		best=offset.length_squared()
	for key in life.walkers:
		if not s.people.has(key): continue
		var p: Dictionary=s.people[key]
		if p.duty!="flag" and p.phase!="back": continue
		var delta: Vector2=(life.elevated(life.walkers[key])-at-Vector2(0,17))/Vector2(9,19)
		if delta.length_squared()<best:
			best=delta.length_squared()
			id=key
	return id

static func point(game, p: Dictionary, alpha: float) -> Vector2:
	var town=game.shown()
	var s: Dictionary=town.s
	var life=game.world.life
	if p.phase=="carry":
		var lane: Dictionary=s.carriers[game.resident]
		return Life.stance(lane,town,alpha).feet[lane.staff.find(p.id)]
	if p.phase=="watch":
		var g: Dictionary=s.guards[p.seat]
		if g.path: return Life.Watch.road(s,g,alpha)
		if p.seat in s.mission.get("crew",[]) and s.mission.stage!="packing":
			return Life.Visits.point(s.mission,alpha,s)
		return G.pos(g.station)
	if p.phase!="ready" or p.duty in ["flag","field"]: return Errands.locate(s,p,alpha)
	var role:=Errands.role(p.kind,p.seat,Errands.team(p))
	var focus:=Vector3i(p.site,role,Errands.team(p))
	if p.duty=="shop" and not p.seat:
		var action:=Life.field(town,p.site,alpha)
		if action: return action.pos
		if p.kind=="pier" and life.channels.has(p.site):
			var clock: float=(s.tick+alpha)*town.STEP
			var boat:=Life.Fleet.skiff(town,p.site,clock,life.channels[p.site],alpha)
			if boat and Life.Activity.embarked(boat[6]): return Life.Fleet.fisher(boat,clock)
	return life.staff.feet.get(focus,Errands.locate(s,p,alpha))

static func refresh(game, delta: float, snap:=false) -> void:
	var town=game.shown()
	var s: Dictionary=town.s
	if not s.people.has(game.citizen):
		game.reset_tools()
		return
	var p: Dictionary=s.people[game.citizen]
	game.resident=lane_for(s,p.id)
	var marker:=Workers.NONE
	if p.phase=="ready" and p.duty in ["shop","build"]:
		marker=Vector3i(p.site,Errands.role(p.kind,p.seat,Errands.team(p)),Errands.team(p))
	game.world.life.staff.selected=marker
	if game.follow:
		var aim:=point(game,p,game.accumulator/town.STEP)+Vector2(38,-18)
		game.center=aim if snap or not game.speed or game.capture else game.center.lerp(aim,1.0-exp(-10*delta))

static func open(game, id: int, track:=true) -> void:
	if not game.shown().s.people.has(id): return
	game.modal=""
	game.reset_tools()
	game.citizen=id
	game.follow=track
	refresh(game,0.0,true)
	game.workforce.greet_person(game.shown(),game.shown().s.people[id],game.sound.narrator)

static func portrait(on, p: Dictionary, at: Vector2, scale: float) -> void:
	var role: int=Pen.PORTERS[p.id%Pen.PORTERS.size()]
	if p.phase=="watch": role=Pen.WATCH[p.id%Pen.WATCH.size()]
	elif p.duty in ["build","shop","field"] and (p.tool or p.role==Trades.WATER):
		role=Errands.role(p.kind,p.seat,Errands.team(p))
	var frame:=floori(on.sim.s.tick*.28+p.id)%8
	Pen.person(on,on.sim.s.culture,role,0,Pen.Pose.IDLE,frame,at,scale)

static func draw(on, p: Dictionary) -> void:
	var s: Dictionary=on.sim.s
	var x: float=on.size.x-376
	var y:=226. if on.game.sim.rival else 100.
	on.window(Rect2(x,y,358,441),Residents.name_of(s,p.id))
	portrait(on,p,Vector2(x+62,y+148),2.)
	on.write(job(p),x+115,y+91,18,on.IVORY,on.heavy)
	on.write(task(on.sim,p,on.game.accumulator/on.sim.STEP),x+115,y+116,15,on.GOLD,on.heavy)
	on.write(station(s,p),x+115,y+141,15,on.FAINT)
	if p.path:
		on.progress_bar(Rect2(x+22,y+160,314,6),p.position/(p.path.size()-1),on.MINT)
	else: on.draw_line(Vector2(x+22,y+164),Vector2(x+336,y+164),on.LINE,1.)
	if p.has("last_trip") and (p.duty=="flag" or (p.phase=="idle" and not p.tool)):
		Carrier.receipt(on,x,y,p.last_trip,false)
	else:
		var title: String="Profession" if p.trade else "Training"
		var detail: String=p.trade if p.trade else ("Apprentice" if p.phase in ["fetch","collect"] else "No trade yet")
		on.write(title,x+25,y+195,15,on.FAINT)
		on.write(detail,x+111,y+195,16,on.IVORY,on.heavy,on.R,217)
		var home: String=Book.NAMES[s.sites[p.home].kind]
		on.write("Lives in",x+25,y+224,15,on.FAINT)
		on.write(home,x+111,y+224,16,on.IVORY,on.heavy,on.R,217)
		var kit: String=p.tool if p.tool else Residents.held(p)
		if kit:
			var label: String=Trades.LABELS[kit]+("  ·  Reserved" if not p.tool else "  ·  Personal")
			on.button(Rect2(x+22,y+251,314,50),label,"equipment/"+kit,false,"Open the Hall tool chest","",15)
			Outfit.icon(on,kit,Vector2(x+50,y+275),35)
		else:
			on.lines("Carriers and water drawers can work without a tool.",x+25,y+266,302,15,on.FAINT,21)
	on.button(Rect2(x+22,y+325,314,44),"Stop following" if on.game.follow else "Follow resident","follow",on.game.follow)
	Carrier.places(on,p,x+22,y+378)
