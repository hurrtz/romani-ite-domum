extends RefCounted

# War between towns on one island (RttR figures/nofAttacker.cpp and
# buildings/nobMilitary.cpp). An army walks to one building. Everybody in
# there comes out to fight, man against man, and whoever is beaten is dead.
# With nobody left inside, the attackers move in and the border follows
# them, and what stands behind it is theirs (charter.gd). The founding Hall is
# the town: once an enemy soldier is inside, the town has fallen, and the Hall
# with all it holds belongs to the enemy (owner, 2026-12-26).
const Party=preload("expedition.gd")
const Research=preload("research.gd")
const Skirmish=preload("skirmish.gd")
const Clash=Skirmish.Clash
const Mettle=Skirmish.Mettle
const G=Party.G
const Watch=Party.Watch
const Ground=preload("terrain.gd")
const Frontier=preload("frontier.gd")
const Downfall=preload("downfall.gd")
# How long a rival leaves the others alone at first: 45, 30 and 18 minutes
# at normal speed. RttR has no such rule, but here the Halls lie so close
# together that the first watchtower is within reach of the enemy.
const DELAY:=[9000,6000,3600]
# Or as the island was opened: at once, after one hour, after two, never.
const PEACE:=[0,-1,12000,24000,1<<40]
static func peace(s:Dictionary) -> int:
	var choice:int=s.options.get("truce",1)
	return DELAY[s.level] if choice==1 else PEACE[choice]

# How long it rests between two attacks. RttR: 2500, 750 and 100 game frames
# (ai/aijh/AIPlayerJH.cpp:176-191).
const REST:=[417,125,17]
# A Hall is attacked once this part of its defenders' number can march.
const WAVE:=3
# From the last spot of the fight to the door.
const ENTER:=9
# Whoever comes to a gate where others already fight waits this far away.
const BEHIND:=3.
# From how far garrisons help each other (nofAttacker.cpp:533).
const AID:=14
const Artifacts:=preload("artifacts.gd")
# What stands in the yard of a garrison after a cattle raid (research.gd).
const CATTLE:=2
# So many stay in a Hall they have taken, as in a fortress.
const KEEPERS:="citadel"

static func name_of(s:Dictionary) -> String:
	return Frontier.Peoples.NAMES[s.culture]+" "+str(s.get("seat",0)) if s.has("seat") else "Your town"

# A building nobody has moved into yet holds no land and is no target.
static func valid_target(enemy,cell:int) -> bool:
	if enemy.s.has("lost"):return false
	var b:Dictionary=enemy.s.sites.get(cell,{})
	return G.hall(enemy.s,cell) or (b.has("beds") and b.ready and not b.closing and b.has("secured"))

static func target(players:Array,cell:int):
	for t in players:
		if t.s.sites.has(cell):return t
	return null

# Flood from the defender's gate once. Columns depart through their own
# flags and may walk along either side's roads, never through buildings.
static func paths(town,gate:int,flags:Dictionary) -> Dictionary:
	var s:Dictionary=town.s
	var queue:=[gate]
	var next:={gate:-1}
	var depth:={gate:0}
	var result:={}
	for n in queue:
		if flags.has(n):
			for post in flags[n]:
				var route:=[post,n]
				while route.back()!=gate:route.append(next[route.back()])
				result[post]=route
			flags.erase(n)
			if not flags:break
		if depth[n]>=Party.MAX_WALK-1:continue
		for d in G.STEPS:
			var p:int=n+d
			if next.has(p) or not s.land.has(p) or s.land[p] in ["rock","field","gate","cairn"]:continue
			if s.sites.has(p) or town.footprints.has(p) or s.foreign.get(p,false) or s.get("burns",{}).has(p):continue
			if Party.Atlas.blocks(s,p) or not Ground.crossing(s,n,p) or not Ground.passable(s,p):continue
			next[p]=n
			depth[p]=depth[n]+1
			queue.append(p)
	return result

