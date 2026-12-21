extends "../tests/play_scene.gd"

const Info=preload("inspection.gd")
const Life=preload("../view/life.gd")
const Watch=preload("../core/garrison.gd")

func run() -> void:
	start()
	var sim=game.sim
	var hall: Dictionary=sim.s.sites[G.HOME]
	hall.stock.merge({"ale":2,"mail":2,"boots":2,"helm":2,"buckler":2,"sword":1,"longbow":1})
	hall.stock.bread+=18
	hall.stock.board+=9
	hall.stock.stone+=7
	# Legal plots in the prepared village; the picket keeps four hops from the Hall.
	for c in [G.at(1,2),G.at(-2,3)]: assert(sim.build(c,"house")=="")
	var site:=G.at(4,6)
	assert(sim.build(site,"barracks")=="")
	assert(sim.build(G.at(1,4),"picket")=="")
	var b: Dictionary=sim.s.sites[site]
	for i in 5500:
		sim.advance()
		if b.ready and b.progress>0: break
	assert(b.ready and b.progress>0 and sim.Assignments.count(b)==2)
	var before:Dictionary=sim.territory.duplicate()
	var crew: Array=b.crew.duplicate()
	assert(crew.size()==2 and b.get("weapon","sword")=="sword")
	# Look across the entire yard. The ordinary road layer must let go
	# of the trainee too, or the same person stands beside their drill.
	var street:=Life.new()
	street.model=sim
	street.visible_area=Rect2(G.pos(site)-Vector2(80,80),Vector2(160,160))
	var actors:=[]
	Life.Errands.collect(street,actors)
	for id in crew:
		assert(street.visible_area.has_point(Life.Errands.locate(sim.s,sim.s.people[id],0)))
		assert(not street.walkers.has(id))
		assert(not actors.any(func(obj): return obj[1]=="resident" and obj[3].id==id))
	street.free()
	assert(Info.Roster.job(b.kind,1,Info.Workers.SHOP)=="Guard trainee")
	assert(Info.details(sim,site)=="Town guards   4 / 10      ·      At the Hall   3")
	game.act("inspect/"+str(site))
	await frame("drill")
	hit("weapon/longbow")
	assert(b.next_weapon=="longbow" and sim.needs(b).has("sword"))
	await frame("next")
	hit("workforce")
	await frame("instructor")
	hit("workforce")
	for i in 350:
		sim.advance()
		if b.output: break
	assert(b.output==1 and b.crew==[crew.front()] and b.weapon=="longbow" and sim.territory==before)
	assert(Info.details(sim,site)=="Town guards   5 / 10      ·      At the Hall   3")
	var teacher:Dictionary=sim.s.people[crew.front()]
	assert(teacher.trade=="Instructor" and teacher.phase=="ready")
	var recruit: Dictionary=sim.s.guards.back()
	assert(recruit.resident==crew.back() and recruit.path==sim.route(site,G.HOME))
	await frame("graduate")
	assert(recruit.arm=="sword" and sim.needs(b).has("longbow"))
	for i in 480:
		sim.advance()
		assert(b.crew.front()==teacher.id and teacher.phase=="ready")
		if recruit.path.is_empty():break
	assert(Info.details(sim,site)=="Town guards   5 / 10      ·      At the Hall   4")
	assert(recruit in Watch.roster(sim.s,G.HOME) and sim.territory==before)
	await frame("at-hall")
	for i in 2000:
		sim.advance()
		if b.output==2:break
	var bow:Dictionary=sim.s.guards.back()
	assert(b.output==2 and sim.s.guards.size()==6 and bow.arm=="longbow" and bow.resident!=recruit.resident)
	assert(sim.s.people[bow.resident].tool=="bow" and teacher.phase=="ready" and b.crew==[teacher.id])
	assert(sim.total_stock().buckler==0 and sim.total_stock().longbow==0)
	await frame("archer")
	hit("palette/Watch")
	assert(game.group=="Watch" and game.palette)
	await frame("posts")
	hit("choose/post")
	assert(game.tool=="build" and game.kind=="post")
	print("PASS one permanent instructor, sword and bow graduates, town guard total, unchanged border and expansion choices")
	await finish()
