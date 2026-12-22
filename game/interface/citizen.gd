extends RefCounted

const Ships = preload("../core/ships.gd")
const G=preload("../core/grid.gd")
const Book=preload("../core/catalog.gd")
const Residents=preload("../core/residents.gd")
const Trades=Residents.Trades
const Life=preload("../view/life.gd")
const Errands=Life.Errands
const Outfit=Errands.Outfit
const Pen=Life.Pen
const Carrier=preload("carrier.gd")
const Duties=preload("duties.gd")

static func assignment(s: Dictionary, p: Dictionary) -> int:
	if p.phase=="watch": return s.guards[p.seat].station
	return p.site

# The ship a resident or soldier is on.
static func ship(s: Dictionary, p: Dictionary) -> Dictionary:
	if p.phase=="watch":return Ships.carrier(s,p.seat,"guards") if s.guards[p.seat].has("sea") else {}
	return Ships.carrier(s,p.id) if p.phase=="ready" and p.duty=="voyage" else {}

static func station(s: Dictionary, p: Dictionary) -> String:
	var vessel:=ship(s,p)
	if vessel:return Ships.title(s,vessel)
	if p.phase=="idle": return Book.NAMES[s.sites[p.home].kind]
	if p.phase in ["fetch","collect"]: return Book.NAMES[s.sites[p.get("pickup",G.HOME)].kind]
	if p.has("return_hall"): return Book.NAMES[s.sites[p.return_hall].kind]
	if p.phase=="back": return Book.NAMES[s.sites[p.home].kind]
	if p.duty in ["flag","field"]:
		var xy:=G.offset(p.site)
		return ("Road" if p.duty=="flag" else "Flag")+"  ·  %d, %d"%[int(xy.x),int(xy.y)]
	return Book.NAMES[s.sites[assignment(s,p)].kind]

static func task(town,p: Dictionary,alpha:=0.0) -> String:
	var s: Dictionary=town.s
	match p.phase:
		"idle": return "At home" if town.connected(p.home) else "Home needs a road"
		"fetch": return "Going to the Hall" if p.since<=s.tick else "Leaving home"
		"collect": return "Collecting "+Trades.LABELS[Trades.KIT[p.role]].to_lower()
		"out": return "Leaving home" if p.since>s.tick and p.path.front()==p.home else ("Going to the road" if p.duty=="flag" else "Going to the harbour" if p.duty=="voyage" else "Going to work")
		"back":
			if p.duty=="recovery" and s.mission.get("scout")==p.id:return "Bringing treasure to the Hall"
			if p.duty=="move":return "Moving to the "+station(s,p).to_lower()
			return "At home" if p.since>s.tick else "Walking home"
		"post": return "Walking along the road" if p.duty=="flag" else "Returning to flag"
		"watch":
			var guard: Dictionary=s.guards[p.seat]
			if guard.path: return "On the march"
			if guard.has("sea"):return "On board" if ship(s,p) else "Waiting for a ship"
			if p.seat in s.mission.get("crew",[]): return "With the expedition"
			return "In reserve" if G.hub(s,guard.station) else "On watch"
		"carry":
			for lane in s.carriers:
				if p.id in lane.get("staff",[]): return Carrier.status(s,lane,alpha)
		"ready":
			if p.duty=="recovery":return town.Expedition.status(s.mission)
			if p.duty=="voyage":return "On board" if ship(s,p) else "Waiting for a ship"
			if p.duty=="field":return town.Patrol.status(s.patrols[p.site])
			if p.duty=="flag":
				if Errands.care(s,p,alpha): return "Tending the donkey"
				var stage:=Errands.Breaks.action(s,p,alpha)
				return Errands.Breaks.description(stage) if stage>=0 else "Waiting by the road"
			return Duties.task(town,p.site,Errands.team(p),p.seat,alpha)
	return "On duty"

static func portrait(on, p: Dictionary, at: Vector2, scale: float) -> void:
	var role: int=Pen.PORTERS[p.id%Pen.PORTERS.size()]
	if p.phase=="watch": role=Pen.WATCH[p.id%Pen.WATCH.size()]
	elif p.duty in ["build","shop","field","recovery"] and (p.tool or p.role in Trades.HELPERS):
		role=Errands.wears(p.kind,p.seat,Errands.team(p))
	elif p.trade: role=Errands.figure(p)
	var frame:=floori(on.sim.s.tick*.28+p.id)%8
	Pen.person(on,on.sim.s.culture,role,0,Pen.Pose.IDLE,frame,at,scale)
