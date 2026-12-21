extends SceneTree

const Sim = preload("voyage.gd")
const G = Sim.G
const Disk = preload("../storage/saves.gd")

func _init() -> void:
	var sim := Sim.new()
	sim.begin(960,"shore",2,{"size":0,"resources":2,"supplies":1})
	var lodge := G.at(-2,0)
	var quarry := G.at(-2,-2)
	var saw := G.at(2,-1)
	# Settlers II spacing: no building touches the Hall, so the three
	# trades stand a point apart and share the main street and two flags.
	for site in [[lodge,"lodge"],[quarry,"quarry"],[G.at(-1,2),"forester"]]:
		assert(sim.build(site[0],site[1])=="")
	assert(sim.s.roads.size()==13 and sim.s.markers.has(G.at(-2,1)) and sim.s.markers.has(G.at(-1,-2)))
	assert(sim.s.serial==0 and sim.s.freight.is_empty())
	assert(sim.add_flag(G.at(1,-1))=="")
	assert(sim.spur(saw,-1)==[saw,G.at(1,-1)])
	assert(sim.build(saw,"saw",true,-1)=="")
	assert(sim.route(lodge,saw)==[lodge,G.at(-2,1),G.at(-1,1),G.at(0,1),G.at(1,1),G.at(2,1),G.at(2,0),G.at(1,-1),saw])
	assert(sim.route(quarry,saw).size()==5)
	var disk := Disk.new()
	for i in 3500:
		sim.advance()
		if i%150==0:
			assert(disk.valid({"version":disk.VERSION,"state":sim.s,"center":Vector2.ZERO,"zoom":1.0}))
	assert(sim.s.made.get("board",0)>=6 and sim.s.handoffs>0)
	print("PASS automatic street from a boxed-in Hall, delivery past its one entrance and sawmill production")
	quit()
