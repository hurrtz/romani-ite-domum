extends RefCounted

const Party=preload("expedition.gd")
const G=Party.G
const Watch=Party.Watch
const Ground=preload("terrain.gd")
const Frontier=preload("frontier.gd")
const HALL_WATCH=6
const DELAY:=[2400,1600,950]
const REST:=[1250,825,530]

static func name_of(s:Dictionary) -> String:
	return Frontier.Peoples.NAMES[s.culture]+" "+str(s.get("seat",0)) if s.has("seat") else "Your town"

static func valid_target(enemy,cell:int) -> bool:
	var b:Dictionary=enemy.s.sites.get(cell,{})
	return cell==G.home(enemy.s) or (b.has("beds") and b.ready and not b.closing)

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
	elif s.has("march"):troops.reason="Your army is already in the field."
	elif enemy.s.has("under_attack"):troops.reason="This town is already under attack."
	elif s.has("lost"):troops.reason="Your Hall has fallen."
	if troops.reason:return troops
	var flags:={}
	var eligible:={}
	for post in s.sites:
		var b:Dictionary=s.sites[post]
		if not b.has("beds") or not b.ready or b.closing or Watch.committed(s,post) or Watch.fighting(s,post):continue
		var amount:=Party.force_size(s,post,cell)
		if not amount or Watch.incoming(s,post) or not town.open_trip(town.depot(post),post):continue
		eligible[post]=Party.muster(s,post).slice(0,amount)
		var flag:int=town.front(post)
		if not flags.has(flag):flags[flag]=[]
		flags[flag].append(post)
	if flags:
		troops.paths=paths(town,enemy.front(cell),flags)
		for post in troops.paths:troops.ids.append_array(eligible[post])
		troops.ids.sort_custom(func(a,b):return s.guards[a].rank>s.guards[b].rank)
	if not troops.ids:troops.reason="Staff a nearby garrison and raise the attacking share in Military settings."
	return troops

static func defence(enemy,cell:int) -> Array:
	var available:=Watch.present(enemy.s,cell).map(func(g):return g.id)
	available.sort_custom(func(a,b):return enemy.s.guards[a].rank>enemy.s.guards[b].rank)
	return available.slice(0,HALL_WATCH) if cell==G.home(enemy.s) else available

static func send(town,enemy,cell:int,count:int) -> String:
	var troops:=pool(town,enemy,cell)
	if troops.reason:return troops.reason
	if count<1 or count>troops.ids.size():return "Choose how many soldiers should march."
	var s:Dictionary=town.s
	var crew:Array=troops.ids.slice(0,count)
	var columns:={}
	var groups:=Party.groups(s,crew)
	for post in groups:
		var path:Array=troops.paths[post]
		columns[post]={"post":post,"route":path,"grades":Party.Waytimes.profile(s,path),"crew":groups[post]}
	s.march={"choice":"battle","cell":cell,"crew":crew,"columns":columns,"target":G.home(enemy.s),
		"stage":"out","elapsed":0,"started":s.tick,"rounds":[]}
	enemy.s.under_attack=cell
	enemy.notice("Watch",cell,"%s is marching on your %s with %d soldiers."%[name_of(s),town.Book.NAMES[enemy.s.sites[cell].kind].to_lower(),count],"border")
	town.notice("Watch",cell,"%d soldiers march against %s."%[count,name_of(enemy.s)])
	return ""

