extends RefCounted

const Village=preload("../core/village.gd")
const G=Village.G
const Doors=Village.Entrances
const Store=Village.Relay.FlagStore
const Party=preload("../core/expedition.gd")
const Hunt=preload("../core/hunter.gd")
const Founders=preload("founders.gd")

# Prior to v7 a single frontage could serve every street around a
# building. Prefer a connected opening that people are already using.
static func choose(s: Dictionary, site: int, linked: Dictionary, use: Dictionary) -> int:
	var best:=-1
	var side:=0
	for d in [G.SIDE,1,-1,-G.SIDE]:
		var n: int=site+d
		if s.land.get(n)!="" or s.sites.has(n) or s.plots.has(n) or Village.Landmarks.blocks(s,n):continue
		if s.roads.has(n) and not s.markers.has(n):continue
		var score:=0
		if s.markers.has(n):
			score=10
			if linked.has(n):score+=100
			if site!=G.HOME:score+=mini(50,use.get(G.edge(site,n),0))
		if score>best:
			side=d
			best=score
	return side

static func count(use: Dictionary, path: Array) -> void:
	for i in range(1,path.size()):
		var key:=G.edge(path[i-1],path[i])
		use[key]=use.get(key,0)+1

# Old streets could meet by walking through the Hall. Where that was
# the only link, join the old flags around the perimeter of the building.
static func reconnect(town, previous: Dictionary) -> bool:
	var s: Dictionary=town.s
	var graph:=Village.Sections.new(s)
	if not graph.complete:return false
	var linked:=G.connected(s.roads,graph.owner)
	for d in G.STEPS:
		var r: int=G.HOME+d
		if not previous.has(r) or not s.markers.has(r) or linked.has(r):continue
		var goals:={}
		for n in s.markers:
			if linked.has(n):goals[n]=true
		var clear:={}
		for n in s.land:
			if s.land[n]=="" and not s.sites.has(n) and not s.roads.has(n) and not s.plots.has(n) and not Village.Landmarks.blocks(s,n):
				clear[n]=true
		var plan:=G.path(r,-1,clear,goals,false,{},null,s)
		if plan.is_empty():return false
		Village.Streets.lay(s,plan)
		graph=Village.Sections.new(s)
		if not graph.complete:return false
		linked=G.connected(s.roads,graph.owner)
	town.sections=graph
	town.linked=linked
	return true

static func intact(town, path: Array, from:=0) -> bool:
	for i in range(from+1,path.size()):
		if i<path.size()-1 and town.s.sites.has(path[i]):return false
		if not town.sections.owner.has(G.edge(path[i-1],path[i])):return false
	return true

# Preserve valid trips verbatim. On an obsolete route, keep a person
# at the closest point of the replacement road to the same destination.
static func redirect(town, p: Dictionary) -> bool:
	if not p.path or intact(town,p.path):return true
	var path: Array=town.route(p.path.front(),p.path.back())
	if path.size()<2:
		# A previous version tore up roads while people were still on
		# their way back. That former street can no longer be followed.
		if p.get("phase")!="back":return false
		if p.home!=G.HOME: Village.Residents.home(town.s,p)
		else:
			p.phase="idle"
			p.site=-1
			p.path=[]
			p.position=0.
			p.erase("reversing")
		return true
	var here:=G.point(p.path,p.position)
	var best:=INF
	for i in range(1,path.size()):
		var a:=G.pos(path[i-1])
		var v:=G.pos(path[i])-a
		var t:=clampf((here-a).dot(v)/v.length_squared(),0.,1.)
		var d:=here.distance_squared_to(a+t*v)
		if d<best:
			p.position=minf(i-1+t,path.size()-1.0001)
			best=d
	p.path=path
	return true

# Keep street crews and their physical loads on every unaffected edge.
# Finish a shift on a former doorway at its flag. A grounded unit keeps
# its slot, a parcel in hand can use a spare place or its original shelf.
static func release(town, p: Dictionary, obsolete: bool) -> void:
	var s:Dictionary=town.s
	for id in p.get("staff",[]):
		var member:Dictionary=s.people[id]
		member.phase="ready"
		member.since=s.tick
	if p.has("pack"):
		var mule:Dictionary=s.mules[p.pack]
		if mule.phase=="carry":mule.phase="ready"
		if obsolete:Village.PackTrains.release(town,p)
	for field in ["called","trip","staff","post"]:p.erase(field)
	p.job=-1
	p.extra=-1
	p.loaded=false
	p.wait=0
	p.velocity=0.
	p.position=0.

