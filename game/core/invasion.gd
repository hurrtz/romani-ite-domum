extends RefCounted

# War between towns on one island (RttR figures/nofAttacker.cpp and
# buildings/nobMilitary.cpp). An army walks to one building. Everybody in
# there comes out to fight, man against man, and whoever is beaten is dead.
# With nobody left inside, the attackers move in and the border follows
# them. The founding Hall is the town: once an enemy soldier is inside, all
# of it burns (owner, 2026-12-24).
const Party=preload("expedition.gd")
const Skirmish=preload("skirmish.gd")
const Clash=Skirmish.Clash
const G=Party.G
const Watch=Party.Watch
const Ground=preload("terrain.gd")
const Frontier=preload("frontier.gd")
const Downfall=preload("downfall.gd")
# How long a rival arms before the first attack, and between two of them.
# RttR rests 2500, 750 and 100 game frames (ai/aijh/AIPlayerJH.cpp:176-191).
const DELAY:=[2400,1600,950]
const WAVE:=3
const REST:=[417,125,17]
# From the last spot of the fight to the door.
const ENTER:=9
# Whoever comes to a gate where others already fight waits this far away.
const BEHIND:=3.

static func name_of(s:Dictionary) -> String:
	return Frontier.Peoples.NAMES[s.culture]+" "+str(s.get("seat",0)) if s.has("seat") else "Your town"

# A building nobody has moved into yet holds no land and is no target.
static func valid_target(enemy,cell:int) -> bool:
	if enemy.s.has("lost"):return false
	var b:Dictionary=enemy.s.sites.get(cell,{})
	return cell==G.home(enemy.s) or (b.has("beds") and b.ready and not b.closing and b.has("secured"))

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
			if next.has(p) or not s.land.has(p) or s.land[p] in ["rock","field","gate"]:continue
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

# The strongest come out first.
static func defence(enemy,cell:int) -> Array:
	var guards:Array=enemy.s.guards
	var ids:=Watch.present(enemy.s,cell).map(func(g):return g.id)
	ids.sort_custom(func(a,b):
		var one:=Clash.health(guards[a])
		var two:=Clash.health(guards[b])
		return one>two if one!=two else a<b)
	return ids

# How likely these soldiers take that building from those inside now.
static func chance(town,crew:Array,enemy,cell:int) -> float:
	return Clash.chance(Clash.force(town.s,crew),Clash.force(enemy.s,defence(enemy,cell)))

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
		columns[post]={"post":post,"route":path,"grades":Party.Waytimes.profile(s,path),"crew":groups[post]}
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
	if s.tick<maxi(DELAY[s.level],s.get("regroup",0)) or s.tick%16!=s.seat*3:return
	s.regroup=s.tick+REST[s.level]
	var targets:=[]
	for other in players:
		if other==town:continue
		for n in other.s.sites:
			if not town.sees(n) or not valid_target(other,n):continue
			var open:bool=n==G.home(other.s) and defence(other,n).is_empty()
			targets.append([0 if open else 1+posmod(hash([s.seed,s.tick,s.seat,n]),1000),n,other])
	targets.sort_custom(func(a,b):return a[0]<b[0])
	for offer in targets.slice(0,6):
		var troops:=pool(town,offer[2],offer[1])
		if not troops.ids:continue
		var wave:bool=offer[1]==G.home(offer[2].s) and troops.ids.size()*WAVE>=defence(offer[2],offer[1]).size()
		if not wave and chance(town,troops.ids,offer[2],offer[1])<[.1,.3,.6][s.level]:continue
		send(town,offer[2],offer[1],troops.ids.size())
		return

static func turn_back(m:Dictionary) -> void:
	m.stage="back"
	m.elapsed=0
	m.erase("fight")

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
static func alarm(players:Array) -> void:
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
	var enemy=target(players,m.cell)
	if enemy==null or enemy==town or not valid_target(enemy,m.cell):
		if m.has("fight"):Skirmish.over(m.fight,[Skirmish.side(town,m.crew)],world.s.tick)
		turn_back(m)
		return
	if m.stage=="out":
		var length:=Party.duration(m)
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
	var state:=Skirmish.step(world,enemy.front(m.cell),m.fight,a,b,Skirmish.room(enemy.s.sites[m.cell].kind),world.s.tick)
	muster(m)
	if state>0:
		Skirmish.over(m.fight,[b],world.s.tick)
		s.marches.erase(m)
		enemy.notice("Watch",m.cell,"Your soldiers held the %s."%town.Book.NAMES[enemy.s.sites[m.cell].kind].to_lower(),"victory")
		town.notice("Watch",m.cell,"The attack on %s has failed. Nobody is coming back."%name_of(enemy.s),"defeat")
	elif state<0:
		m.stage="enter"
		m.elapsed=0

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
	if m.cell==G.home(enemy.s):
		turn_back(m)
		Downfall.fall(world,enemy,players)
		enemy.notice("Watch",m.cell,"%s has taken your Hall. The town burns."%name_of(town.s),"lost")
		town.notice("Watch",m.cell,"The Hall of %s has fallen, and the town burns."%name_of(enemy.s),"won" if world==town and players.size()==1 else "victory")
		if town!=world and enemy!=world:world.notice("Watch",m.cell,"%s has fallen to %s."%[name_of(enemy.s),name_of(town.s)],"won" if players.size()==1 else "border")
		return
	capture(town,enemy,m,players)

# The first of them is inside. As many follow as there are beds, and the
# others go home (nobMilitary.cpp:1075, 1216).
static func capture(town,enemy,m:Dictionary,players:Array) -> void:
	var s:Dictionary=town.s
	var cell:int=m.cell
	var kind:String=enemy.s.sites[cell].kind
	var held:Dictionary=enemy.territory
	var b:Dictionary=enemy.cede(cell)
	if not b:
		turn_back(m)
		return
	town.occupy(cell,b)
	var inside:Array=m.crew.slice(0,town.Book.GARRISONS[kind].capacity)
	for id in inside:
		var g:Dictionary=s.guards[id]
		g.erase("stand")
		g.erase("away")
		g.station=cell
		g.arrived=s.tick
	Watch.settle(Watch.roster(s,cell))
	m.crew=m.crew.slice(inside.size())
	muster(m)
	if m.crew:turn_back(m)
	else:s.marches.erase(m)
	town.reindex()
	Frontier.reconcile(players,[enemy,held])
	enemy.notice("Watch",cell,"%s has taken your %s. The border has moved."%[name_of(s),town.Book.NAMES[kind].to_lower()],"defeat")
	town.notice("Watch",cell,"Your soldiers have taken the %s of %s."%[town.Book.NAMES[kind].to_lower(),name_of(enemy.s)],"victory")
