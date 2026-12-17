extends RefCounted

const Residents = preload("residents.gd")
const G = Residents.G

static func start(s: Dictionary) -> void:
	s.mules=[]
	for i in s.team: add(s)

static func add(s: Dictionary) -> void:
	s.mules.append({"id":s.mules.size(),"home":G.HOME,"site":-1,"phase":"idle","path":[],
		"position":0.0,"since":s.tick,"tack":false})

static func assign_to(town, p: Dictionary, animal: Dictionary, site: int) -> void:
	p.pack=animal.id
	animal.site=site
	Residents.leave(town.s,animal,"out",town.route(G.HOME,site))

static func release(town, p: Dictionary) -> void:
	var animal: Dictionary=town.s.mules[p.pack]
	assert(animal.phase!="carry")
	Residents.recall(town,animal)
	if animal.phase=="idle":
		animal.site=-1
	p.mule=false
	p.erase("pack")
	p.erase("hitched")
	p.erase("harness")

static func advance(town) -> void:
	var s: Dictionary=town.s
	for animal in s.mules:
		if animal.path.is_empty():
			continue
		animal.position=Residents.distance(s,animal,1.0,1.7)
		if animal.position<animal.path.size()-1:
			continue
		animal.path=[]
		animal.position=0.0
		animal.since=s.tick
		if animal.phase=="back":
			animal.phase="idle"
			animal.erase("reversing")
			animal.site=-1
		else:
			animal.phase="ready"
	for p in s.carriers:
		hitch(s,p)

# A mule may arrive while the last foot crew is still putting down
# its load. Whichever finishes second completes the handover.
static func hitch(s: Dictionary,p: Dictionary) -> void:
	if not p.has("pack") or p.mule or p.has("staff"):
		return
	var animal: Dictionary=s.mules[p.pack]
	if animal.phase=="ready":
		p.mule=true
		p.hitched=s.tick
		if animal.tack:
			p.harness=true

static func longest(a: Dictionary,b: Dictionary) -> bool:
	if a.line.size()==b.line.size():
		return a.id<b.id
	return a.line.size()>b.line.size()

static func assign(town) -> void:
	var s: Dictionary=town.s
	var available: Array=s.mules.filter(func(m):return m.phase=="idle")
	var reserve := 0
	if s.mission.get("choice")=="caravan" and s.mission.stage=="packing":
		reserve=town.missing(s.mission.post,true).get("mule",0)
	var waiting:=[]
	for p in s.carriers:
		if p.has("pack") or not town.linked.has(p.line.front()) or town.Roadworks.crosses(town.closing,p.line) or not town.open_trip(G.HOME,p.line.front()):
			continue
		for i in range(1,p.line.size()):
			if s.fortified.has(G.edge(p.line[i-1],p.line[i])):
				waiting.append(p)
				break
	waiting.sort_custom(longest)
	for p in waiting:
		if available.is_empty():
			if town.available(G.HOME,"mule")<=reserve:
				break
			s.sites[G.HOME].stock.mule-=1
			s.team+=1
			add(s)
			available.append(s.mules.back())
		var base: int=p.line.front()
		var end: int=p.line.back()
		if s.posts.has(end) and (s.posts[base].quota==0 or (s.posts[end].quota!=0 and town.journey(G.HOME,end).time<town.journey(G.HOME,base).time)):
			base=end
		assign_to(town,p,available.pop_front(),base)
	fit(town)

# A saddle stays with its animal when the road disappears. The pair
# walks to another flag together once it has reached the Hall.
static func fit(town) -> void:
	var s: Dictionary=town.s
	if not town.amount(G.HOME,"harness"):
		return
	var teams: Array=s.carriers.filter(func(p):return p.has("pack") and not s.mules[p.pack].tack)
	teams.sort_custom(longest)
	for p in teams:
		if town.available(G.HOME,"harness")<=0:
			break
		s.sites[G.HOME].stock.harness-=1
		s.rigged=s.get("rigged",0)+1
		s.mules[p.pack].tack=true
		if p.mule:
			p.harness=true