static func pool(town,enemy,cell:int) -> Dictionary:
	var s:Dictionary=town.s
	var troops:={"ids":[],"paths":{},"reason":""}
	if enemy==null or enemy==town or not town.sees(cell) or not valid_target(enemy,cell):
		troops.reason="Find an enemy Hall or garrison in sight."
	elif s.has("lost"):troops.reason="Your Hall has fallen."
	if troops.reason:return troops
	var flags:={}
	var eligible:={}
	for post in s.sites:
		var b:Dictionary=s.sites[post]
		if not b.has("beds") or not b.ready or b.closing or Watch.invited(s,post) or Watch.fighting(s,post):continue
		var amount:=Party.force_size(s,post,cell)
		if not amount or Watch.incoming(s,post):continue
		eligible[post]=Party.muster(s,post).slice(0,amount)
		var flag:int=town.front(post)
		if not flags.has(flag):flags[flag]=[]
		flags[flag].append(post)
	if flags:
		troops.paths=paths(town,enemy.front(cell),flags)
		for post in troops.paths:troops.ids.append_array(eligible[post])
		troops.ids.sort_custom(func(a,b):
			var one:=Clash.health(s.guards[a])
			var two:=Clash.health(s.guards[b])
			return one>two if one!=two else a<b)
	if not troops.ids:troops.reason="Staff a nearby garrison and raise the attacking share in Military settings."
	return troops

# Everybody who fights for a building: those inside and those who have come
# to help. The strongest come out first.
static func defence(enemy,cell:int) -> Array:
	var guards:Array=enemy.s.guards
	var ids:=Watch.present(enemy.s,cell).map(func(g):return g.id)
	for m in enemy.s.get("marches",[]):
		if m.choice=="aid" and m.cell==cell and m.stage=="help":ids.append_array(m.crew.filter(func(id):return not guards[id].has("dead")))
	ids.sort_custom(func(a,b):
		var one:=Clash.health(guards[a])
		var two:=Clash.health(guards[b])
		return one>two if one!=two else a<b)
	return ids

# How likely these soldiers take that building from those inside now, and
# from those who come to help. Rivals count only those inside, as in RttR.
static func chance(town,crew:Array,enemy,cell:int,helpers:=[]) -> float:
	var there:Array=defence(enemy,cell)+helpers
	return Clash.chance(maxi(1,Clash.force(town.s,crew)-int(Research.has(enemy.s,"crossbows"))),Clash.force(enemy.s,there),Mettle.share(town.s,cell,Mettle.peoples(town.s,crew),Mettle.peoples(enemy.s,there),enemy.cosy.has(cell)))

# What the weather and the ground do to both sides there.
static func reasons(town,crew:Array,enemy,cell:int,helpers:=[]) -> Array:
	return Mettle.reasons(town.s,cell,Mettle.peoples(town.s,crew),Mettle.peoples(enemy.s,defence(enemy,cell)+helpers),enemy.cosy.has(cell))

static func send(town,enemy,cell:int,count:int,weak:=false) -> String:
	var troops:=pool(town,enemy,cell)
	if troops.reason:return troops.reason
	if count<1 or count>troops.ids.size():return "Choose how many soldiers should march."
	var s:Dictionary=town.s
	if weak:troops.ids.reverse()
	var crew:Array=troops.ids.slice(0,count)
	var columns:={}
	var groups:=Party.groups(s,crew)
	for post in groups:
		var path:Array=troops.paths[post]
		columns[post]=Research.hasten(s,{"post":post,"route":path,"grades":Party.Waytimes.profile(s,path),"crew":groups[post]})
	if not s.has("marches"):s.marches=[]
	s.marches.append({"choice":"battle","cell":cell,"crew":crew,"columns":columns,"stage":"out","elapsed":0,"started":s.tick})
	for id in crew:s.guards[id].away=true
	enemy.notice("Watch",cell,"%s is marching on your %s with %s."%[name_of(s),town.Book.NAMES[enemy.s.sites[cell].kind].to_lower(),town.Book.numbered(count,"soldier")],"border")
	town.notice("Watch",cell,"%s set out against %s."%[town.Book.numbered(count,"soldier"),name_of(enemy.s)])
	return ""

