extends "../tests/play_scene.gd"

const Shift = preload("../tests/shift.gd")
const Cargo = preload("freight.gd")
const Haul = preload("hauling.gd")
const Life = preload("life.gd")
const Modest = preload("../tests/modest.gd")

# At the bottom of the stoop the hands must actually reach the same
# spot as the resting parcel, from either end of the road.
func contact(town,p:Dictionary,cell:int,slot:int,alpha:float,lifting:=false) -> void:
	var original:=Haul.Lens.turn
	for bearing in 4:
		Haul.Lens.turn=bearing
		var stance:=Life.stance(p,town,alpha)
		# Both times they stand on the road and face the pile.
		var facing:=Life.Pen.Face.of(-stance.axis if lifting else stance.axis)
		var frame:=Haul.lift(town.s,p,alpha,1,0)
		var hand:Vector2=stance.centre+Cargo.Porters.hold(facing,frame,false)
		var spot:=Cargo.place(cell,slot)
		assert(frame==11 and hand.distance_to(spot)<.01,str([bearing,hand,spot,frame]))
	Haul.Lens.turn=original

func waiting(cell: int) -> int:
	var objects := []
	game.world.life.collect_roadside(objects)
	for obj in objects:
		if obj[1]=="stack" and obj[3]==cell:
			return obj[4].size()
	return 0

func run() -> void:
	start()
	var town = game.sim
	town.begin(144,"shore")
	Modest.shrink(town,true)
	var a := G.at(-3,0)
	var flag := G.at(-3,1)
	assert(town.pave(G.at(0,1),flag)=="")
	town.put(a,"lodge",true)
	town.s.sites[a].paused = true
	town.s.sites[a].stock.log = 1
	town.reindex()
	var p: Dictionary = town.s.carriers.filter(func(c):return c.line.back()==a).front()
	for b in town.s.sites.values(): b.paused=true
	# The door and the road each have one resident, both walking from home.
	var crossing: Dictionary = town.s.carriers.filter(func(c):return c.line.has(flag) and c.line.size()>2).front()
	var from_home:=false
	town.request(a,G.HOME,"log")
	game.hidden_ui = true
	game.magnification = 3.2
	game.center = G.pos(flag)+Vector2(36,-12)
	var grips := {}
	var stages := {}
	var end_steps := 0
	var booked:=-1
	for tick in 300:
		town.advance()
		if p.has("staff"):
			if p.job>=0:
				var slot:int=town.s.freight[p.job].berth
				if booked==-1:booked=slot
				# The first place of the pile is its middle.
				assert(slot==booked and slot==0)
			assert(from_home and p.staff.size()==1)
		elif not from_home and p.crew:
			from_home=true
			for id in p.crew:
				assert(town.s.people[id].phase=="out")
		var crew := Haul.hands(town.s,p)
		var load := Haul.goods(town.s,p)
		var age: int = town.s.tick-p.receipt.tick if p.runs else -1
		if age<0 and p.loaded:
			assert(crew==1 and load=="log")
			if p.wait:
				for phase in [0.,.2,.4,.6,.8,.9]:
					grips[Haul.lift(town.s,p,phase,crew,0)] = true
		if tick<3 or p.wait or age in [0,1,2,3,4]:
			await frame("timber%02d"%tick)
		if age>=0:
			stages[age] = true
			assert(town.s.handoffs==1 and town.s.deliveries==0)
			assert(waiting(flag)==age)
			if age==Haul.Relay.RELEASE_TICKS:
				# On the way back with empty hands.
				assert(load=="" and not p.has("staff") and town.s.people[p.crew[0]].since==town.s.tick)
				assert(Haul.rising(town.s,town.s.people[p.crew[0]],0.)==11 and Haul.rising(town.s,town.s.people[p.crew[0]],.6)==0)
				break
			# The last step in ends with the load on the pile.
			assert(load=="log" and p.staff.size()==1 and Cargo.transfer(town.s,p,.4).z==0.)
			var to:=Cargo.transfer(town.s,p,.99)
			assert(Vector2(to.x,to.y)==Cargo.place(flag,booked) and to.z>.98)
			contact(town,p,flag,booked,1.)
			if DisplayServer.get_name()!="headless":
				assert(not game.world.life.lifters.has(p.id) and game.world.life.carriers.has(p.id))
		elif p.loaded and not p.wait and p.velocity:
			end_steps += 1
	assert(grips.has_all([8,9,10,11]) and stages.has_all([0,1]) and end_steps>=3)
	assert(Shift.until(town,func():return crossing.loaded,180))
	var raised:=Cargo.transfer(town.s,crossing,0.)
	assert(Vector2(raised.x,raised.y)==Cargo.place(flag,booked) and raised.z==1.)
	assert(Cargo.transfer(town.s,crossing,.99)==raised)
	contact(town,crossing,flag,booked,1.,true)
	town.advance()
	for fraction in [.25,.5,.9]:
		assert(Cargo.transfer(town.s,crossing,fraction).z<raised.z)
		raised=Cargo.transfer(town.s,crossing,fraction)
	town.advance()
	assert(Cargo.transfer(town.s,crossing,0.)==Vector3.ZERO)
	assert(Shift.until(town,func():return crossing.runs>0,240))
	game.center = G.pos(crossing.line.back())+Vector2(-24,-15)
	await frame("arrival")
	assert(crossing.wait==Haul.Relay.RELEASE_TICKS and Haul.goods(town.s,crossing)=="log")
	await restore_shot("arrival","arrival_loaded")
	var restored = game.sim
	var worker: Dictionary = restored.s.carriers[crossing.id]
	assert(Haul.goods(restored.s,worker)=="log")
	assert(Shift.until(restored,func():return restored.s.deliveries==1,160))
	assert(restored.total_stock().log==4)
	print("PASS assembly, grip, last step, single copy at the flag, farewell and exact resumption at a handoff")
	await finish()
