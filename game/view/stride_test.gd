extends SceneTree

const G=preload("../core/grid.gd")
const Sim=preload("../core/voyage.gd")
const Life=preload("life.gd")
const Errands=Life.Errands

# Track people, not lanes. Every foot is in exactly one of the walking,
# waiting and lifting sets, even while the next crew starts approaching.
# With each comes the pace of its duty.
func feet(town, alpha: float) -> Dictionary:
	var s: Dictionary=town.s
	var result:={}
	for p in s.people.values():
		if p.duty!="flag" or p.phase=="carry": continue
		result[p.id]=[Errands.locate(s,p,alpha),Errands.pace_of(s,p,alpha)]
	for a in s.mules:
		if a.phase in ["carry","idle"]: continue
		result[-1-a.id]=[Errands.locate(s,a,alpha),Errands.pace_of(s,a,alpha)]
	var stances:=Life.roads(town,alpha)
	for lane in s.carriers:
		if not lane.has("staff"): continue
		var place: Dictionary=stances[lane.id]
		assert(place.feet.size()==lane.staff.size())
		for i in lane.staff.size():
			var id: int=lane.staff[i]
			assert(not result.has(id) and s.people[id].phase=="carry")
			result[id]=[place.feet[i],Life.pace_of(lane)]
		if lane.mule:
			assert(not result.has(-1-lane.pack) and place.animal.is_finite())
			result[-1-lane.pack]=[place.animal,Life.pace_of(lane)]
	for p in s.people.values():
		if p.duty=="flag": assert(result.has(p.id))
	return result

func _init() -> void:
	var sim:=Sim.new()
	sim.begin(144,"race")
	var view:=Life.new()
	var transitions:=0
	var starts:=0
	var slowest:=INF
	var turns:={}
	var animals:=0
	var frames:=0
	var longest:=0.
	for tick in 3200:
		if tick==1600:
			# One plank from a log: it takes longer until a road is busy
			# enough for a donkey. Watch the second half from there on.
			for wait in 9000:
				if sim.rival.s.carriers.any(func(p):return p.mule):break
				sim.advance()
			view.trail.clear()
		sim.advance()
		var town=sim.rival
		# Whoever was just called and has a whole step ahead of them.
		var called:={}
		for p in town.s.carriers:
			if p.mule and p.loaded: animals+=1
			if not p.has("staff"): continue
			if p.get("called",-1)==town.s.tick or p.job<0 and p.wait==1:
				transitions+=1
			if p.job>=0 and p.called==town.s.tick and absf(p.velocity)>.28 and p.line.size()>2:
				called[p.staff[0] if p.staff else -1-p.pack]=Life.pace_of(p)/1.12
			assert(p.staff.size()==(0 if p.mule else 1))
			if not p.mule and p.loaded and p.wait:
				var good:String=town.s.freight[p.job].good
				turns[good]=turns.get(good,0)+1
		# At normal pace one step occupies eighteen frames on a 60 Hz
		# display. Draw them as the view does: whatever somebody did a
		# moment ago, they walk on from there at the pace of the road.
		view.trail_step=1./18.
		var walked:={}
		for i in range(1,19):
			var next:=feet(town,i/18.)
			for id in next:
				var before:Vector2=view.trail.get(id,Vector2.INF)
				var now:Vector2=view.follow(id,next[id][0],next[id][1])
				if not before.is_finite():continue
				longest=maxf(longest,now.distance_to(before))
				walked[id]=walked.get(id,0.)+now.distance_to(before)
				frames+=1
			for id in view.trail.keys():
				if not next.has(id):view.trail.erase(id)
		# Settlers II: the first step after a call is as long as any other.
		for id in called:
			if not walked.has(id):continue
			starts+=1
			slowest=minf(slowest,walked[id]/called[id])
	view.free()
	print("Checked %d interpolated steps, longest %.2f pixels, %d first steps at no less than %.2f of the pace"%[frames,longest,starts,slowest])
	assert(frames>500000 and longest<2.6 and starts>100 and slowest>.45,str([longest,starts,slowest]))
	assert(turns.get("log",0)>5 and turns.get("board",0)>5 and animals>25 and transitions>100,str([turns,animals,transitions]))
	print("PASS %d continuous foot and hoof steps, %d crew transitions, %d donkey steps and single carriers for raw timber and boards"%[frames,transitions,animals])
	quit()
