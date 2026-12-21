extends "../tests/play_scene.gd"

const Shift=preload("../tests/shift.gd")
const Pack=preload("pack.gd")
const Life=preload("life.gd")
const Craft=preload("craft.gd")
const Stable=Craft.YARDS.stable
const Duties=preload("../interface/duties.gd")
var led:=0
var delivered:=0

func halter() -> void:
	assert(Stable.STOCK.size()==Stable.PER_BANK)
	var lifting:=0
	for frame in range(1,Stable.PER_BANK):
		var pos:Array=Stable.STOCK[frame]
		var phase:=(frame-1.)/(Stable.PER_BANK-2)
		var feet:Vector2=pos[0]
		var pad:Vector2=pos[3]
		# The road and the yard use the identical ring on every step.
		assert(feet+Pack.KNOT.RING[pos[2]]==pos[1])
		if phase<.486:assert(pad==Vector2(-45,1))
		if phase>.689:assert(pad==feet)
		if pad.y< -6:lifting+=1
		if phase>.76:
			var person:Vector2=Stable.CAST[10][frame]
			assert(person.x>pos[1].x and person.distance_to(feet)<43.)
			assert(Duties.busy("stable",0,phase)=="Leading the donkey")
		var last:Array=Stable.STOCK[frame-1]
		assert(feet.distance_to(last[0])<2.1 and pad.distance_to(last[3])<3.1)
	assert(lifting>18)
	for n in 4:
		for kind in Craft.ANIMALS:
			var moving={}
			var group=Craft.ANIMALS[kind]
			for i in group.PER_BANK:
				var pose:=Craft.graze(kind,n,124,i/6.)
				assert(Craft.Frames.path(group,pose)==group.TEXTURES[n%group.TEXTURES.size()])
				moving[Craft.Frames.origin(group,pose)]=true
			assert(moving.size()>=12)

func lead(n:int) -> void:
	var sim=game.Sim.new()
	sim.begin(144,"village",n)
	var cell:=Shift.fit(sim,"stable",G.STEPS[n])
	var b:Dictionary=sim.s.sites[cell]
	var s:Dictionary=sim.s
	for plot in s.sites:
		if plot!=cell:s.sites[plot].paused=true
	var start:int=sim.amount(G.HOME,"mule")
	var teams:int=s.team
	assert(b.stock=={"water":1,"leather":1,"grain":1})
	b.progress=.828*sim.work_seconds(b)
	game.replace_game(sim,G.pos(cell)+Vector2(0,-12),3.2)
	game.set_speed(0)
	game.hidden_ui=true
	await frame("lead%d"%n)
	await restore_shot("lead%d"%n,"lead%d-saved"%n)
	sim=game.sim
	s=sim.s
	b=s.sites[cell]
	assert(Shift.until(sim,func():return b.output==1,60))
	b.paused=true
	assert(s.made.mule==1 and s.team==teams and sim.amount(cell,"mule")==1)
	# One person now leads that animal to the Hall. It only joins a
	# team when a reinforced road calls for it.
	var visible:=0
	for i in 800:
		sim.advance()
		for carrier in s.carriers:
			if not carrier.loaded or Life.Haul.outside(s,carrier)!="mule":continue
			var pose:=Life.stance(carrier,sim,0.)
			assert(carrier.staff.size()==1 and pose.animal.is_finite())
			var dir:=Life.road_direction(carrier,0.)
			var rig:=Pack.pose(sim,carrier,dir,pose.centre-pose.animal,0.)
			assert(rig.leading and rig.row<4 and rig.scale==.68)
			if not visible and carrier.velocity:
				game.center=pose.animal+Vector2(0,-13)
				await frame("road%d"%n)
			visible+=1
		if sim.amount(G.HOME,"mule")>start:break
	assert(visible>0 and sim.amount(G.HOME,"mule")==start+1)
	assert(s.team==teams and sim.amount(cell,"mule")==0 and b.output==1)
	led+=visible
	delivered+=1

func run() -> void:
	start()
	halter()
	for n in 4:await lead(n)
	print("PASS 303 halter and saddle positions, resting livestock, %d led steps and %d deliveries to the Hall"%[led,delivered])
	await finish()