static func cargo(town) -> bool:
	var s:Dictionary=town.s
	var affected:={}
	for key in s.freight:
		var q:Dictionary=s.freight[key]
		if not intact(town,q.path,q.cursor):
			affected[key]=true
	for p in s.carriers:
		var obsolete:=not intact(town,p.line)
		if not obsolete and not affected.has(p.job) and not affected.has(p.extra):continue
		for key in [p.job,p.extra]:
			if key<0:continue
			s.freight[key].runner=-1
			s.freight[key].erase("lift")
			s.freight[key].erase("berth")
			affected[key]=true
		release(town,p,obsolete)
	# Count unaffected arrivals and grounded goods first. Changing routes
	# never grants a ninth ground place on a busy old street.
	var seats:={}
	for q in s.freight.values():
		var stop:int=-1
		if q.has("slot"):stop=q.path[q.cursor]
		if stop>=0:seats[stop]=seats.get(stop,0)+1
		if q.runner<0:continue
		var lane:Dictionary=s.carriers[q.runner]
		stop=Store.target(Store.track(lane),lane.forward)
		if s.markers.has(stop):seats[stop]=seats.get(stop,0)+1
	for key in affected:
		var q:Dictionary=s.freight[key]
		var via:int=q.path[q.cursor]
		if q.aboard and s.markers.has(via) and (q.has("slot") or seats.get(via,0)<Store.CAPACITY):
			var rest:Array=town.route(via,q.to)
			if not rest:return false
			q.path=q.path.slice(0,q.cursor)+rest
			if not q.has("slot"):
				Store.put_down(s,q)
				seats[via]=seats.get(via,0)+1
		else:
			if q.aboard:Founders.rebook(s,q)
			q.path=town.route(q.from,q.to)
			if q.path.size()<3:return false
	return true

# The previous escort might have left through a wall. Move only that
# itinerary to the new gate, preserving the fraction already walked.
static func party(s:Dictionary) -> bool:
	var m:Dictionary=s.mission
	if not m or Party.passage(s,m):return true
	var trail:=Party.route(s,m.post,m.cell)
	if not trail:return false
	if m.stage in ["out","back"]:
		var progress:float=float(m.elapsed)/((m.route.size()-1)*Party.TILE_TICKS)
		m.elapsed=floori(progress*(trail.size()-1)*Party.TILE_TICKS)
	m.route=trail
	return true

# An old foundation could interrupt an active trail. Keep the same stage
# and fraction of the swing, walk or planting cycle on an open detour.
static func field(s:Dictionary, cell:int, b:Dictionary, action:String, work) -> void:
	var job:Dictionary=b[action]
	if not job.trail.slice(1).any(func(n):return s.sites.has(n)):return
	var path:Array=Village.Trails.woods(s,cell).get(job.trail[-1],[])
	if not path:
		# No possible return. Release the claim for another shift. No
		# unearned goods enter stock and planted saplings keep growing.
		if action=="hunt":
			var animal:Dictionary=s.wildlife[job.animal]
			animal.erase("hunter")
			animal.next=s.tick+10
		b.erase(action)
		b.progress=0.
		return
	var before:Array=work.times(job)
	var stage:int=work.phase(job,b.progress)
	var start:float=before[stage-1] if stage else 0.
	var ratio:=clampf(inverse_lerp(start,before[stage],b.progress),0.,1.)
	job.trail=path
	if action=="harvest":job.turns=Village.Woodland.turns(b.facing,path[1]-cell)
	var after:Array=work.times(job)
	b.progress=lerpf(after[stage-1] if stage else 0.,after[stage],ratio)

static func upgrade(s: Dictionary) -> bool:
	var old:=Village.Sections.new(s)
	if not old.complete:return false
	var previous:=G.connected(s.roads,old.owner)
	var used:={}
	for person in s.people.values()+s.mules+s.guards:count(used,person.path)
	for q in s.freight.values():count(used,q.path.slice(q.cursor))
	for site in s.sites:
		var b:Dictionary=s.sites[site]
		if b.has("facing"):
			if not b.facing is int or b.facing not in G.STEPS:return false
			continue
		b.facing=choose(s,site,previous,used)
		if not b.facing:
			b.boxed=true
			b.facing=Doors.district(s,site)
	for site in s.sites:
		var b:Dictionary=s.sites[site]
		if b.has("harvest"):field(s,site,b,"harvest",Village.Woodland)
		if b.has("tending"):field(s,site,b,"tending",Village.Forester)
		if b.has("hunt"):field(s,site,b,"hunt",Hunt)
	var town:=Village.new()
	town.s=s
	if not reconnect(town,previous) or not cargo(town) or not party(s):return false
	for person in s.people.values()+s.mules+s.guards:
		if not redirect(town,person):return false
	town.reindex()
	return true
