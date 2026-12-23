extends SceneTree

const G = preload("../core/grid.gd")
const Sim = preload("../core/voyage.gd")
const Life = preload("life.gd")

# Test the whole curve, independent of which road shapes happen to
# get used during the race. Reversing the street must mirror the lanes.
func bends() -> void:
	var way=Life.Errands.Way
	var at:=G.at(-5,-6)
	for approach in G.STEPS:
		for departure in G.STEPS:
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

func thresholds() -> void:
	var sim:=Sim.new()
	for culture in Sim.Communities.NAMES.size():
		sim.begin_free(144,"shore",culture)
		for face in G.FAN:
			sim.s.sites[G.HOME].facing=face
			threshold(sim,culture)
	Life.Lens.turn=0

func threshold(sim:Sim,culture:int) -> void:
	var flag:=sim.front(G.HOME)
	var path:=[flag,G.HOME]
	for kind in Life.Doors.Pen.TYPES:
		if not Life.Doors.list(culture,kind):continue
		sim.s.sites[G.HOME].kind=kind
		for turn in 4:
			Life.Lens.turn=turn
			var door:=Life.Doors.entry(sim.s,G.HOME)
			var to:=Life.Lens.pos(G.HOME)+door
			var leaf:=Vector2i(G.HOME,Life.Doors.place(culture,kind).z)
			for animal in [false,true]:
				var p:={"line":path,"staff":[] if animal else [1],"mule":animal,"forward":true,
					"job":-1,"receipt":{"tick":0,"mule":animal,"loads":[{"order":5,"good":"log"}]},"loaded":false,"wait":1,"velocity":0.,"position":1.}
				assert(Life.endpoint(p,sim,G.HOME,flag)==door)
				sim.s.tick=0
				p.velocity=1.
				var last:=Life.midpoint(p,sim,0.)
				for frame in range(1,31):
					var foot:=Life.midpoint(p,sim,frame/30.)
					if frame==18:
						var openings:={}
						Life.Doors.approach(openings,sim,p,foot,frame/30.)
						assert(openings.get(leaf)==1.)
					# On the diagonal faces the drawn door is barely a few pixels
					# from the flag, so the carrier's stance can lie past the
					# sill. Every frame still brings the carrier nearer the door.
					assert(foot.distance_to(to)<last.distance_to(to))
					last=foot
				assert(last.is_equal_approx(to))
				# From a longer road the last part of the link is behind the door.
				var road:={"line":[flag+1,flag],"trip":[flag+1,flag,G.HOME],"forward":true,"position":2.,"velocity":.3}
				assert(Life.Haul.in_door(sim.s,road,1.) and Life.Errands.Way.room(sim.s,G.HOME,flag)>0.)
				road.position=1.2
				assert(not Life.Haul.in_door(sim.s,road,0.))

func _init() -> void:
	thresholds()
	bends()
	race(false)
	race(true)
	quit()

func race(single_hall:bool) -> void:
	var sim := Sim.new()
	if single_hall:sim.begin_free(144,"race")
	else:sim.begin(144,"race")
	var samples := 0
	var people:=0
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
	# The Free Play Hall now reserves four neighbours. The new road
	# layout has fewer visible journeys in the opening. Check that
	# original window, then keep sampling to cover the same crowd.
	# The length of an errand follows the drawn door, so new pictures shift
	# the count a little (22,488 before 2026-12-23, 21,393 since).
	for tick in 22000:
		if tick==11400:assert(samples>20000 and teams>1)
		if tick>=11400 and participants>=44000:break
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
			var pos:Vector2=stance.feet[0] if stance.feet else stance.animal
			assert(pos.is_finite() and (stance.feet or p.mule))
			var indoors:=Life.Haul.inside(town.s,p,tick%17/17.)
			# Keep checking the entire crew geometry above. Count visible
			# overlap in projection only while a person is on the street.
			if p.mule and not p.staff and Life.Haul.in_door(town.s,p,tick%17/17.):
				var track:=Life.Haul.track(p)
				var door:int=track.back() if p.position*2.>track.size()-1 else track.front()
				assert(stance.animal.distance_to(G.pos(door)+Life.Doors.entry(town.s,door))<5.)
				continue
			if indoors!=0:samples+=1
			if indoors!=0 and stance.feet:
				people+=1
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
					var flag:int=town.front(cell)
					var stop:=G.pos(cell)+Life.Doors.entry(town.s,cell)
					var u:=Life.Haul.along(p,tick%17/17.)*(path.size()-1)
					var left:=u if cell==path.front() else path.size()-1-u
					if left<.25:
						assert(Geometry2D.get_closest_point_to_segment(animal,G.pos(flag),stop).distance_to(animal)<7.,str([cell,animal,stop,flag,path,left]))
	scene.free()
	# A brief brush of sleeves is natural. Avoid hiding whole workers.
	# Measure the extra traffic at shared flags as well as mid-road.
	print(unchanged," full formations, ",samples," street samples, ",people," human leads, ",close," close, ",hidden," obscured")
	print("Checked %d travellers, %d close, %d partially covered, %d coincident"%[participants,overlaps,obscured,through])
	print("Longest crossing ",peak," ticks")
	# The tighter Free Play survey concentrates relays on the same roads.
	# Count human leads separately from pack animals.
	# Keep the full crowd limits and the ten-beat lockstep bound below.
	# The equilateral lattice puts 2.3 times as many points on each screen
	# pixel as the old 2:1 grid, so neighbouring streets sit closer in the
	# picture. The crowd bounds allow a little of that, not all of it.
	assert(unchanged>=samples and people>10000 and close*17<people and hidden*30<people,str([people,close,hidden]))
	# Carriers who turn round at once are out on the street for less long.
	assert(participants>30000 and overlaps*12<participants)
	assert(obscured*25<participants and through*50<participants and peak<=10)
	print("PASS dense lanes over %d samples, %d close, %d obscured, %d laden teams" % [samples,close,hidden,teams])
