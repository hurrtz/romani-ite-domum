extends "../tests/play_scene.gd"

const Info=preload("inspection.gd")
const Life=preload("../view/life.gd")
const Watch=preload("../core/garrison.gd")

func run() -> void:
	start()
	var sim=game.sim
	var hall: Dictionary=sim.s.sites[G.HOME]
	hall.stock.merge({"ale":1,"leather":1,"tools":5})
	hall.stock.bread+=18
	hall.stock.board+=9
	hall.stock.stone+=7
	for c in [G.at(2,2),G.at(-3,2)]: assert(sim.build(c,"house")=="")
	var site:=G.at(0,6)
	assert(sim.build(site,"barracks")=="")
	assert(sim.build(G.at(-2,2),"picket")=="")
	var b: Dictionary=sim.s.sites[site]
	for i in 5500:
		sim.advance()
		if b.ready and b.progress>0: break
	assert(b.ready and b.progress>0 and sim.Assignments.count(b)==3)
	var before:Dictionary=sim.territory.duplicate()
	var crew: Array=b.crew.duplicate()
	assert(crew.size()==3)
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
	assert(Info.Roster.job(b.kind,2,Info.Workers.SHOP)=="Guard trainee")
	assert(Info.details(sim,site)=="Town guards   4 / 10      ·      At the Hall   3")
	game.act("inspect/"+str(site))
	await frame("drill")
	hit("workforce")
	await frame("trainers")
	hit("workforce")
	for i in 350:
		sim.advance()
		if b.output: break
	assert(b.output==1 and not b.has("crew") and sim.territory==before)
	assert(Info.details(sim,site)=="Town guards   5 / 10      ·      At the Hall   3")
	for id in crew.slice(0,2): assert(sim.s.people[id].phase=="back")
	var recruit: Dictionary=sim.s.guards.back()
	assert(recruit.resident==crew.back() and recruit.path==sim.route(site,G.HOME))
	await frame("graduate")
	# Watch both arrive home. Auto can call either trainer out to a
	# quiet posting again before a later snapshot of the Hall.
	var home:={}
	for i in 480:
		sim.advance()
		for id in crew.slice(0,2):
			var p:Dictionary=sim.s.people[id]
			if p.phase=="idle":home[id]=p.trade
			if not home.has(id):assert(p.phase=="back" and p.path.back()==p.home)
		if home.size()==2 and recruit.path.is_empty():break
	assert(home=={crew[0]:"Instructor",crew[1]:"Drill leader"})
	assert(Info.details(sim,site)=="Town guards   5 / 10      ·      At the Hall   4")
	assert(recruit in Watch.roster(sim.s,G.HOME) and sim.territory==before)
	await frame("at-hall")
	hit("palette/Watch")
	assert(game.group=="Watch" and game.palette)
	await frame("posts")
	hit("choose/post")
	assert(game.tool=="build" and game.kind=="post")
	print("PASS two trainers return, one recruit reaches the Hall, town guard total, unchanged border and expansion choices")
	await finish()
