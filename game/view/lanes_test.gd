extends SceneTree

const G = preload("../core/grid.gd")
const Sim = preload("../core/voyage.gd")
const Life = preload("life.gd")

# Test the whole curve, independent of which road shapes happen to
# get used during the race. Reversing the street must mirror the lanes.
func bends() -> void:
	var way=Life.Errands.Way
	var at:=G.at(-5,-6)
	for approach in G.ROADS:
		for departure in G.ROADS:
			if approach==-departure:continue
			var route:=[at-approach,at,at+departure]
			var back:=[route[2],at,route[0]]
			var prev:=G.pos(route[0])
			for j in range(1,201):
				var u:=j*.01
				var foot:Vector2=way.street(route,u,Vector2.ZERO,Vector2.ZERO,5.)
				var reverse:Vector2=way.street(back,2.-u,Vector2.ZERO,Vector2.ZERO,5.)
				var centre:Vector2=way.street(route,u,Vector2.ZERO,Vector2.ZERO,0.)
				assert(foot.lerp(reverse,.5).distance_to(centre)<.001)
				assert(foot.distance_to(centre)<=5.001)
				var edge:=G.pos(at)-G.pos(route[0]) if u<=1 else G.pos(route[2])-G.pos(at)
				if approach==departure:assert((foot-prev).dot(edge)>0.)
				assert(foot.distance_to(prev)<1.50)
				prev=foot

func _init() -> void:
	bends()
	race(false)
	race(true)
	quit()

func race(single_hall:bool) -> void:
	var sim := Sim.new()
	if single_hall:sim.begin_free(144,"race")
	else:sim.begin(144,"race")
	var samples := 0
	var close := 0
	var hidden := 0
	var teams := 0
	var participants := 0
	var overlaps := 0
	var obscured := 0
	var through := 0
	var scene := Life.new()
	var contact:={}
	var peak:=0
	var unchanged:=0
	for tick in 10800:
		sim.advance()
		var town = sim.rival
		var stances:=Life.roads(town,tick%17/17.0)
		var spots := PackedVector2Array()
		var bodies := PackedVector2Array()
		var ids:=[]
		for p in town.s.carriers:
			if not p.has("staff"): continue
			var stance: Dictionary=stances[p.id]
			# The position sampled for the camera, with no neighbour
			# information, must match the one in the entire crowd.
			var solitary:=Life.stance(p,town,tick%17/17.)
			assert(stance.feet==solitary.feet and stance.animal==solitary.animal and stance.centre==solitary.centre)
			unchanged+=1
			# The centre of a two-person load is unoccupied. Measure the lead
			# resident, then every member of both teams, including the mule.
			var pos:Vector2=stance.feet[0]
			var indoors:=Life.Haul.inside(town.s,p,tick%17/17.)
			# Keep checking the entire crew geometry above. Count visible
			# overlap in projection only while a person is on the street.
			if indoors!=0:
				samples+=1
				var head:=Sim.Relief.lift(town.s,pos)
				for prev in spots:
					var gap:Vector2=(head-prev).abs()
					if gap.x<13 and gap.y<27:close+=1
					if gap.x<8 and gap.y<18:hidden+=1
				spots.append(head)
			# Crossings and a shared gate may briefly overlap. Detect
			# two people getting stuck in lockstep for a whole trip.
			var group: Array=stance.feet.duplicate()
			if stance.animal.is_finite(): group.append(stance.animal)
			var members:Array=p.staff.duplicate()
			if p.mule:members.append(-1-p.pack)
			elif stance.animal.is_finite():members.append(-100-p.id)
			if indoors>=0:
				group.remove_at(indoors)
				members.remove_at(indoors)
			for index in group.size():
				group[index]=Sim.Relief.lift(town.s,group[index])
				var foot:Vector2=group[index]
				participants += 1
				for j in bodies.size():
					var gap: Vector2 = (foot-bodies[j]).abs()
					if gap.x<13 and gap.y<27:
						overlaps += 1
					if gap.x<8 and gap.y<18:
						obscured += 1
					if gap.x<5 and gap.y<10:
						through += 1
						var key:=Vector2i(members[index],ids[j])
						var pair:Vector2i=contact.get(key,Vector2i(-2,0))
						var duration:=pair.y+1 if pair.x==tick-1 else 1
						contact[key]=Vector2i(tick,duration)
						peak=maxi(peak,duration)
			ids.append_array(members)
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
	# A carrier now turns at the flag for the next load instead of
	# walking to the middle of the road, so more of the people on the
	# street are at a flag, where roads meet: 4.3% of them stand close
	# and 2.0% are partly hidden in the single town, from 3.6% and 1.5%.
	assert(samples > 30000 and teams > 1)
	print(unchanged," full formations, ",samples," street samples, ",close," close, ",hidden," obscured")
	print("Checked %d travellers, %d close, %d partially covered, %d coincident"%[participants,overlaps,obscured,through])
	print("Longest crossing ",peak," ticks")
	# With buildings at native size 4.6% to 4.8% stand close and 2.0% to
	# 2.2% are partly hidden, depending on where the doors of a shore sit.
	assert(unchanged>=samples and close*20<samples and hidden*42<samples,str([samples,close,hidden]))
	assert(participants>41000 and overlaps*12<participants)
	assert(obscured*25<participants and through*50<participants and peak<=10)
	print("PASS dense lanes over %d samples, %d close, %d obscured, %d laden teams" % [samples,close,hidden,teams])
