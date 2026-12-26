extends SceneTree

const Town=preload("voyage.gd")
const Disk=preload("../storage/saves.gd")
const G=Town.G
const War=Town.Invasion
const Clash=War.Clash
const Watch=Town.Garrison
const Forts=preload("../tests/forts.gd")

func _init() -> void:
	odds()
	places()
	crowded()
	conquest()
	holding()
	neighbours()
	latecomers()
	hall()
	orphans()
	surrender()
	stones()
	print("PASS odds, deaths, wounds, a garrison taken and held, help from the next one, the fallen Hall, giving up, catapults and reloads in between")
	quit()

func save_of(town) -> Dictionary:
	return {"version":Disk.VERSION,"state":town.s,"center":Vector2.ZERO,"zoom":1.0}

func copy(town):
	var record:Dictionary=Disk.new().prepare(save_of(town))
	assert(record,"Cannot save at %d"%town.s.tick)
	var data:Dictionary=bytes_to_var(var_to_bytes(record))
	assert(Disk.Battle.unpack(data.state) and Disk.new().valid(data),"Invalid battle at %d"%town.s.tick)
	var restored:=Town.new()
	restored.restore(data.state)
	# Loading changes nobody's land and buildings, at whatever moment. Saved
	# once more it has to be a valid battle again.
	var before:Array=[town]+town.rivals
	var after:Array=[restored]+restored.rivals
	for i in before.size():
		assert(after[i].s.sites.keys()==before[i].s.sites.keys(),"Buildings lost at %d"%town.s.tick)
		assert(after[i].territory==before[i].territory,"Another border at %d"%town.s.tick)
	var second:Dictionary=bytes_to_var(var_to_bytes(Disk.Battle.pack(save_of(restored))))
	assert(Disk.Battle.unpack(second.state) and Disk.new().valid(second),"Invalid second copy at %d"%town.s.tick)
	return restored

# The chance shown to the player is the one the duels have.
func odds() -> void:
	assert(Clash.chance(3,0)==1. and Clash.chance(0,3)==0. and is_equal_approx(Clash.chance(5,5),.5))
	for pair in [[3,3],[9,3],[6,14],[20,12]]:
		var won:=0
		for key in 4000:won+=int(Clash.outcome(key*7919,pair[0],pair[1]).x>0)
		assert(absf(won/4000.-Clash.chance(pair[0],pair[1]))<.03)
	assert(is_equal_approx(Clash.chance(4,9)+Clash.chance(9,4),1.))

# A recruit takes the place of the dead, and nobody else changes number.
func places() -> void:
	var town=Forts.begin()
	var s:Dictionary=town.s
	var people:int=s.people.size()
	Clash.slay(town,s.guards[7])
	assert(s.people.size()==people-1 and Watch.living(s).size()==45 and s.guards.size()==46)
	copy(town)
	var g:=Watch.recruit(s,G.HOME)
	assert(g.id==7 and is_same(s.guards[7],g) and s.guards.size()==46)
	g=s.guards[3]
	Clash.wound(s,s.tick,g,1)
	assert(Clash.health(g)==1 and g.mend>s.tick)
	for i in 400:Watch.advance(town)
	assert(g.hurt==2)
	for i in 400:
		s.tick+=1
		Watch.advance(town)
	assert(not g.has("hurt") and not g.has("mend"))

func settled(town) -> void:
	var all:={}
	for t in [town]+town.rivals:
		for n in t.territory:
			assert(not all.has(n))
			all[n]=true
		for n in t.s.sites:
			if t.s.has("lost"):continue
			assert(t.territory.has(n) or t.s.sites[n].closing,"%s outside its land"%t.s.sites[n].kind)

# A long siege: three pairs at a time and sixty dead before one gate. No
# pair ever fights inside another one, and nobody falls onto a body while
# there is open ground left.
func crowded() -> void:
	roomy()
	for start in [144,77,300]:
		var town:=Town.new()
		town.begin_free(start,"battle",0,Town.Options.STANDARD,[{"level":0,"culture":2}])
		var flag:int=town.front(G.HOME)
		var pairs:=[]
		for n in 60:
			var at:=Clash.spot(town,flag,pairs)
			assert(at.length()<=3. and pairs.all(func(other):return other.distance_to(at)>.4),"Two fights in one place after %d on %d"%[n,start])
			if n<40:assert(town.s.get("graves",[]).all(func(body):return body.at.distance_to(at)>.25),"On a body after %d on %d"%[n,start])
			pairs.append(at)
			if pairs.size()==3:Clash.lay(town.s,flag,pairs.pop_front(),town.s.tick,1,0,n)

