extends SceneTree

const G = preload("../core/grid.gd")
const Sim = preload("../core/voyage.gd")
const Life = preload("life.gd")
const Freight = preload("freight.gd")

func feet(p: Dictionary, town, alpha: float) -> Array:
	var centre := Life.person_pos(p,town,alpha)
	var count: int = Life.Haul.hands(town.s,p)
	var v := G.pos(p.line.back())-G.pos(p.line.front())
	if p.velocity<0 or (p.velocity==0 and not p.forward):
		v *= -1
	var group := Freight.formation(centre,v,count,Life.Haul.gather(town.s,p,alpha))
	if Life.has_animal(p,town):
		group.append(centre-Life.team_offset(p,town))
	return group

func _init() -> void:
	var sim := Sim.new()
	sim.begin(144,"race")
	var previous := {}
	var checked := 0
	var turns := {2:0,3:0}
	for tick in 2800:
		sim.advance()
		var town = sim.rival
		for p in town.s.carriers:
			var start := feet(p,town,0.0)
			var key := [p.badge,p.line.front(),p.line.back()]
			var prev: Array = previous.get(key,[])
			if prev.size()==start.size():
				for i in start.size():
					assert(start[i].distance_to(prev[i])<.001)
					checked += 1
				if not p.mule and p.loaded and p.wait and turns.has(start.size()):
					turns[start.size()] += 1
			previous[key] = feet(p,town,1.0)
	assert(checked>42000 and turns[2]>100 and turns[3]>40)
	print("PASS continuous foot and hoof positions at %d tick boundaries, including lifts %s"%[checked,turns])
	quit()
