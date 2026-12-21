extends SceneTree

const G = preload("grid.gd")
const Sim = preload("voyage.gd")
const Disk = preload("../storage/saves.gd")
const Relay = Sim.Relay

func valid(s: Dictionary) -> bool:
	return Disk.new().valid({"version":Disk.VERSION,"state":s,"center":Vector2.ZERO,"zoom":1.0})

func _init() -> void:
	var sim := Sim.new()
	sim.begin(144,"shore")
	# Flags stand two edges apart, so the through road runs four edges
	# from the Hall flag to the lodge flag and splits at its middle.
	var start := G.at(-4,0)
	var middle := G.at(-2,1)
	assert(sim.pave(G.at(0,1),G.at(-4,1))=="")
	sim.s.land[start]=""
	sim.put(start,"lodge",true,true,G.SIDE)
	sim.s.sites[start].paused = true
	sim.s.sites[start].stock = {"log":29}
	sim.reindex()
	var s := sim.s
	s.sites[G.HOME].stock.harness = 2
	Relay.harness(sim)
	assert(sim.amount(G.HOME,"harness")==2 and not s.has("rigged"))
	var saved := {}
	for i in 4400:
		sim.advance()
		assert(s.get("rigged",0)+sim.total_stock().harness==2)
		assert(s.carriers.filter(func(p):return p.get("harness",false)).size()<=2)
		if i%10==0:
			assert(valid(s))
		if saved.is_empty():
			for p in s.carriers:
				if p.get("harness",false) and p.loaded and p.line.size()>2 and not p.wait:
					saved = s.duplicate(true)
	# Only the through road can host a pack animal. The spurs stay on foot.
	assert(s.deliveries==29 and s.rigged==1 and not saved.is_empty())
	assert(sim.amount(G.HOME,"harness")==1)
	var copy := Sim.new()
	copy.restore(saved.duplicate(true))
	while copy.s.tick<s.tick:
		copy.advance()
	assert(s==copy.s)
	var leader: Dictionary = saved.carriers.filter(func(p):return p.get("harness",false) and p.line.size()>2).front()
	assert(leader.mule)
	sim.restore(saved.duplicate(true))
	var fitted: Dictionary = sim.s.carriers[leader.id]
	var bare := fitted.duplicate(true)
	bare.erase("harness")
	Relay.move_hand(sim,fitted,.005)
	Relay.move_hand(sim,bare,.005)
	# One Settlers II pace: the harness fits a donkey, it adds no speed.
	assert(is_equal_approx(fitted.velocity,bare.velocity))
	var parcel: int=fitted.job
	var pack: int=fitted.pack
	assert(sim.add_flag(middle)=="")
	var team: Dictionary=sim.s.carriers[sim.s.freight[parcel].runner]
	assert(team.get("harness",false) and team.pack==pack)
	assert(sim.s.mules[pack].tack and sim.s.mules[pack].phase=="carry" and valid(sim.s))
	sim.s.rigged = 0
	assert(not valid(sim.s))
	sim.s.rigged = 1
	var other: Dictionary = sim.s.carriers.filter(func(c):return not c.mule).front()
	other.harness = true
	assert(not valid(sim.s))
	print("PASS each donkey harness spent once, no extra speed, preserved team on split and load")
	quit()
