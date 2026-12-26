extends "../tests/play_scene.gd"

# Houses in other hands: who works where and in what clothes, the people that
# leave them, the Hall of the player once an enemy is inside, and what a
# captured academy adds to the tree.
const Forts:=preload("../tests/forts.gd")
const Shift:=preload("../tests/shift.gd")
const Craft:=preload("craft.gd")
const Fray:=preload("fray.gd")
const Facts:=preload("../interface/facts.gd")
const Pen:=preload("brush.gd")
const Sounds:=preload("../audio/work.gd")
const War:=Forts.Town.Invasion
const Research:=Forts.Town.Research

func of(kind:String) -> Array:
	return game.world.life.gather().objects.filter(func(obj):return obj[1]==kind)

func look() -> void:
	game.hud.queue_redraw()
	for i in 3:await process_frame

# A row of its own for every pair of walls and people where the work reaches
# into the building, and the same places on the ground as at home.
func pairs() -> void:
	for kind in Craft.GUESTS:
		var sheet=Craft.GUESTS[kind]
		var rows:={}
		for walls in 5:
			assert(Craft.row(walls,walls)==walls)
			for people in 5:
				if people!=walls:rows[Craft.row(walls,people)]=true
		assert(rows.size()==20 and rows.keys().min()==0 and rows.keys().max()==19,kind)
		if kind=="academy":continue
		var home=Craft.YARDS[kind]
		assert(sheet.PER_BANK==home.PER_BANK,kind)
	var town=game.Sim.new()
	town.begin(144,"village",0)
	var cell:=G.at(-2,2)
	for kind in ["well","oven","saw","barracks"]:
		town.put(cell,kind,true)
		var b:Dictionary=town.s.sites[cell]
		var own:=Craft.picture(town.s,cell,kind,.3)
		b.origin=3
		var taken:=Craft.picture(town.s,cell,kind,.3)
		match kind:
			"well","oven":assert(taken[0]==Craft.GUESTS[kind] and floori(taken[1]/float(taken[0].PER_BANK))==Craft.row(3,0),kind)
			"barracks":assert(taken[0]==own[0] and taken[1]!=own[1],"Its builders' soldiers train there")
			_:assert(taken==own,"Our own people with their own tools")
		assert(Craft.walls(town.s,cell)==3 and Pen.style(town.s,b)==3)
		assert(Facts.heritage(town,cell).begins_with("Built by the Jade Rivers"))
		town.s.sites.erase(cell)

func settle(town,kind:String,near:int) -> int:
	var cells:Array=town.open_land.keys()
	cells.sort_custom(func(a,b):return G.hops(a,near)<G.hops(b,near) if G.hops(a,near)!=G.hops(b,near) else a<b)
	for n in cells:
		if town.can_build(n,kind)!="":continue
		town.build(n,kind)
		town.s.sites[n].ready=true
		town.reindex()
		return n
	assert(false,"No room for "+kind)
	return -1

func empty(town) -> void:
	for g in town.s.guards:War.Clash.slay(town,g)

