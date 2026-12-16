extends SceneTree

const G = preload("../core/grid.gd")
const Sim = preload("../core/voyage.gd")
const Life = preload("life.gd")

func _init() -> void:
	var sim := Sim.new()
	sim.begin(144,"race")
	var samples := 0
	var close := 0
	var hidden := 0
	var teams := 0
	var scene := Life.new()
	for tick in 6100:
		sim.advance()
		if tick%5 != 0:
			continue
		var town = sim.rival
		var spots := PackedVector2Array()
		for p in town.s.carriers:
			var pos := Life.person_pos(p,town,0.0)
			samples += 1
			for prev in spots:
				var gap := (pos-prev).abs()
				if gap.x < 13 and gap.y < 27:
					close += 1
				if gap.x < 8 and gap.y < 18:
					hidden += 1
			spots.append(pos)
			if not p.mule or not p.loaded:
				continue
			teams += 1
			var animal := pos - Life.team_offset(p,town)
			scene.carriers = {p.id:pos}
			scene.mules = {p.id:animal}
			assert(scene.find_person(animal - Vector2(0,12)) == p.id)
			assert(scene.find_person(pos - Vector2(0,16)) == p.id)
			if town.s.sites.has(p.line.back()):
				assert(animal.distance_to(G.pos(p.line.back())) > 40.0)
	scene.free()
	# A brief brush of sleeves is natural. Avoid hiding whole workers.
	assert(samples > 30000 and teams > 1)
	assert(close*40 < samples and hidden*1000 < samples)
	print("PASS dense lanes over %d samples, %d close, %d obscured, %d laden teams" % [samples,close,hidden,teams])
	quit()
