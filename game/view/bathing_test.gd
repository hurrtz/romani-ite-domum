extends "../tests/play_scene.gd"

# The bathhouse of every people at work: the keeper walks without a jump from
# the furnace to the logs and back, holds what is carried and lays it where the
# fire is; the pool is filled in the heat; and bathers come by the roads.
const Shift=preload("../tests/shift.gd")
const Bathing=preload("bathing.gd")
const Pen=Bathing.Pen
const Lens=Bathing.Lens
const Climate=Bathing.Climate
const Approach=Bathing.Approach
const Air=Climate.Air

# The whole round, a tenth of a tick at a time.
func rounds() -> void:
	for n in 5:
		var place:Dictionary=Bathing.PLACES[n]
		for side in [-3,-2,-1,1,2,3]:
			var axis:=Pen.direction(n,"bath",side)
			var way:=Bathing.yard(n,axis)
			assert(way.size()>=4 and way[0]!=way[-1])
			for job in [[place.pile,place.rest,"log",place.logs,place.fire],[way.size()-1,place.pool,"water",Vector2(way[-1])*axis,place.basin]]:
				# Near enough to reach with both arms.
				assert(way[job[0]].distance_to(job[3]*axis)<19. and way[job[1]].distance_to(job[4]*axis)<19.,str([n,job]))
				var last:=way[place.rest]
				var phases:=[]
				var t:=0.
				while true:
					var act:=Bathing.motion(way,place.rest,job[0],job[1],job[2],t)
					assert(act.at.distance_to(last)<=.1*Approach.DISTANCE_PER_TICK+.01,str([n,side,t,act]))
					last=act.at
					var phase:="rest" if act.has("since") else ("lift" if act.lifting else "lay") if act.has("down") else "carry" if act.good else "walk"
					if not phases or phases[-1]!=phase:phases.append(phase)
					if act.has("down"):
						assert(act.down>=0. and act.down<=1. and act.at==way[job[0] if act.lifting else job[1]])
					if phase=="rest":break
					t+=.1
				assert(phases.slice(-1)==["rest"] and last==way[place.rest] and t<Climate.BURN*.2)
				assert(phases==(["walk","lift","carry","lay","rest"] if job[1]==place.rest else ["walk","lift","carry","lay","walk","rest"]),str([n,phases]))

func town(culture:int,land:=0) -> Array:
	var sim=game.Sim.new()
	var options:={"size":2,"resources":2,"supplies":2,"seasons":true}
	if land:options.landscape=land
	sim.begin(144,"village",culture,options)
	var cell:int=Shift.fit(sim,"bath",G.STEPS[0])
	for kind in ["saw","joiner"]:Shift.fit(sim,kind,G.STEPS[0])
	return [sim,cell]

func show_at(sim,cell:int,tick:int,lit:int) -> void:
	sim.s.tick=tick
	if lit:sim.s.sites[cell].lit=lit
	else:sim.s.sites[cell].erase("lit")
	Climate.refresh(sim)
	game.replace_game(sim,G.pos(cell)-Vector2(0,20),3.)
	game.set_speed(0)
	game.hidden_ui=true

# The fire burns only while a piece is in use in the cold, dies down towards
# its end and is higher again as soon as the next log lies in it.
func fires() -> void:
	for n in 5:
		var made:=town(n)
		var sim=made[0]
		var cell:int=made[1]
		var b:Dictionary=sim.s.sites[cell]
		var start:=9000+600
		show_at(sim,cell,start+60,start+Climate.BURN)
		assert(sim.air==Air.COLD and Bathing.heated(sim,b))
		await frame("lit%d"%n)
		var spot:Vector3i=Vector3i(cell,Bathing.ROLE,0)
		assert(game.world.life.staff.feet.has(spot),str(n))
		assert(game.world.life.Hearth.heat(sim,cell)==1.)
		var power:=[]
		for t in [1,40,300,449]:
			sim.s.tick=start+t
			power.append(Bathing.blaze(sim,b,0.))
		assert(power[0]<.5 and power[1]==1. and power[2]==1. and power[3]<.5,str(power))
		sim.s.tick=start+Climate.BURN
		Climate.refresh(sim)
		assert(Bathing.blaze(sim,b,0.)==0. and game.world.life.Hearth.heat(sim,cell)==0.)
		# Whoever is out of its reach has rime on the walls.
		for other in sim.s.sites:
			var kind:String=sim.s.sites[other].kind
			if kind=="saw":assert(Bathing.chill(sim,other)==Bathing.RIME)
			if kind in ["bath","hall"]:assert(Bathing.chill(sim,other)==Color.WHITE)
		show_at(sim,cell,start+60,0)
		await frame("cold%d"%n)
		# In a heatwave the furnace stays out and the pool is filled.
		start=12000+4500+600
		show_at(sim,cell,start+60,start+Climate.BURN)
		assert(sim.air==Air.HOT and not Bathing.heated(sim,b) and Climate.lit(sim.s,b))
		await frame("hot%d"%n)
		assert(game.world.swelter.visible and Bathing.blaze(sim,b,0.)==0.)

# Bathers leave a house, keep to the road and go home again.
func visitors() -> void:
	var made:=town(0)
	var sim=made[0]
	var cell:int=made[1]
	var start:=9000+600
	show_at(sim,cell,start,start+Climate.BURN)
	await frame("empty road")
	var last:={}
	var seen:=0
	var most:=0
	for t in range(1,Climate.BURN):
		sim.s.tick=start+t
		if t==Climate.BURN/2:sim.s.sites[cell].lit=start+Climate.BURN*2
		var objects:=[]
		game.world.life.refresh(sim,Rect2(-9000,-9000,18000,18000),0.)
		Bathing.collect(game.world.life,objects,cell)
		var now:={}
		for obj in objects:
			assert(obj[1]=="bather" and obj[2].is_finite())
			# The same person took no more than a step since the last tick, or
			# has just come out of a door.
			var from:Array=last.values().filter(func(p):return p.distance_to(obj[2])<Approach.DISTANCE_PER_TICK*1.8)
			var doors:Array=sim.s.sites.keys().filter(func(site):return (Lens.pos(site)+Bathing.Doors.entry(sim.s,site)).distance_to(obj[2])<Approach.DISTANCE_PER_TICK*1.8)
			assert(from or doors,str([t,obj,last]))
			now[now.size()]=obj[2]
		seen+=objects.size()
		most=maxi(most,objects.size())
		last=now
	assert(seen>20 and most<=5,str([seen,most]))
	# Nobody comes to a bathhouse without a fire.
	Bathing.rounds.clear()
	sim.s.sites[cell].erase("lit")
	Climate.refresh(sim)
	for t in 300:
		sim.s.tick+=1
		var objects:=[]
		Bathing.collect(game.world.life,objects,cell)
		assert(not objects)

func run() -> void:
	rounds()
	start()
	await fires()
	await visitors()
	print("PASS the keeper's round, the fire, rime and heat, and the bathers")
	await finish()
	quit()
