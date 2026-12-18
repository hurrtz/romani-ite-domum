extends RefCounted

const Village=preload("../core/village.gd")
const G=Village.G
const Residents=Village.Residents
const Relay=Village.Relay
const Store=Relay.FlagStore
const Posts=Village.Posts

# Locate the new households on the old island itself. Avoid existing
# orders, trails, wildlife, landmarks and the scarce coastal plots.
static func protected(s: Dictionary) -> Dictionary:
	var reserved:=Village.Trails.crossings(s)
	for a in s.wildlife:
		for key in ["cell","from","home"]: reserved[a[key]]=true
	for b in s.sites.values():
		for job in ["harvest","hunt","tending"]:
			if b.has(job):
				for n in b[job].trail: reserved[n]=true
	return reserved

static func place(town, kind: String, preferred: int, reserved: Dictionary) -> bool:
	var s: Dictionary=town.s
	town.sections=Village.Sections.new(s)
	town.linked=G.connected(s.roads,town.sections.owner)
	var land: Dictionary=town.coverage()
	var goals:={}
	var empty:={}
	for cell in land:
		if s.roads.has(cell):
			if s.markers.has(cell) and town.linked.has(cell): goals[cell]=true
			continue
		if s.land[cell]!="" or s.sites.has(cell) or reserved.has(cell) or s.plots.has(cell) or s.landmarks.has(cell):
			continue
		empty[cell]=true
	for d in G.STEPS:
		if empty.has(G.HOME+d): goals[G.HOME+d]=true
	var best:=INF
	var site:=-1
	var plan:=[]
	for cell in empty:
		var path:=G.path(cell,-1,empty,goals)
		if path.size()<2: continue
		var distance:=G.offset(cell).distance_squared_to(G.offset(preferred))
		var score:=distance+3*path.size()+(180 if G.coast(s.land,cell) else 0)
		if cell==preferred: score-=10
		if score>=best: continue
		site=cell
		plan=path
		best=score
	if site<0: return false
	town.put(site,kind,true,false,plan[1]-site)
	s.sites[site].founding=true
	Village.Streets.lay(s,plan)
	return true

static func install(town) -> bool:
	var s: Dictionary=town.s
	var old:={}
	for b in s.sites.values():
		if b.has("founding"): old[b.kind]=true
		b.erase("builders")
		b.erase("hiring")
	s.erase("returning")
	var reserved:=protected(s)
	for entry in [["terrace",G.at(2,-2)],["court",G.at(2,-3)]]:
		if entry[0] in old or (entry[0]=="court" and s.get("mode")=="shore"): continue
		if not place(town,entry[0],entry[1],reserved):
			# A completely built-up district can already have ample homes.
			var population:=0
			for b in s.sites.values():
				if b.ready and not b.closing: population+=Village.Book.RESIDENTS.get(b.kind,0)
			if population<s.guards.size()+6: return false
	Residents.start(s)
	Residents.founders(s)
	Village.PackTrains.start(s)
	town.reindex()
	return true

# Old section workers had no identities. Only a team already carrying
# goods needs immediate replacements. Idle posts can hire normally.
static func crew(town, p: Dictionary, site: int) -> bool:
	var s: Dictionary=town.s
	var need:=Relay.hands(s,p)
	var post: Dictionary=Posts.host(s,town.sections,p)
	if post.crew.size()+need>3: post=p
	if post.crew.size()+need>3: return false
	var ids:=[]
	for member in s.people.values():
		if member.phase=="idle" and not s.sites[member.home].closing and town.connected(member.home):
			ids.append(member.id)
			if ids.size()==need: break
	if ids.size()!=need: return false
	p.post=site
	p.staff=ids
	p.called=p.get("called",maxi(0,s.tick-Relay.ASSEMBLE_TICKS))
	for id in ids:
		var person: Dictionary=s.people[id]
		person.duty="flag"
		person.role=Village.Trades.CARRIER
		person.site=site
		person.phase="carry"
		person.seat=post.crew.size()
		person.rank=ids.find(id)
		person.last_lane=p.badge
		post.crew.append(id)
	if p.mule: s.mules[p.pack].phase="carry"
	return true

static func rebook(s: Dictionary, q: Dictionary) -> void:
	# Very old flags allowed unlimited quantities. If the last reached
	# plot has no space, put that unit back in the original reservation.
	var bag: Dictionary=s.sites[q.from].stock
	bag[q.good]=bag.get(q.good,0)+1
	q.aboard=false
	q.cursor=0
	q.runner=-1

static func transport(town) -> void:
	var s: Dictionary=town.s
	var issued:=0
	var saddles: int=s.get("rigged",0)
	var occupied:={}
	# Goods already on the ground have the first claim on those places.
	for q in s.freight.values():
		q.erase("slot")
		q.erase("berth")
		if Store.grounded(s,q):
			if q.runner>=0: q.runner=-1
			var stop: int=q.path[q.cursor]
			if s.markers.has(stop):
				if occupied.get(stop,0)>=Store.CAPACITY: rebook(s,q)
				else: occupied[stop]=occupied.get(stop,0)+1
	for p in s.carriers:
		var stop:=Store.target(p.line,p.forward)
		var site: int=Posts.station(p) if Posts.road(s,p) else p.line.front()
		if p.mule:
			var a: Dictionary=s.mules[issued]
			p.pack=issued
			issued+=1
			a.phase="ready"
			a.site=site
			a.tack=p.get("harness",false)
			if a.tack: saddles-=1
		var size:=1+int(p.extra>=0)
		var room: bool=not s.markers.has(stop) or occupied.get(stop,0)+size<=Store.CAPACITY
		if p.loaded and room and crew(town,p,site):
			occupied[stop]=occupied.get(stop,0)+size
			continue
		for key in [p.job,p.extra]:
			if key<0: continue
			var q: Dictionary=s.freight[key]
			q.runner=-1
			var from: int=q.path[q.cursor]
			if p.loaded and s.markers.has(from):
				if occupied.get(from,0)>=Store.CAPACITY: rebook(s,q)
				else: occupied[from]=occupied.get(from,0)+1
		p.job=-1
		p.extra=-1
		p.erase("called")
		p.wait=0
		p.loaded=false
		p.velocity=0.0
	for q in s.freight.values():
		if Store.grounded(s,q): Store.put_down(s,q)
	for a in s.mules:
		if saddles<=0: break
		if not a.tack:
			a.tack=true
			saddles-=1
			for p in s.carriers:
				if p.get("pack")==a.id: p.harness=true

static func upgrade(s: Dictionary) -> bool:
	if s.has("people"): return true
	if s.team>G.COUNT*8 or s.has("cuts"): return false
	for p in s.carriers:
		if p.has("staff") or p.has("pack") or p.has("post"): return false
	var town:=Village.new()
	town.s=s
	if not install(town): return false
	transport(town)
	return true
