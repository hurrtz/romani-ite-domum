extends "../tests/play_scene.gd"

# What stands beside a garrison: the fire basket and cattle from a raid.
const Watch=preload("watch.gd")

func shown(cell:int) -> Array:
	var objects:=[]
	game.world.life.refresh(game.sim,Rect2(-9000,-9000,18000,18000),0.)
	Watch.collect(game.world.life,objects)
	return objects.filter(func(one):return one[1]=="show" and one[2].distance_to(Watch.Lens.pos(cell))<140.)

func run() -> void:
	start()
	var sim=game.sim
	var s:Dictionary=sim.s
	game.Sim.Research.bring(sim)
	var id:=0
	for kind in ["picket","post","fort","citadel"]:
		var cell:=-1
		for n in sim.open_land:
			if sim.can_build(n,kind,false)=="" and sim.build(n,kind,false)=="":
				cell=n
				break
		if cell<0:continue
		id+=1
		sim.put(cell,kind,true,false,sim.front(cell)-cell)
		sim.reindex()
		var usual:=shown(cell).size()
		s.research.made.append("signals")
		assert(shown(cell).size()==usual,"Nobody keeps the fire")
		s.guards[id].station=cell
		assert(Watch.signalling(s,cell) and shown(cell).size()==usual+1)
		s.sites[cell].stock.cattle=2
		assert(shown(cell).size()==usual+3)
		# On the far side of the gate from the flag.
		var way:float=Watch.Lens.pos(cell+s.sites[cell].facing).x-Watch.Lens.pos(cell).x
		assert((Watch.beside(s,cell,Watch.BASKET).x>Watch.Lens.pos(cell).x)==(way<-1.))
		s.research.made.erase("signals")
		await frame("outworks-"+kind)
	assert(id>2)
	print("PASS fire baskets where somebody keeps them, cattle after a raid, both beside the gate")
	await finish()