# RttR AIPlayerJH::TryToAttack: a Hall without guards first, otherwise any
# building in sight. The harder the rival, the better the odds it asks for.
# A Hall is worn down in waves: RttR does not count its defenders at all, but
# a third of their number has to be there, or soldiers would leave singly.
static func raid(town,players:Array) -> void:
	var s:Dictionary=town.s
	if s.tick<maxi(peace(s),s.get("regroup",0)) or s.tick%16!=s.seat*3:return
	s.regroup=s.tick+REST[s.level]
	var targets:=[]
	for other in players:
		if other==town:continue
		for n in other.s.sites:
			if not town.sees(n) or not valid_target(other,n):continue
			var open:bool=G.hall(other.s,n) and defence(other,n).is_empty()
			targets.append([0 if open else 1+posmod(hash([s.seed,s.tick,s.seat,n]),1000),n,other])
	targets.sort_custom(func(a,b):return a[0]<b[0])
	for offer in targets.slice(0,6):
		var troops:=pool(town,offer[2],offer[1])
		if not troops.ids:continue
		var wave:bool=G.hall(offer[2].s,offer[1]) and troops.ids.size()*WAVE>=defence(offer[2],offer[1]).size()
		if not wave and chance(town,troops.ids,offer[2],offer[1])<[.1,.3,.6][s.level]:continue
		send(town,offer[2],offer[1],troops.ids.size())
		return

# Whoever is still on the way turns round where they are.
static func turn_back(town,m:Dictionary) -> void:
	if m.stage=="out":
		for post in m.columns:
			var column:Dictionary=m.columns[post]
			var walked:=Party.distance(Party.column(m,post),0.)
			column.route=column.route.slice(0,maxi(2,ceili(walked)+1))
			column.grades=Party.Waytimes.profile(town.s,column.route)
	m.stage="back"
	m.elapsed=0
	m.erase("fight")

# Nothing is left to attack.
static func give_up(town,m:Dictionary) -> void:
	if m.has("fight"):Skirmish.over(m.fight,[Skirmish.side(town,m.crew)],town.s.tick)
	turn_back(town,m)

# Who is left walks on in the columns they came with.
static func muster(m:Dictionary) -> void:
	for post in m.columns.keys():
		m.columns[post].crew=m.columns[post].crew.filter(func(id):return id in m.crew)
		if not m.columns[post].crew:m.columns.erase(post)

static func assailed(players:Array,cell:int,but:Dictionary) -> bool:
	return players.any(func(t):return t.s.get("marches",[]).any(func(m):return not is_same(m,but) and m.cell==cell and m.stage in ["meet","enter"]))

static func tick(world,town,players:Array) -> void:
	var s:Dictionary=town.s
	for m in s.get("marches",[]).duplicate():
		march(world,town,m,players)
		if not town in players or not s.has("marches"):return
	if s.has("marches") and not s.marches:s.erase("marches")

# Which buildings have an enemy at the gate. They keep their people inside.
# When a town falls, whoever fights at another of its gates goes home.
static func alarm(players:Array) -> void:
	for t in players:
		for m in t.s.get("marches",[]):
			var enemy=target(players,m.cell)
			if m.has("fight") and (enemy==null or enemy==t or not valid_target(enemy,m.cell)):give_up(t,m)
	dismiss(players)
	var cells:={}
	for t in players:
		for m in t.s.get("marches",[]):
			if m.stage in ["meet","enter"]:cells[m.cell]=true
	for t in players:
		var here:={}
		for n in cells:
			if t.s.sites.has(n):here[n]=true
		if here:t.s.under_attack=here
		else:t.s.erase("under_attack")

static func march(world,town,m:Dictionary,players:Array) -> void:
	var s:Dictionary=town.s
	if m.stage=="back":
		m.elapsed+=1
		if m.elapsed>=Party.duration(m):home(town,m)
		return
	if m.choice=="aid":
		assist(world,town,m,players)
		return
	var enemy=target(players,m.cell)
	if enemy==null or enemy==town or not valid_target(enemy,m.cell):
		give_up(town,m)
		return
	if m.stage=="out":
		var length:=Party.duration(m)
		if not m.has("called") and length-m.elapsed<=aid(enemy.s)*Party.TILE_TICKS:
			m.called=true
			summon(enemy,m.cell,m.crew.size())
		if m.elapsed>=length-BEHIND*Party.TILE_TICKS and assailed(players,m.cell,m):return
		m.elapsed+=1
		if m.elapsed<length:return
		m.stage="meet"
		m.elapsed=0
		m.fight=Skirmish.fresh()
		for column in m.columns.values():Skirmish.gather(world,column.route[-1],m.fight,-1,column.crew,column.route[-2])
		for id in m.crew:s.guards[id].outside=true
		return
	m.elapsed+=1
	var a:=Skirmish.side(town,m.crew)
	var b:=Skirmish.side(enemy,defence(enemy,m.cell))
	if m.stage=="enter":
		if b.crew:
			m.stage="meet"
			m.elapsed=0
		elif m.elapsed>=ENTER:
			Skirmish.over(m.fight,[a],world.s.tick)
			take(world,town,enemy,m,players)
		return
	var state:=Skirmish.step(world,enemy.front(m.cell),m.fight,a,b,Skirmish.room(enemy.s.sites[m.cell].kind),world.s.tick,m.cell,enemy.cosy.has(m.cell))
	muster(m)
	if state>0:
		Skirmish.over(m.fight,[b],world.s.tick)
		s.marches.erase(m)
		enemy.notice("Watch",m.cell,"Your soldiers held the %s."%town.Book.NAMES[enemy.s.sites[m.cell].kind].to_lower(),"victory")
		town.notice("Watch",m.cell,"The attack on %s has failed. Nobody is coming back."%name_of(enemy.s),"defeat")
	elif state<0:
		m.stage="enter"
		m.elapsed=0

