extends "../tests/play_scene.gd"

# Several towns on one land: one picture in one order, everything of each
# town once and in its own hands, and of the others only what the player sees
# or remembers.
const Livery=preload("livery.gd")
const March=preload("march.gd")
const Pen=preload("brush.gd")
const Vision=preload("../core/vision.gd")

func battle(foes:Array):
	var town=game.Sim.new()
	town.begin_free(144,"battle",0,game.Sim.Options.STANDARD,foes.map(func(c):return {"culture":c,"level":2}))
	return town

func show(town,at:=Vector2.ZERO,zoom:=1.,turn:=0) -> void:
	game.replace_game(town,at,zoom,turn)
	game.set_speed(0)
	game.hidden_ui=true
	await process_frame
	await process_frame

func of(picture:Dictionary,kind:String,owner:int) -> Array:
	var result:=[]
	for i in picture.objects.size():
		if picture.objects[i][1]==kind and (picture.owners.is_empty() or picture.owners[i]==owner):result.append(picture.objects[i])
	return result

func check_once(town) -> int:
	var life=game.world.life
	var players:Array=[town]+town.rivals
	assert(life.troupe.size()==players.size() and life.troupe.map(func(c):return c.town)==players)
	assert(life.model==town and life.staff==life.troupe[0].staff and life.carriers==life.troupe[0].carriers)
	var picture:Dictionary=life.gather()
	assert(picture.owners.size()==(picture.objects.size() if town.s.has("foes") else 0))
	assert(life.model==town)
	var changes:=0
	for k in players.size():
		var s:Dictionary=players[k].s
		var houses:={}
		for obj in of(picture,"house",k):
			assert(s.sites.has(obj[3]) and s.sites[obj[3]].ready and not houses.has(obj[3]))
			houses[obj[3]]=true
		var works:={}
		for obj in of(picture,"plan",k):
			assert(not s.sites[obj[3]].ready and not works.has(obj[3]))
			works[obj[3]]=true
		for cell in s.sites:
			var expected:bool=not s.sites[cell].closing and life.visible_area.grow(52. if G.hall(s,cell) else 0.).has_point(game.Lens.pos(cell)) and (k==0 or town.sees(cell))
			assert(expected==(houses.has(cell) or works.has(cell)),str([k,cell]))
		var poles:={}
		for obj in of(picture,"flag",k):
			assert(players[k].sections.flags.has(obj[3]) and not poles.has(obj[3]))
			poles[obj[3]]=true
		for obj in of(picture,"resident",k):assert(is_same(s.people[obj[3].id],obj[3]))
		for obj in of(picture,"person",k):assert(obj[3] in s.carriers)
		for obj in of(picture,"guard",k):assert(obj[3] in s.guards)
		changes+=houses.size()
	# Nature belongs to nobody and is there once.
	var nature:={}
	for i in picture.objects.size():
		var obj:Array=picture.objects[i]
		if obj[1]!="tree":continue
		assert(not nature.has(obj[5]))
		nature[obj[5]]=true
		assert(picture.owners.is_empty() or picture.owners[i]==life.NOBODY)
	return changes

func check_borders(town) -> void:
	var sides:={}
	for side in game.world.roads.stones:
		assert(side.seat in range(town.rivals.size()+1))
		sides[side.seat]=true
		if side.stone:
			for other in game.world.roads.stones:
				if other.stone and other.seat!=side.seat:assert(other.at.distance_to(side.at)>8.)
	assert(sides.size()==town.rivals.size()+1)

func check_memory(town) -> void:
	var life=game.world.life
	var rival=town.rivals[0]
	var cell:int=rival.s.sites.keys().filter(func(c):return rival.s.sites[c].kind!="hall" and rival.s.sites[c].ready).front()
	var flag:int=rival.front(cell)
	town.revealed=false
	game.reveal=false
	var around:Array=G.within(cell,4)
	for n in around:town.s.sight.erase(n)
	town.sight_revision+=1
	life.memory.clear()
	await show(town,game.Lens.pos(cell),1.)
	assert(not life.memory.sites.has(cell) and of(life.gather(),"house",1).filter(func(o):return o[3]==cell).is_empty())
	assert(life.gather().objects.filter(func(o):return o[1]=="house_seen" and o[2]==game.Lens.pos(cell)).is_empty())
	# A scout looks at it.
	for n in around:town.s.sight[n]=Vision.HERE
	town.sight_revision+=1
	await process_frame
	assert(life.memory.sites[cell].kind==rival.s.sites[cell].kind and life.memory.flags.has(flag))
	assert(of(life.gather(),"house",1).any(func(o):return o[3]==cell))
	var version:int=life.memory.version
	# The scout leaves. The building goes and nobody of the player's knows.
	for n in around:town.s.sight[n]=town.s.tick
	town.sight_revision+=1
	await process_frame
	var kind:String=rival.s.sites[cell].kind
	rival.s.sites.erase(cell)
	rival.reindex()
	town.update_borders(true)
	for n in around:town.s.sight[n]=town.s.tick
	town.sight_revision+=1
	await process_frame
	for turn in 4:
		await turn_to(turn)
		var picture:Dictionary=life.gather()
		var seen:Array=picture.objects.filter(func(o):return o[1]=="house_seen" and o[2]==game.Lens.pos(cell))
		assert(seen.size()==1 and seen[0][3]==cell and seen[0][4].kind==kind and seen[0][4].seat==1)
		assert(picture.objects.any(func(o):return o[1]=="flag_seen" and o[3]==flag))
		for i in picture.objects.size():
			if picture.owners[i]==1:assert(town.sees(life.whereabouts(picture.objects[i])))
	assert(game.world.roads.network.get_pixel(flag%G.SIDE,flag/G.SIDE).r>0.)
	# Somebody comes back and finds the place empty.
	for n in around:town.s.sight[n]=Vision.HERE
	town.sight_revision+=1
	await process_frame
	await process_frame
	assert(not life.memory.sites.has(cell) and life.memory.version>version)
	assert(life.gather().objects.filter(func(o):return o[1]=="house_seen").is_empty())

