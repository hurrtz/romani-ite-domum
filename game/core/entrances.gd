extends RefCounted

const Lots=preload("building_sites.gd")
const G=preload("grid.gd")
const AUTO:=0
const PREFERENCE:=[G.SIDE,1,-1,-G.SIDE,G.SIDE+1,-G.SIDE-1]
# Names for screen bearings in steps of 30 degrees, clockwise from the right.
const LABELS:=["Right","Lower right","Lower right","Down","Lower left","Lower left",
	"Left","Upper left","Upper left","Up","Upper right","Upper right"]

static func turn(step: int, by: int) -> int:
	return G.FAN[posmod(G.FAN.find(step)+by,G.FAN.size())]

static func label(step:int,bearing:=0) -> String:
	if step not in G.FAN:return "Automatic"
	var toward:=G.pos(G.HOME+step,bearing)-G.pos(G.HOME,bearing)
	return LABELS[posmod(roundi(Vector2(toward.x,toward.y/G.SQUASH).angle()/(PI/6.)),12)]

static func front(s: Dictionary, site: int) -> int:
	return site+s.sites[site].facing

# An unassigned site on an authored map can still choose its door.
static func opens(s: Dictionary, site: int, r: int) -> bool:
	if not s.sites.has(site) or r-site not in G.STEPS:return false
	var b=s.sites[site]
	return not b is Dictionary or b.get("facing",r-site)==r-site

# A former manual foundation could be completely surrounded. It can
# wait without changing somebody else's road. Free a side or add a
# flag on an adjacent street to give it its first permanent opening.
static func opening(s: Dictionary, site: int) -> int:
	var chosen:=0
	var places=s.get("landmarks",{})
	if not places is Dictionary:return 0
	for d in G.STEPS:
		var r: int=site+d
		if s.land.get(r)!="" or G.occupied(s,r):continue
		if s.markers.has(r):return d
		if not chosen and not s.roads.has(r) and not places.has(r):chosen=d
	return chosen

static func admit(s: Dictionary) -> void:
	for site in s.sites:
		var b: Dictionary=s.sites[site]
		if not b.has("boxed"):continue
		var face:=opening(s,site)
		if face:
			b.facing=face
			b.erase("boxed")

static func valid(s: Dictionary) -> bool:
	if not s.get("markers") is Dictionary:return false
	for site in s.sites:
		var b: Dictionary=s.sites[site]
		if not b.get("facing") is int or b.facing not in G.STEPS:return false
		var r:=front(s,site)
		if b.has("boxed"):
			if not is_same(b.boxed,true) or opening(s,site):return false
			continue
		if s.land.get(r)!="" or G.occupied(s,r):return false
		if s.roads.has(r) and not s.markers.has(r):return false
	return true

# Authored districts are surveyed after all their roads are laid. Prefer
# an opening onto a flag and a front facade when several serve equally.
static func district(s: Dictionary, site: int) -> int:
	var best:=-1
	var face:=G.SIDE
	for step in PREFERENCE:
		var r: int=site+step
		if G.occupied(s,r) or s.land.get(r)!="":continue
		var score:=2 if s.markers.has(r) else (1 if s.roads.has(r) else 0)
		if score>best:
			best=score
			face=step
	return face

static func survey(s: Dictionary) -> void:
	for site in s.sites:
		var b:Dictionary=s.sites[site]
		if not s.roads.has(front(s,site)):
			b.facing=district(s,site)
		var r:=front(s,site)
		assert(s.roads.has(r),str([b.kind,G.offset(site),G.offset(r)]))
		s.markers[r]=true

static func reserve(s: Dictionary) -> Dictionary:
	var cells:={}
	for site in s.sites:
		if s.sites[site].has("facing") and not s.sites[site].has("boxed"):cells[front(s,site)]=true
	# An allied village keeps the place of its flag as well.
	for cell in s.get("landmarks",{}):
		if s.landmarks[cell].has("facing"):cells[cell+s.landmarks[cell].facing]=true
	return cells

static func connected(s: Dictionary, linked: Dictionary, site: int) -> bool:
	if linked.has(site):return true
	if s.roads.has(site):return false
	for d in G.STEPS:
		var r: int=site+d
		if linked.has(r) and s.markers.has(r) and (not s.sites.has(site) or opens(s,site,r)):
			return true
	return false