# The war horn calls neighbours from further away.
static func aid(s:Dictionary) -> int:
	return Artifacts.AID if Artifacts.has(s,Artifacts.CARNYX) else AID

# Garrisons send help to a building under attack (nofAttacker.cpp:519-570):
# one soldier for each attacker as far as the settings allow, from the
# nearest first. The last one stays, and founding Halls send nobody. In RttR
# each walks up to an attacker on the way. Our fights are all at the gate,
# so they go there. → who comes from where
static func willing(town,cell:int,attackers:int) -> Dictionary:
	var s:Dictionary=town.s
	var reach:=aid(s)
	var posts:Array=s.sites.keys().filter(func(n):
		var b:Dictionary=s.sites[n]
		return n!=cell and b.has("beds") and b.ready and not b.closing and not b.has("captor") and G.hops(n,cell)<=reach and not Watch.fighting(s,n) and not Watch.incoming(s,n) and not Watch.invited(s,n))
	posts.sort_custom(func(a,b):
		var one:=G.hops(a,cell)
		var two:=G.hops(b,cell)
		return one<two if one!=two else a<b)
	var left:int=attackers*(2 if Research.has(s,"shields") else 1)*Watch.Command.setting(s,"aid")/Watch.Command.SCALE.aid
	var result:={}
	for post in posts:
		var ready:=Party.muster(s,post)
		var crew:=ready.slice(0,mini(left,ready.size()-1))
		if not crew:continue
		result[post]=crew
		left-=crew.size()
	return result

static func summon(town,cell:int,attackers:int) -> void:
	var s:Dictionary=town.s
	var ready:=willing(town,cell,attackers)
	var flags:={}
	for post in ready:flags.get_or_add(town.front(post),[]).append(post)
	var ways:=paths(town,town.front(cell),flags) if flags else {}
	var m:={"choice":"aid","cell":cell,"crew":[],"columns":{},"stage":"out","elapsed":0,"started":s.tick}
	for post in ready:
		if ways.get(post,[]).size()<2:continue
		m.columns[post]=Research.hasten(s,{"post":post,"route":ways[post],"grades":Party.Waytimes.profile(s,ways[post]),"crew":ready[post]})
		m.crew.append_array(ready[post])
	if not m.crew:return
	for id in m.crew:s.guards[id].away=true
	if not s.has("marches"):s.marches=[]
	s.marches.append(m)
	town.notice("Watch",cell,"%s from the garrisons around will help the %s."%[town.Book.numbered(m.crew.size(),"soldier"),town.Book.NAMES[s.sites[cell].kind].to_lower()],"border")

# The army that is at a gate, or on its way there.
static func army_at(players:Array,town,cell:int,stages:Array) -> Dictionary:
	for t in players:
		if t==town:continue
		for m in t.s.get("marches",[]):
			if m.choice=="battle" and m.cell==cell and m.stage in stages:return m
	return {}

static func assist(world,town,m:Dictionary,players:Array) -> void:
	if m.stage=="help":return
	if not town.s.sites.has(m.cell) or not army_at(players,town,m.cell,["out","meet","enter"]):
		turn_back(town,m)
		return
	var army:=army_at(players,town,m.cell,["meet","enter"])
	var length:=Party.duration(m)
	if not army and m.elapsed>=length-BEHIND*Party.TILE_TICKS:return
	m.elapsed+=1
	if m.elapsed<length:return
	m.stage="help"
	m.elapsed=0
	for column in m.columns.values():Skirmish.gather(world,column.route[-1],army.fight,1,column.crew,column.route[-2])
	for id in m.crew:town.s.guards[id].outside=true

