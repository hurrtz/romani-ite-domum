extends "../tests/play_scene.gd"

const Watch=preload("watch.gd")
const Guard=Watch.Guard
const Shift=preload("../tests/shift.gd")

func yard(town,cell:int,lesson:bool) -> Dictionary:
	if lesson:town.s.sites[cell].promotion={"from":town.s.tick,"at":town.s.tick+30}
	else:town.s.sites[cell].erase("promotion")
	var items:=[]
	var life=game.world.life
	life.refresh(town,Rect2(-600,-600,1200,1200),.5)
	Watch.collect(life,items)
	var poses:={}
	for item in items:
		if item[1]!="watch" or item[2]!=G.pos(cell):continue
		for post in item[4]:
			var g:Dictionary=post[0]
			var training:bool=lesson and g.id in Guard.pupils(town.s,cell)
			assert(post[2]==training)
			poses[g.id]=[post[1],post[3].point]
	return poses

func run() -> void:
	start()
	for n in 4:
		var sim=game.Sim.new()
		sim.begin(144,"village",n)
		var cell: int=-1
		# Military buildings stand at least four edges from the Hall.
		for plot in G.near(G.HOME,10.):
			if sim.can_build(plot,"citadel",true,G.STEPS[n]):continue
			cell=plot
			break
		assert(cell!=-1)
		assert(sim.build(cell,"citadel",true,G.STEPS[n])=="")
		var site:Dictionary=sim.s.sites[cell]
		site.ready=true
		site.beds=3
		site.fixed=true
		game.replace_game(sim,G.pos(cell)-Vector2(0,20),3.2)
		game.set_speed(0)
		game.hidden_ui=true
		assert(Shift.until(sim,func():return Guard.roster(sim.s,cell).size()==3))
		for k in 45:sim.advance()
		var first:=Guard.positions(Guard.roster(sim.s,cell))
		assert(first=={0:0,1:1,2:2})
		site.coins=false
		site.stock.coin=1
		assert(Guard.pupils(sim.s,cell)==[0])
		for j in 35:
			var before:=yard(sim,cell,false)
			assert(before.size()==3 and before==yard(sim,cell,true))
			sim.advance()
		site.promotion={"from":sim.s.tick,"at":sim.s.tick}
		sim.work(cell)
		# The first of the two privates and the new corporal.
		assert(Guard.pupils(sim.s,cell)==[0,1])
		assert(site.stock.coin==0)
		var pupils:=yard(sim,cell,true)
		assert(pupils==yard(sim,cell,false))
		assert(Guard.valid(sim.s))
		# Old saves lack fixed positions. The first relief takes over the
		# previous guard's place and preserves the other two, even on load.
		if n%2==0:
			for g in sim.s.guards:g.erase("stand")
			assert(Guard.valid(sim.s))
			assert(yard(sim,cell,false)==pupils)
		assert(Guard.relieve(sim,cell,0,3)=="")
		assert(Shift.until(sim,func():return sim.s.guards[3].path.is_empty()))
		assert(Guard.positions(Guard.roster(sim.s,cell))=={3:0,1:1,2:2})
		assert(Guard.valid(sim.s) and not sim.s.guards[0].has("stand"))
		var relief:Dictionary=sim.s.guards[3]
		# A Settlers II fortress has nine places: 9 is past the end.
		for bad in [-1,1,2,9,0.0,true]:
			relief.stand=bad
			assert(not Guard.valid(sim.s))
		relief.stand=0
		var label:="relief%d"%n
		await frame(label)
		await restore_shot(label,label+"-again")
		sim=game.sim
		assert(Shift.until(sim,func():return sim.s.guards[0].path.is_empty()))
		assert(Guard.set_staff(sim,cell,4)=="")
		assert(Shift.until(sim,func():return Guard.roster(sim.s,cell).size()==4))
		assert(Guard.positions(Guard.roster(sim.s,cell))=={3:0,1:1,2:2,0:3})
		for k in 45:sim.advance()
		var full:=yard(sim,cell,false)
		assert(full.size()==4 and full==yard(sim,cell,true))
		assert(Guard.set_staff(sim,cell,2)=="")
		assert(Guard.positions(Guard.roster(sim.s,cell))=={0:3,1:1})
		assert(Guard.valid(sim.s))
	print("PASS unchanged beats during a lesson, relief at the right post, old saves, new arrivals, recall and reload")
	await finish()
