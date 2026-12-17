extends "../tests/play_scene.gd"

const Watch=preload("watch.gd")
const Guests=preload("guests.gd")

func run() -> void:
	var walking:=0
	var waiting:=0
	var pace:=0.
	var frames:={}
	for kind in Watch.POSTS:
		for i in Watch.POSTS[kind].size():
			var prev:Dictionary=Watch.patrol(kind,i,0.,false)
			var facing:={}
			for k in range(1,1201):
				var stance:=Watch.patrol(kind,i,k/120.,false)
				var stride:float=prev.point.distance_to(stance.point)*120.
				if stance.walking and prev.walking:
					assert(stride>=60. and stride<79.,str([kind,i,k,stride]))
					pace+=stride
					walking+=1
					assert((stance.point.x<prev.point.x)==stance.left)
					if kind=="picket":frames[stance.frame]=true
				elif not stance.walking and not prev.walking:
					assert(stride<.001)
					waiting+=1
				assert(stride<=79.)
				facing[stance.left]=true
				prev=stance
			assert(facing.size()==2)
	assert(frames.size()==8 and waiting>walking and walking>1900)
	for k in 700:
		var t:=k/120.
		assert(Guests.host(t)==Guests.greeting(t).point)
		assert(Guests.host(t).distance_to(Guests.host(t+.01))<.76)
	start()
	var sim=game.sim
	sim.begin(144,"village")
	var cell:=G.at(4,4)
	assert(sim.build(cell,"picket")=="")
	for i in 1300:
		sim.advance()
		if Watch.Guard.roster(sim.s,cell):break
	assert(Watch.Guard.roster(sim.s,cell).size()==1)
	game.center=G.pos(cell)+Vector2(12,-34)
	game.magnification=3.2
	game.hidden_ui=true
	var guard:Dictionary=Watch.Guard.roster(sim.s,cell).front()
	assert(guard.arrived==sim.s.tick and Watch.Guard.valid(sim.s))
	for bad in [-1,sim.s.tick+1,0.,true]:
		guard.arrived=bad
		assert(not Watch.Guard.valid(sim.s))
	guard.arrived=sim.s.tick
	await frame("entered")
	await restore_shot("entered","inside")
	sim=game.sim
	guard=Watch.Guard.roster(sim.s,cell).front()
	var last:=Vector2.INF
	for i in 72:
		for j in 6:
			var spot:=Watch.duty(sim,guard,0,j/6.,false)
			if i<3:
				assert(not spot)
				continue
			assert(spot)
			if last==Vector2.INF:assert(spot.point==Watch.Doors.entry(sim.s,cell))
			else:assert(last.distance_to(spot.point)<1.33)
			last=spot.point
		if i in [3,6,9]:await frame("step%d"%i)
		sim.advance()
		if i in [31,35,39,43,47,51,55,59,63,67]:
			await frame("patrol%d"%i)
	await frame("rest")
	await restore_shot("rest","again")
	print("PASS %d patrol steps at %.1f pixels per game second, %d planted rests and both turns at all posts"%[walking,pace/walking,waiting])
	await finish()