# Leave reserved doorsteps available as endpoints even after the player
# removes their flag. Nobody can build over them or run a road across them.
static func ground(town) -> Dictionary:
	var clear:Dictionary=town.open_land.duplicate()
	for r in town.s.roads:clear.erase(r)
	for r in town.entrances:clear.erase(r)
	return clear

static func choices(town, cell: int, side: int) -> Array:
	var result:=[]
	for d in G.STEPS:
		if side!=AUTO and d!=side:continue
		var n: int=cell+d
		if not town.territory.has(n) or town.border.has(n) or not Lots.approach(town.s,cell,n) or not Lots.spacing(town.s,n):continue
		if town.s.markers.has(n) or (town.open_land.has(n) and not town.s.roads.has(n)):
			result.append(d)
	return result

# A manual placement still creates its flag. It can face a disconnected
# road or open space. Always return the door and the flag as two vertices.
static func plan(town, cell: int, auto_road: bool, side:=AUTO, kind:="") -> Array:
	var s: Dictionary=town.s
	if s.sites.has(cell):side=s.sites[cell].facing
	var options:=choices(town,cell,side)
	var size:=Lots.Plan.size_of(kind)
	var wide:=size>=Lots.Size.LARGE
	if wide:options=options.filter(func(d):return Lots.fits(town,cell,size,d))
	if options.is_empty():return []
	for d in options:
		if s.markers.has(cell+d) and town.linked.has(cell+d):
			return [cell,cell+d]
	if not auto_road:
		for d in options:
			if s.markers.has(cell+d):return [cell,cell+d]
		return [cell,cell+options[0]]
	var goals:={}
	for r in s.markers:
		if town.linked.has(r):goals[r]=true
	for cell_hall in G.halls(s):
		var hall:=front(s,cell_hall)
		if hall!=cell and not s.roads.has(hall):goals[hall]=true
	var empty:=ground(town)
	empty.erase(cell)
	# A disconnected flag can be chosen explicitly. Use it as the start
	# of the new spur, without making other existing roads passable.
	if wide:
		var best:=[]
		for face in options:
			var ground_for_road:=empty.duplicate()
			for n in Lots.wings(cell,size,face):ground_for_road.erase(n)
			var route:=G.path(cell+face,-1,ground_for_road,goals,false,{},null,s)
			if route and (not best or route.size()+1<best.size()):best=[cell]+route
		return best
	if options.size()==1:
		var mouth: int=cell+options[0]
		var path:=G.path(mouth,-1,empty,goals,false,{},null,s)
		return [cell]+path if path else []
	return G.path(cell,-1,empty,goals,false,{},null,s,options)

# Of these road points, the one where a flag gives the plot its road, or -1.
static func stop(town,cell:int,empty:Dictionary,goals:Dictionary) -> int:
	for d in G.STEPS:
		var n:int=cell+d
		if goals.has(n) and town.territory.has(n) and not town.border.has(n) and Lots.approach(town.s,cell,n):return n
	var doors:=choices(town,cell,AUTO)
	if not doors:return -1
	var left:=goals.duplicate()
	while left:
		var line:=G.path(cell,-1,empty,left,false,{},null,town.s,doors)
		if line.is_empty() or town.Roadworks.crosses(town.closing,line):return -1
		if line.size()>3:return line.back()
		left.erase(line.back())
	return -1

# Empty road plots are legal endpoints. A building endpoint is shorthand
# for its actual flag and cannot select a different wall by proximity.
static func road(town, first: int, last: int) -> Array:
	var s: Dictionary=town.s
	var a:=front(s,first) if s.sites.has(first) else first
	var b:=front(s,last) if s.sites.has(last) else last
	if s.sites.get(first,{}).has("boxed") and not s.roads.has(a):return []
	if s.sites.get(last,{}).has("boxed") and not s.roads.has(b):return []
	var line:=G.path(a,b,ground(town),{},false,{},null,s)
	if line:
		if a!=first:line.push_front(first)
		if b!=last:line.push_back(last)
	return line