func turn_to(turn:int) -> void:
	game.Lens.turn=turn
	await process_frame
	await process_frame
	# Everything on the map moves with it. Look at all of it.
	game.world.life.visible_area=Rect2(-9000,-9000,18000,18000)

# Two columns of one army leave by their own gates for the same flag, and
# come back without the dead. The meeting itself is somebody else's drawing.
func check_march(town) -> void:
	var life=game.world.life
	var s:Dictionary=town.s
	var enemy=town.rivals[0]
	var goal:int=enemy.front(enemy.s.home)
	var hall:int=G.HOME
	var line:=[hall,town.front(hall)]
	while line.size()<9:line.append(line[-1]+G.FAN[1])
	var post:int=line[1]+3*G.FAN[0]
	var other:=[post,post+G.FAN[2]]
	while other.size()<7:other.append(other[-1]+G.FAN[1])
	other.append(line[-1])
	var crews:=[[0,1,2],[3,4]]
	var m:={"cell":enemy.s.home,"choice":"battle","target":enemy.s.home,"crew":[0,1,2,3,4],"stage":"out","elapsed":0,"started":s.tick,"rounds":[],
		"columns":{hall:{"post":hall,"route":line,"grades":March.Party.Waytimes.profile(s,line),"crew":crews[0]},
			post:{"post":post,"route":other,"grades":March.Party.Waytimes.profile(s,other),"crew":crews[1]}}}
	s.marches=[m]
	var long:int=March.Party.duration(m)
	life.visible_area=Rect2(-9000,-9000,18000,18000)
	var party:=func() -> Array:return of(life.gather(),"party",0)
	m.elapsed=long/2
	var walking:Array=party.call()
	assert(walking.size()==5)
	for obj in walking:assert(obj[3].crew.size() in [2,3] and not obj[3].has("columns"))
	m.elapsed=long
	var last:=0
	for obj in party.call():
		last+=1
		assert(obj[2].distance_to(game.Lens.pos(line[-1]))<70.)
	for stage in ["meet","enter"]:
		m.stage=stage
		assert(party.call().is_empty())
	m.stage="back"
	m.elapsed=long/2
	s.guards[1].dead=true
	assert(party.call().size()==4)
	await process_frame
	s.guards[1].erase("dead")
	s.marches=[m,m.duplicate(true)]
	assert(party.call().size()==10)
	s.erase("marches")
	assert(goal>=0 and last<=5)

# A captured garrison keeps the walls of its builders.
func check_origin(town) -> void:
	var rival=town.rivals[0]
	var s:Dictionary=rival.s
	var b:Dictionary=s.sites[s.home]
	assert(Pen.style(s,b)==s.culture)
	b.origin=3
	assert(Pen.style(s,b)==3 and game.world.life.memory.look(rival,s.home).culture==3)
	assert(game.world.life.memory.look(rival,s.home).owner==s.culture)
	await show(town,game.Lens.pos(s.home),1.)
	b.erase("origin")

func run() -> void:
	start()
	var single=game.Sim.new()
	single.begin(144,"village",0)
	await show(single)
	var houses:=check_once(single)
	assert(houses>0 and game.world.life.troupe.size()==1 and game.world.roads.memory==null and not Livery.worn(single.s))
	for foes in [[1],[1,2,3,4]]:
		var town=battle(foes)
		for i in 420:
			town.advance()
			town.notices.clear()
		game.reveal=true
		for turn in 4:
			await show(town,Vector2.ZERO,.52,turn)
			game.reveal=true
			town.revealed=true
			await process_frame
			await process_frame
			houses=check_once(town)
		assert(houses>=foes.size()+1)
		check_borders(town)
		game.reveal=false
		await show(town,Vector2.ZERO,.8)
		check_once(town)
		await check_march(town)
		await check_origin(town)
		await check_memory(town)
		# A town that falls leaves the others their people.
		if foes.size()>1:
			var before:Array=game.world.life.troupe.duplicate()
			town.rivals.remove_at(1)
			town.s.foes.remove_at(1)
			town.update_borders(true)
			await process_frame
			assert(game.world.life.troupe==[before[0],before[1],before[3],before[4]])
			check_once(town)
	print("PASS two and five towns in one picture, each thing once, borders apart, fog memory at four turns, columns, captured walls, a fallen town")
	await finish()