# After every tick: those who fell leave their party, and once the fight is
# over the others go home.
static func dismiss(players:Array) -> void:
	for t in players:
		var s:Dictionary=t.s
		for m in s.get("marches",[]).duplicate():
			if m.choice!="aid" or m.stage!="help":continue
			m.crew=m.crew.filter(func(id):return not s.guards[id].has("dead"))
			muster(m)
			if not m.crew:s.marches.erase(m)
			elif not army_at(players,t,m.cell,["meet","enter"]):
				for id in m.crew:s.guards[id].erase("outside")
				turn_back(t,m)
		if s.has("marches") and not s.marches:s.erase("marches")

# Back at their own gate, or at the place where it stood.
static func home(town,m:Dictionary) -> void:
	var s:Dictionary=town.s
	s.marches.erase(m)
	for post in m.columns:
		for id in m.columns[post].crew:
			var g:Dictionary=s.guards[id]
			g.erase("away")
			var b:Dictionary=s.sites.get(post,{})
			if g.station==post and b.has("beds") and b.ready and not b.closing:g.arrived=s.tick
			else:stranded(town,g,m.columns[post].route[1])
	town.reindex()

# Their building is gone. They look for the nearest warehouse. Whoever finds
# no way to one is lost.
static func stranded(town,g:Dictionary,at:int) -> void:
	g.erase("away")
	g.path=[]
	g.position=0.
	town.Warehouses.shelter(town,g,at)
	if g.path.size()<2:Clash.slay(town,g)

static func take(world,town,enemy,m:Dictionary,players:Array) -> void:
	if m.cell!=G.home(enemy.s):
		capture(town,enemy,m,players)
		return
	Downfall.fall(world,enemy,players,town)
	move_in(town,m,town.Research.quarters(town.s,KEEPERS))
	enemy.notice("Watch",m.cell,"%s has taken your Hall and everything in it. Your people flee."%name_of(town.s),"lost")
	town.notice("Watch",m.cell,"The Hall of %s is yours, with everything in it. Its people flee."%name_of(enemy.s),"won" if world==town and players.size()==1 else "victory")
	if town!=world and enemy!=world:world.notice("Watch",m.cell,"%s has fallen to %s."%[name_of(enemy.s),name_of(town.s)],"won" if players.size()==1 else "border")

# The first of them is inside. As many follow as there is room, and the
# others go home (nobMilitary.cpp:1075, 1216).
static func move_in(town,m:Dictionary,room:int) -> void:
	var s:Dictionary=town.s
	var inside:Array=m.crew.slice(0,room)
	for id in inside:
		var g:Dictionary=s.guards[id]
		for field in ["stand","away","arrived","outside"]:g.erase(field)
		g.station=m.cell
		if s.sites[m.cell].has("beds"):g.arrived=s.tick
	if s.sites[m.cell].has("beds"):Watch.settle(Watch.roster(s,m.cell))
	m.crew=m.crew.slice(inside.size())
	muster(m)
	if m.crew:turn_back(town,m)
	else:s.marches.erase(m)
	town.reindex()

# A garrison, or a Hall that is not the founding one of its town.
static func capture(town,enemy,m:Dictionary,players:Array) -> void:
	var s:Dictionary=town.s
	var cell:int=m.cell
	var kind:String=enemy.s.sites[cell].kind
	var held:Dictionary=enemy.territory
	var cells:Array=enemy.tenants(cell)
	if not cells:
		enemy.fall(cell)
		turn_back(town,m)
		return
	var passed:Dictionary=enemy.cede(cells)
	for n in passed:town.occupy(n,passed[n])
	if kind!="hall":
		s.sites[cell].secured=true
		if Research.has(s,"raid"):s.sites[cell].stock.cattle=CATTLE
	move_in(town,m,town.Research.quarters(s,KEEPERS if kind=="hall" else kind))
	enemy.notice("Watch",cell,"%s has taken your %s. The border has moved."%[name_of(s),town.Book.NAMES[kind].to_lower()],"defeat")
	town.notice("Watch",cell,"Your soldiers have taken the %s of %s%s."%[town.Book.NAMES[kind].to_lower(),name_of(enemy.s)," and two cattle" if s.sites[cell].stock.has("cattle") and Research.has(s,"raid") and kind!="hall" else ""],"victory")
	if cells.size()>1:town.won(cells.slice(1))
	Frontier.reconcile(players,[enemy,held])
