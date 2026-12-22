extends "../tests/play_scene.gd"

const Watch=preload("watch.gd")
const Guests=preload("guests.gd")

func run() -> void:
	var walking:=0
	var waiting:=0
	var pace:=0.
	var frames:={}
	# The bounds were set for a 62 px/s yard walk; everyone now walks at
	# the one Settlers II pace.
	var scale:float=Watch.Rounds.PACE/62.
	for kind in Watch.Book.GARRISONS:
		for i in Watch.Book.GARRISONS[kind].capacity:
			if not Watch.shown(kind,i):continue
			var prev:Dictionary=Watch.patrol(kind,i,0.)
			var facing:={}
			for k in range(1,1201):
				var stance:=Watch.patrol(kind,i,k/120.)
				var stride:float=prev.point.distance_to(stance.point)*120.
				if stance.walking and prev.walking:
					assert(stride>=60.*scale and stride<79.*scale,str([kind,i,k,stride]))
					pace+=stride
					walking+=1
					assert((stance.point.x<prev.point.x)==stance.left)
					if kind=="picket":frames[stance.frame]=true
				elif not stance.walking and not prev.walking:
					assert(stride<.001)
					waiting+=1
				assert(stride<=79.*scale)
				facing[stance.left]=true
				prev=stance
			assert(facing.size()==2)
	assert(frames.size()==8 and waiting>walking and walking>1900/scale)
	for kind in Watch.Book.GARRISONS:
		for side in G.STEPS:
			var flag:Vector2=G.pos(G.HOME+side)
			for i in Watch.Book.GARRISONS[kind].capacity:
				if i in Watch.LEVELS or not Watch.shown(kind,i):continue
				for k in 601:
					var foot:Vector2=Watch.patrol(kind,i,k/100.,0,side).point
					assert(absf(foot.x-flag.x)>10. or absf(foot.y-flag.y)>42.,str([side,kind,i,k,foot,flag]))
	for k in 700:
		var t:=k/120.
		assert(Guests.host(t)==Guests.greeting(t).point)
		assert(Guests.host(t).distance_to(Guests.host(t+.01))<.76*scale)
	start()
	var sim=game.sim
	sim.begin(144,"village")
	for turn in 4:
		game.Lens.turn=turn
		for cell in sim.sections.flags:
			var pin:Vector2=game.Lens.ground(sim.s,cell)
			assert(game.flag_at(pin)==cell)
			assert(game.flag_at(pin+Vector2(14,-27))==cell)
	game.Lens.turn=0
	# A legal picket plot south of the prepared village.
	var cell:=G.at(3,5)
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
			var spot:=Watch.duty(sim,guard,0,j/6.)
			if i<3:
				assert(not spot)
				continue
			assert(spot)
			if last==Vector2.INF:assert(spot.point==Watch.Doors.entry(sim.s,cell))
			else:assert(last.distance_to(spot.point)<1.33*scale)
			last=spot.point
		if i in [3,6,9,12,15,18,21,24,27]:await frame("step%d"%i)
		sim.advance()
		if i in [31,35,39,43,47,51,55,59,63,67]:
			await frame("patrol%d"%i)
	await frame("rest")
	await restore_shot("rest","again")
	for side in G.STEPS:await emerge(side)
	print("PASS %d patrol steps at %.1f pixels per game second, %d planted rests and both turns at all posts"%[walking,pace/walking,waiting])
	await finish()

func emerge(side: int) -> void:
	var town=game.Sim.new()
	# The nearest shore plot that takes a picket facing every way, four
	# edges clear of the Hall.
	var cell:=G.at(6,4)
	town.begin(144,"shore")
	assert(town.build(cell,"picket",true,side)=="")
	town.s.sites[cell].ready=true
	game.replace_game(town,G.pos(cell)+Vector2(0,-29),3.2)
	game.set_speed(0)
	game.hidden_ui=true
	for i in 250:
		town.advance()
		if Watch.Guard.roster(town.s,cell):break
	var g:Dictionary=Watch.Guard.roster(town.s,cell).front()
	var walking:=0
	var behind:=0
	var patrolling:=false
	var resting:=false
	for i in 38:
		var life=game.world.life
		life.refresh(town,Rect2(-600,-600,1200,1200),0.)
		var items:=[]
		Watch.collect(life,items)
		var walk:=items.filter(func(piece):return piece[1]=="guard" and piece[3].id==g.id)
		var posted:=items.filter(func(piece):return piece[1]=="watch" and piece[2]==G.pos(cell))
		assert(posted.size()==1)
		assert(walk.size()+posted[0][4].size()==int(i>=3))
		if posted[0][4]:
			var stance:Dictionary=posted[0][4][0][3]
			if stance.walking:
				assert(not stance.toward.is_zero_approx())
				patrolling=true
			else:resting=true
		if walk:
			assert(not patrolling and not resting)
			var foot:Vector2=walk[0][2]
			assert(absf(walk[0][0]-foot.y)<.1)
			if walk[0][0]<G.pos(cell).y:behind+=1
			walking+=1
		if i in [3,9,16,30]:await frame("gate%d-%d"%[side,i])
		town.advance()
	# A guard walks behind the post only from a flag farther back. The flags
	# of a row (one step either way) now stand level with the post.
	assert(walking>0 and (G.pos(G.HOME+side).y<0.)==(behind>0),str([side,walking,behind]))
	assert(patrolling and resting)
