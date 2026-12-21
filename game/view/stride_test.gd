extends SceneTree

const G=preload("../core/grid.gd")
const Sim=preload("../core/voyage.gd")
const Life=preload("life.gd")
const Errands=Life.Errands

# Track people, not lanes. Every foot is in exactly one of the walking,
# waiting and lifting sets, even while the next crew starts approaching.
func feet(town, alpha: float) -> Dictionary:
	var s: Dictionary=town.s
	var result:={}
	for p in s.people.values():
		if p.duty!="flag" or p.phase=="carry": continue
		result[p.id]=Errands.locate(s,p,alpha)
	for a in s.mules:
		if a.phase in ["carry","idle"]: continue
		result[-1-a.id]=Errands.locate(s,a,alpha)
	var stances:=Life.roads(town,alpha)
	for lane in s.carriers:
		if not lane.has("staff"): continue
		var place: Dictionary=stances[lane.id]
		assert(place.feet.size()==lane.staff.size())
		for i in lane.staff.size():
			var id: int=lane.staff[i]
			assert(not result.has(id) and s.people[id].phase=="carry")
			result[id]=place.feet[i]
		if lane.mule:
			assert(not result.has(-1-lane.pack) and place.animal.is_finite())
			result[-1-lane.pack]=place.animal
	for p in s.people.values():
		if p.duty=="flag": assert(result.has(p.id))
	return result

func _init() -> void:
	var sim:=Sim.new()
	sim.begin(144,"race")
	var previous:={}
	var checks:=0
	var transitions:=0
	var turns:={}
	var animals:=0
	var frames:=0
	var longest:=0.
	for tick in 3200:
		sim.advance()
		var town=sim.rival
		var start:=feet(town,0.)
		for p in town.s.carriers:
			if p.mule and p.loaded: animals+=1
			if not p.has("staff"): continue
			if p.get("called",-1)==town.s.tick or p.job<0 and p.wait==1:
				transitions+=1
			assert(p.staff.size()==(0 if p.mule else 1))
			if not p.mule and p.loaded and p.wait:
				var good:String=town.s.freight[p.job].good
				turns[good]=turns.get(good,0)+1
		for id in start:
			if not previous.has(id): continue
			var d: float=start[id].distance_to(previous[id])
			assert(d<.003,str([tick,id,d,previous[id],start[id],town.s.people[id] if id>=0 else town.s.mules[-id-1]]))
			checks+=1
		# At normal pace one step occupies eighteen frames on a 60 Hz
		# display. Watch for sudden reversals between the fixed samples.
		previous=start
		for i in range(1,19):
			var next:=feet(town,i/18.)
			for id in next:
				var mag:float=next[id].distance_to(previous[id])
				longest=maxf(mag,longest)
				frames+=1
			previous=next
	print("Checked %d interpolated steps, longest %.2f pixels"%[frames,longest])
	assert(frames>500000 and longest<4.2)
	assert(checks>10000 and turns.get("log",0)>5 and turns.get("board",0)>5 and animals>25 and transitions>100,str([checks,turns,animals,transitions]))
	print("PASS %d continuous foot and hoof steps, %d crew transitions, %d donkey steps and single carriers for raw timber and boards"%[checks,transitions,animals])
	quit()
