extends SceneTree

const G = preload("../core/grid.gd")
const Sim = preload("../core/voyage.gd")
const Life = preload("life.gd")

# A passing pair has the same clearance wherever it crosses the map,
# including exactly on and astride negative strip boundaries.
func crossing(at: float, signum: float) -> void:
	var s:={"people":{},"carriers":[],"mules":[]}
	var places:={}
	for i in 2:
		var foot:=Vector2(at+(i-.5)*8.*signum,-32)
		s.people[i]={"id":i,"duty":"flag","home":1}
		s.carriers.append({"staff":[i],"mule":false})
		places[i]={"feet":[foot],"gather":1.}
	Life.Passing.clear_path(places,s,0.)
	assert(places[0].by.is_equal_approx(Vector2(-5.*signum,0)))
	assert(places[1].by.is_equal_approx(Vector2(5.*signum,0)))

func _init() -> void:
	for x in [-129,-64,-27,0,45,63,64,126]:
		crossing(x,1.)
		crossing(x,-1.)
	var sim := Sim.new()
	sim.begin(144,"race")
	var samples := 0
	var close := 0
	var hidden := 0
	var teams := 0
	var participants := 0
	var overlaps := 0
	var obscured := 0
	var through := 0
	var scene := Life.new()
	for tick in 10800:
		sim.advance()
		var town = sim.rival
		var stances:=Life.roads(town,tick%17/17.0)
		var spots := PackedVector2Array()
		var bodies := PackedVector2Array()
		for p in town.s.carriers:
			if not p.has("staff"): continue
			var stance: Dictionary=stances[p.id]
			# The centre of a two-person load is unoccupied. Measure the lead
			# resident, then every member of both teams, including the mule.
			var pos: Vector2=stance.feet[0]
			samples += 1
			for prev in spots:
				var gap := (pos-prev).abs()
				if gap.x < 13 and gap.y < 27:
					close += 1
				if gap.x < 8 and gap.y < 18:
					hidden += 1
			spots.append(pos)
			# Every helper and pack animal needs room, even when both
			# endpoints of the next section are busy. Sample between ticks.
			var group: Array=stance.feet.duplicate()
			if stance.animal.is_finite(): group.append(stance.animal)
			for foot in group:
				participants += 1
				for prev in bodies:
					var gap: Vector2 = (foot-prev).abs()
					if gap.x<13 and gap.y<27:
						overlaps += 1
					if gap.x<8 and gap.y<18:
						obscured += 1
					if gap.x<5 and gap.y<10:
						through += 1
			bodies.append_array(PackedVector2Array(group))
			if not p.mule or not p.loaded:
				continue
			teams += 1
			var animal: Vector2=stance.animal
			scene.carriers = {p.id:pos}
			scene.mules = {p.id:animal}
			assert(scene.find_person(animal - Vector2(0,12)) == p.id)
			assert(scene.find_person(pos - Vector2(0,16)) == p.id)
			var path:=Sim.Relay.FlagStore.track(p)
			for cell in [path.front(),path.back()]:
				if town.s.sites.has(cell):
					assert(animal.distance_to(G.pos(cell))>40.,str([cell,G.pos(cell),animal,p]))
	scene.free()
	# A brief brush of sleeves is natural. Avoid hiding whole workers.
	assert(samples > 30000 and teams > 1)
	assert(close*40 < samples and hidden*1000 < samples,str([samples,close,hidden]))
	print("Checked %d travellers, %d close, %d partially covered, %d coincident"%[participants,overlaps,obscured,through])
	assert(participants>41000 and overlaps*30<participants)
	assert(obscured*500<participants and through==0)
	print("PASS dense lanes over %d samples, %d close, %d obscured, %d laden teams" % [samples,close,hidden,teams])
	quit()