# Raid visible strongholds, prioritizing the founding Hall. The level
# changes preparation time, risk tolerance and the number sent.
static func raid(town,players:Array) -> void:
	var s:Dictionary=town.s
	if s.has("march") or s.tick<maxi(DELAY[s.level],s.get("regroup",0)) or s.tick%97!=s.seat*13:return
	var candidates:=[]
	for other in players:
		if other==town or other.s.has("under_attack"):continue
		for n in other.s.sites:
			if town.sees(n) and valid_target(other,n):
				var priority:=G.hops(s.home,n)+(0 if n==G.home(other.s) else 60)
				candidates.append([priority,n,other])
	candidates.sort_custom(func(a,b):return a[0]<b[0])
	for offer in candidates:
		var pool_of:=pool(town,offer[2],offer[1])
		if not pool_of.ids:continue
		var ratio:float=[.55,.8,1.][s.level]
		# Commit the rest after a long siege instead of repeating a losing attack.
		if s.tick>DELAY[s.level]+REST[s.level]:ratio=1.
		var number:=ceili(pool_of.ids.size()*ratio)
		if s.level==2 and Party.strength(s,pool_of.ids)<Party.strength(offer[2].s,defence(offer[2],offer[1])):continue
		send(town,offer[2],offer[1],number)
		return

static func roll(s:Dictionary,m:Dictionary) -> bool:
	var rng:=RandomNumberGenerator.new()
	rng.seed=s.seed*7187+m.started*2131+m.rounds.size()+m.cell
	return m.attack+rng.randi_range(-2,2)>=m.defence+rng.randi_range(-2,2)

static func turn_back(s:Dictionary) -> void:
	s.march.stage="back"
	s.march.elapsed=0
	s.march.erase("defenders")
	if s.has("level"):s.regroup=s.tick+REST[s.level]

static func tick(world,town,players:Array) -> void:
	var s:Dictionary=town.s
	if not s.has("march"):return
	var m:Dictionary=s.march
	m.elapsed+=1
	if m.stage=="back":
		if m.elapsed>=Party.duration(m):s.erase("march")
		return
	var enemy=target(players,m.cell)
	if enemy==null or G.home(enemy.s)!=m.target or not valid_target(enemy,m.cell):
		for t in players:
			if G.home(t.s)==m.target:t.s.erase("under_attack")
		turn_back(s)
		return
	if m.stage=="out":
		if m.elapsed<Party.duration(m):return
		m.stage="meet"
		m.elapsed=0
		m.defenders=defence(enemy,m.cell)
		m.attack=Party.strength(s,m.crew)
		m.defence=Party.strength(enemy.s,m.defenders)
		return
	if m.elapsed<Party.Duel.TICKS:return
	m.elapsed=0
	m.rounds.append(roll(s,m))
	var won:bool=m.rounds.back()
	Party.Annals.count(s if won else enemy.s,"beaten")
	if m.rounds.count(won)<3:return
	var winning:Dictionary=s if won else enemy.s
	for id in (m.crew if won else m.defenders):winning.guards[id].wins+=1
	enemy.s.erase("under_attack")
	turn_back(s)
	if not won:
		enemy.notice("Watch",m.cell,"Your soldiers held the gate.","victory")
		town.notice("Watch",m.cell,"The defenders held. Your soldiers are returning.","defeat")
		return
	if m.cell!=m.target:
		if Watch.committed(enemy.s,m.cell):recall(enemy.s,players)
		enemy.fall(m.cell)
		enemy.notice("Watch",m.cell,"Your garrison fell. The border has moved.","defeat")
		town.notice("Watch",m.cell,"The enemy garrison has fallen.","victory")
		return
	if enemy==world:
		world.s.lost=true
		world.notice("Watch",G.HOME,"Your Hall fell to "+name_of(s)+".","lost")
		return
	recall(enemy.s,players)
	var foe:Dictionary=enemy.s
	world.s.defeated.append({"seat":foe.seat,"home":foe.home,"culture":foe.culture,"level":foe.level,"fell":s.tick})
	world.s.foes.erase(foe)
	world.rivals.erase(enemy)
	players.erase(enemy)
	world.notice("Watch",m.cell,name_of(foe)+" has fallen.","won" if not world.rivals else "border")
	world.update_borders(true)

static func recall(s:Dictionary,players:Array) -> void:
	if not s.has("march"):return
	if s.march.stage!="back":
		for other in players:
			if G.home(other.s)==s.march.target:other.s.erase("under_attack")
	s.erase("march")