# With open ground around, nobody waits between two who fight, whoever came first.
func roomy() -> void:
	for start in [144,77,300]:
		var town:=Town.new()
		town.begin_free(start,"battle",0,Town.Options.STANDARD,[{"level":0,"culture":2}])
		var flag:int=town.front(G.HOME)
		for way in 6:
			var side:=Vector2.from_angle(way*PI/3.)
			var waiting:=Clash.ring(town,flag,[],side,5)
			var first:=Clash.spot(town,flag,[],waiting)
			var second:=Clash.spot(town,flag,[first],waiting)
			assert(first.distance_to(second)>=Clash.CLEAR,"Two pairs in one another's way on %d"%start)
			for at in waiting:assert(minf(at.distance_to(first),at.distance_to(second))>=Clash.CLEAR,"Somebody waits among the blades on %d"%start)
			for at in Clash.ring(town,flag,waiting,-side,4,[first,second]):assert(minf(at.distance_to(first),at.distance_to(second))>=Clash.CLEAR,"Later ones among the blades on %d"%start)

func conquest() -> void:
	var both:=Forts.setup(6,1)
	var town=both[0]
	var enemy=both[1]
	var here:int=both[2]
	var there:int=both[3]
	for t in [town,enemy]:
		for g in t.s.guards:
			if g.station==here:g.rank=4
	# A house of theirs that only this fort protects.
	var house:=-1
	for n in enemy.open_land:
		if G.hops(n,there)<G.hops(n,enemy.s.home)-2 and enemy.can_build(n,"well",false)=="":house=n
	assert(house>=0 and enemy.build(house,"well",false)=="")
	enemy.s.sites[house].ready=true
	var facing:int=enemy.s.sites[house].facing
	enemy.reindex()
	town.update_borders()
	copy(town)
	var men:int=Watch.living(town.s).size()
	var foes:int=Watch.living(enemy.s).size()
	var troops:Dictionary=War.pool(town,enemy,there)
	assert(troops.reason=="" and troops.ids.size()==5)
	assert(War.send(town,enemy,there,6)!="" and War.send(town,enemy,there,5)=="")
	assert(town.s.guards.filter(func(g):return g.has("away")).size()==5)
	assert(Watch.present(town.s,here).size()==1 and Watch.roster(town.s,here).size()==6)
	assert(town.retire(here)!="")
	var twin=copy(town)
	var seen:={}
	for i in 1200:
		town.advance()
		twin.advance()
		var m:Dictionary=town.s.get("marches",[{}]).front()
		if m and not seen.has(m.stage) or m.get("fight",{}).get("duels",[]).size()>0 and i%60==0:
			seen[m.stage]=true
			assert(var_to_str(town.s.graves if town.s.has("graves") else [])==var_to_str(twin.s.graves if twin.s.has("graves") else []))
			assert(town.s.guards==twin.s.guards and enemy.s.guards==twin.rivals[0].s.guards)
			twin=copy(town)
			if m.stage=="meet":
				assert(enemy.s.under_attack=={there:true} and Watch.fighting(enemy.s,there))
				assert(enemy.retire(there)!="")
		if not town.s.has("marches"):break
	assert(seen.has_all(["out","meet","enter"]) and not town.s.has("marches"))
	assert(not enemy.s.sites.has(there) and town.s.sites[there].secured and town.s.sites[there].origin==2)
	var fallen:int=men-Watch.living(town.s).size()+foes-Watch.living(enemy.s).size()
	assert(Watch.living(enemy.s).size()==foes-1 and town.s.graves.size()==fallen)
	assert(Watch.roster(town.s,there).size()+Watch.roster(town.s,here).size()==6-(men-Watch.living(town.s).size()))
	assert(town.territory.has(there) and town.s.markers.has(town.front(there)) and not enemy.s.roads.has(town.front(there)))
	# The house behind it is ours now, unless border stones stand there.
	assert(not enemy.s.sites.has(house) and not enemy.territory.has(house))
	assert(town.s.sites.has(house)!=enemy.s.get("burns",{}).has(house) and town.s.sites.has(house)==town.gains(house,house+facing))
	assert(town.s.guards.any(func(g):return g.get("wins",0)>0) and town.s.annals.beaten>=1)
	settled(town)
	twin=copy(town)
	assert(twin.territory==town.territory and twin.rivals[0].territory==enemy.territory)
	# First the body, then the bones, then the grass has grown over it.
	var body:Dictionary=town.s.graves[0]
	assert(body.bones-body.since>=2500 and body.bones-body.since<=4167)
	assert(body.gone-body.bones>=1667 and body.gone-body.bones<=3334)
	town.s.tick=body.gone
	Clash.clear(town.s)
	assert(body not in town.s.get("graves",[]))