func victory() -> void:
	var both:=Forts.setup(6,0)
	var sim=both[0]
	var foe=both[1]
	var home:int=foe.s.home
	Research.bring(sim)
	var school:=settle(foe,"academy",home)
	settle(foe,"well",home)
	empty(foe)
	# A body of theirs lies where we can see it.
	var spot:int=G.within(both[3],4).filter(func(n):return foe.s.land.get(n)=="" and not foe.s.roads.has(n) and not foe.s.sites.has(n) and not foe.footprints.has(n) and not sim.footprints.has(n))[0]
	War.Clash.drop(foe.s,[spot,spot],2,3,"")
	sim.update_borders()
	for g in sim.s.guards:g.rank=4
	game.replace_game(sim,game.Lens.pos(spot),1.,0)
	game.set_speed(0)
	game.reveal=true
	sim.revealed=true
	await look()
	var bodies:=[]
	Fray.graves(game.world.life,bodies,float(sim.s.tick))
	assert(bodies.size()==1 and bodies[0][2]==Fray.place(spot,foe.s.graves[0].at),"The dead of other towns lie there too")
	assert(War.send(sim,foe,home,3)=="")
	for i in 4000:
		if not sim.rivals:break
		sim.advance()
	assert(not sim.rivals and sim.s.sites[school].origin==2)
	game.center=game.Lens.pos(home)
	# They come out of the doors: nobody stands beside the house at once.
	var life=game.world.life
	var early:=0
	for i in 60:
		var now:float=sim.s.tick
		for one in sim.s.strays:
			if one.since>now or now-one.since>2. or not sim.s.sites.has(one.path[0]):continue
			var u:float=Forts.Town.Downfall.along(one,now)
			if u>.3:continue
			var at:Vector2=Fray.March.sample(one.path,u).origin+Fray.leave(life,one,Fray.March.sample(one.path,u).origin,u)
			var door:Vector2=game.Lens.pos(one.path[0])+Fray.Doors.entry(sim.s,one.path[0])
			assert(at.distance_to(door)<34.,str(at.distance_to(door)))
			early+=1
		sim.advance()
	assert(early>0)
	await look()
	assert(of("house").filter(func(obj):return obj[3]==home).size()==1)
	# The window tells who built it, and the tree has one more branch.
	game.hud.open("house/%d"%home)
	await look()
	assert("Fjord Clans" in Facts.heritage(sim,school) and Facts.heritage(sim,home)=="Built by the Fjord Clans")
	game.hud.close_all()
	game.hud.open("research")
	await look()
	var page=game.hud.find("research").page
	assert(page.branches()==[5,8] and page.columns()==[0,1,2,3,4,5])
	hit(".branch/1")
	await look()
	assert(page.columns()==[0,1,2,3,4,8] and page.state("turf")==page.State.OPEN and page.school("turf")==school)
	hit(".study/turf")
	await look()
	assert(Research.subject(sim.s)=="turf" and page.academy()==school)
	hit(".branch/1")
	await look()
	assert(page.branch==5)
	game.hud.close_all()
	# Without the academy the branch is gone.
	sim.raze(school)
	assert(page.branches()==[5] and not Research.subject(sim.s))

func defeat() -> void:
	var both:=Forts.setup(0,6)
	var sim=both[0]
	var foe=both[1]
	for g in foe.s.guards:g.rank=4
	empty(sim)
	game.replace_game(sim,Vector2.ZERO,1.,0)
	game.set_speed(0)
	await look()
	assert(War.send(foe,sim,G.HOME,3)=="")
	for i in 4000:
		if game.step():break
	assert(sim.s.has("lost") and game.hud.has("ask/fallen"))
	await look()
	assert("belong to the enemy" in game.hud.find("ask/fallen").page.TEXTS.fallen[1])
	game.hud.close_all()
	assert(Facts.status(sim,G.HOME)=="In the hands of the enemy")
	# One Hall stands there, and it is the enemy's.
	var life=game.world.life
	var picture:Dictionary=life.gather()
	var owners:=[]
	for i in picture.objects.size():
		if picture.objects[i][1]=="house" and picture.objects[i][3]==G.HOME:owners.append(picture.owners[i])
	assert(owners==[1],str(owners))
	game.world_click(G.HOME)
	assert(not game.hud.has("house/%d"%G.HOME))
	for window in ["houses","map"]:
		game.hud.open(window)
		await look()
	assert(sim.s.sites.size()==1)
	game.hud.close_all()
	# No bell of ours rings in it.
	for lost in [true,false]:
		var town=game.Sim.new()
		town.begin(144,"village",0)
		if lost:town.s.sites[G.HOME].ruined=true
		town.s.tick=ceili(Sounds.Calendar.FIRST_BELL)
		var ears:=Sounds.new()
		ears.tick=town.s.tick-1
		assert(ears.nearby(town,-1,game.Lens.pos(G.HOME),1.,Vector2(1200,800)).get("clip","")==("" if lost else "belfry"))

func run() -> void:
	start()
	pairs()
	await victory()
	await defeat()
	print("PASS houses in other hands, whoever works in them and leaves them, a lost Hall and a foreign branch")
	await finish()