# All of the attackers may die. Nobody comes home then.
func holding() -> void:
	var both:=Forts.setup(2,6)
	var town=both[0]
	var enemy=both[1]
	for g in enemy.s.guards:g.rank=4
	assert(War.send(town,enemy,both[3],1)=="")
	for i in 900:
		town.advance()
		if not town.s.has("marches"):break
	assert(Watch.living(town.s).size()==45 and Watch.living(enemy.s).size()==46)
	assert(enemy.s.sites.has(both[3]) and not enemy.s.has("under_attack"))
	assert(enemy.s.guards.all(func(g):return not g.has("outside")))
	assert(town.s.graves.size()==1 and town.s.graves[0].side==-1)
	copy(town)

# A second garrison of the enemy, near enough to help.
func beside(town,enemy,there:int,number:int) -> int:
	var second:=Forts.post(enemy,there,G.HOME,number,20)
	town.update_borders()
	town.advance()
	assert(G.hops(second,there)<=War.AID)
	return second

func party(town) -> Dictionary:
	for m in town.s.get("marches",[]):
		if m.choice=="aid":return m
	return {}

# One soldier for each attacker comes from the garrisons around, the last
# one stays. They fight at the gate and walk home again.
func neighbours() -> void:
	for step in [5,0]:
		var both:=Forts.setup(6,2)
		var town=both[0]
		var enemy=both[1]
		var there:int=both[3]
		var second:=beside(town,enemy,there,6)
		Watch.Command.change(enemy,"aid",step)
		for g in town.s.guards:g.rank=0
		var dead:=[Watch.living(town.s).size(),Watch.living(enemy.s).size()]
		assert(War.send(town,enemy,there,4)=="")
		var helped:=0
		var fought:=0
		for i in 1600:
			town.advance()
			var m:=party(enemy)
			if m:
				helped=maxi(helped,m.crew.size())
				assert(Watch.present(enemy.s,second).size()>=2 and m.columns.has(second))
				if m.stage=="help":
					fought+=1
					assert(War.defence(enemy,there).size()==Watch.present(enemy.s,there).size()+m.crew.size())
			if i%29==0 or m.get("stage","")=="help" and m.elapsed==0 and fought==1:copy(town)
			if not town.s.has("marches") and not enemy.s.has("marches"):break
		assert(helped==(4 if step else 0) and (fought>0)==(step>0),"%d helped, %d ticks in the fight"%[helped,fought])
		assert(not town.s.has("marches") and not enemy.s.has("marches"))
		assert((town.s.guards+enemy.s.guards).all(func(g):return not g.has("outside") and not g.has("away")))
		var fallen:int=dead[0]+dead[1]-Watch.living(town.s).size()-Watch.living(enemy.s).size()
		assert(fallen==town.s.graves.size() and fallen>=2)
		assert(enemy.s.guards.filter(func(g):return g.station==second).size()>=2)
		settled(town)
		copy(town)

# The fort has fallen before they are there. They turn round where they are.
func latecomers() -> void:
	var both:=Forts.setup(6,1)
	var town=both[0]
	var enemy=both[1]
	var there:int=both[3]
	var second:=beside(town,enemy,there,6)
	assert(War.send(town,enemy,there,3)=="")
	var m:={}
	for i in 900:
		town.advance()
		m=party(enemy)
		if m and m.elapsed>Watch.G.EDGE_TICKS*1.5:break
	assert(m.stage=="out")
	var before:=War.Party.distance(War.Party.column(m,second),0.)
	town.s.marches.clear()
	town.s.erase("marches")
	for g in town.s.guards:
		g.erase("away")
		g.erase("outside")
	town.advance()
	assert(m.stage=="back" and absf(War.Party.distance(War.Party.column(m,second),0.)-before)<=1.2)
	copy(town)
	for i in 200:
		town.advance()
		if not enemy.s.has("marches"):break
	assert(not enemy.s.has("marches") and Watch.present(enemy.s,second).size()==6)

func hall() -> void:
	var both:=Forts.setup(6,0)
	var town=both[0]
	var enemy=both[1]
	var home:int=enemy.s.home
	# Two weak guards are all that is left in the Hall.
	for g in enemy.s.guards.slice(2):Clash.slay(enemy,g)
	enemy.reindex()
	for g in town.s.guards:g.rank=4
	var troops:Dictionary=War.pool(town,enemy,home)
	assert(troops.ids.size()>=2,troops.reason)
	assert(War.send(town,enemy,home,troops.ids.size())=="")
	var strays:=0
	for i in 1500:
		town.advance()
		if not town.rivals and not strays:
			strays=town.s.strays.size()
			copy(town)
		if strays and not town.s.has("marches"):break
	assert(not town.rivals and not town.s.foes and town.s.defeated.size()==1 and town.winner()=="You won")
	assert(strays>3 and town.s.landings==[home] and not town.s.get("burns",{}).has(home))
	assert(not town.s.guards.any(func(g):return g.has("away") or g.has("outside")))
	assert(town.notices.any(func(n):return n.event=="won"))
	for i in 1500:
		town.advance()
		if not town.s.has("strays"):break
	assert(not town.s.has("burns") and not town.s.has("strays"))
	copy(town)

# Whoever fights at one gate goes home when the whole town falls elsewhere,
# and at once: a game may be saved between any two ticks.
func orphans() -> void:
	for ours in [true,false]:
		var both:=Forts.setup(6,6)
		var town=both[0]
		var enemy=both[1]
		var from=town if ours else enemy
		assert(War.send(from,enemy if ours else town,both[3 if ours else 2],3)=="")
		while from.s.marches[0].stage!="meet":town.advance()
		for i in 5:town.advance()
		assert(from.s.guards.any(func(g):return g.has("outside")))
		if ours:
			var players:Array=[town]+town.rivals
			Town.Downfall.fall(town,enemy,players)
			War.alarm(players)
		else:assert(town.surrender()=="")
		assert(from.s.marches[0].stage=="back" and not from.s.guards.any(func(g):return g.has("outside")))
		town=copy(town)
		for i in 400:town.advance()
		from=town if ours else town.rivals[0]
		assert(not from.s.has("marches") and not from.s.guards.any(func(g):return g.has("away")))
		copy(town)

func surrender() -> void:
	var both:=Forts.setup(4,3)
	var town=both[0]
	var enemy=both[1]
	assert(War.send(town,enemy,both[3],2)=="")
	for i in 20:town.advance()
	assert(town.surrender()=="" and town.surrender()!="")
	assert(town.s.lost and town.winner()=="Your Hall fell" and not town.s.has("marches"))
	assert(town.s.sites.size()==1 and town.s.sites[G.HOME].ruined and not town.territory and not town.s.guards)
	assert(town.s.burns.size()==2 and town.s.strays.size()>3)
	var twin=copy(town)
	var before:int=enemy.s.tick
	for i in 700:
		town.advance()
		twin.advance()
	assert(enemy.s.tick==before+700 and not town.s.has("burns"))
	assert(enemy.s.sites==twin.rivals[0].s.sites)
	copy(town)

# Every hit costs the enemy one soldier inside, and with the last one the
# building falls. Nobody aims at a Hall or at the place they are storming.
func stones() -> void:
	const Catapult=Town.Catapult
	var both:=Forts.setup(6,3)
	var town=both[0]
	var enemy=both[1]
	var here:int=both[2]
	var there:int=both[3]
	assert(town.forts=={there:true} and enemy.forts=={here:true})
	assert(Catapult.targets(town,here)==([there] if G.hops(here,there)<=Catapult.REACH else []))
	var men:int=Watch.living(enemy.s).size()
	var hits:=0
	for i in 40:
		if not enemy.s.sites.has(there) or enemy.s.sites[there].closing:break
		Catapult.launch(town,here,there,false)
		var hit:bool=town.s.shots.back().impact==there
		copy(town)
		for k in Catapult.FLIGHT+Catapult.IMPACT:town.advance()
		hits+=int(hit)
		assert(Watch.living(enemy.s).size()==men-hits and not town.s.has("shots"))
		settled(town)
	assert(hits==3 and not town.s.has("graves") and not town.forts.has(there))
	copy(town)
