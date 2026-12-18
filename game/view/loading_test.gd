extends "../tests/play_scene.gd"

const Work=preload("../audio/work.gd")
const Shift=preload("../tests/shift.gd")
const Dock=preload("longshore.gd")
const Fleet=Dock.Fleet
const Activity=Fleet.Activity
const Load=Activity.Load
const Orders=Activity.Book.ORDERS
const STEPS:=6

var aboard:=0
var lifts:=0
var checks:=0
var stride:=0.

func boundaries(pier:Dictionary,ship:Array,t:float,order:Dictionary) -> void:
	var goods:=order.keys()
	for i in goods.size():
		var leave:=Load.mark(i,goods.size(),Load.LIFT)
		var land:=Load.mark(i,goods.size(),Load.LAND)
		for moment in [leave,land]:
			var contact:Vector2=Dock.stack(pier.planks[1],goods.size(),i) if moment==leave else Fleet.deck(ship,i,t)
			for dt in [-.000004,0.,.000004]:
				var run:=Dock.delivery({"kind":"wharf"},moment+dt,goods)
				var m:=Dock.motion(pier,ship,t,run)
				assert(m.hook.distance_to(contact)<.005)
				assert(m.landed==Load.stowed(run.phase,goods).size(),str([m,dt,goods]))
				assert(m.held==(dt>0. if moment==leave else dt<0.))
				assert(m.cart==m.landed+int(m.held))

func inspect(town,cell:int,order:Dictionary,previous:Dictionary,sub:int) -> void:
	var s:Dictionary=town.s
	var b:Dictionary=s.sites[cell]
	var survey:=Activity.Berths.survey(s)
	var t:float=(s.tick+float(sub)/STEPS)*town.STEP
	var vessel:=Activity.sailing(town,cell,t,survey.lanes[cell])
	var ratio:=Activity.worked(town,cell,t)/10.
	var run:=Dock.delivery(b,ratio,order.keys())
	var count:=order.size()
	var pier:Dictionary=survey.docks[cell]
	var m:=Dock.motion(pier,vessel,t,run)
	if ratio>=Load.ARRIVE:
		assert(vessel[5]==0. and vessel[3]==1.)
		assert(vessel[8]==order.keys().slice(0,m.landed))
		assert(m.cart==m.landed+int(m.held) and m.cart<=count)
	for i in count:
		var spot:=Dock.stack(m.wagon,count,i)
		if i<m.landed:
			spot=Fleet.deck(vessel,i,t)
			aboard+=1
		elif m.slot==i and m.held:
			spot=m.hook
			lifts+=1
		if previous.has(i):
			var step:float=previous[i].distance_to(spot)
			assert(step<6.,str([ratio,step,i,spot,previous[i]]))
			stride=maxf(stride,step)
		previous[i]=spot
		checks+=1

# Test the whole order book twice without a forced gap between departures.
# No other job shares the two residents. Pausing mid-hoist releases both.
func shifts(n:int) -> void:
	var sim=game.Sim.new()
	sim.begin(144,"village",n)
	var cell:=G.at(4,2)
	sim.put(cell,"wharf",true)
	sim.reindex()
	var s:Dictionary=sim.s
	var b:Dictionary=s.sites[cell]
	b.stock=sim.needs(b).duplicate()
	Shift.staff(sim,cell)
	var survey:=Activity.Berths.survey(s)
	var pier:Dictionary=survey.docks[cell]
	game.replace_game(sim,pier.berth+Vector2(0,-38),3.2)
	game.set_speed(0)
	game.hidden_ui=true
	for i in Orders.size()*2:
		var order:Dictionary=sim.order().cargo
		b.stock=order.duplicate()
		var previous:={}
		var heard:=[]
		var returns:Dictionary=sim.order().bring
		var lane:PackedVector2Array=survey.lanes[cell]
		var goods:=order.keys()
		assert(s.orders==i)
		var t:float=(s.tick+100)*sim.STEP
		boundaries(pier,Activity.sailing(sim,cell,t,lane),t,order)
		for tick in 100:
			if n==i and tick in [12,25,32,36,45,58,66,73,81,91]:
				var key:="load-%d-%d"%[i,tick]
				await frame(key)
				if DisplayServer.get_name()!="headless":
					for seat in 2:
						var badge:=Vector3i(cell,[1,14][seat],0)
						assert(game.world.life.staff.feet[badge]==pier.places[seat])
				if tick==32:
					b.paused=true
					sim.Assignments.release(sim,b)
					var waiting:float=b.progress
					assert(not b.has("crew"))
					for step in 18:
						Shift.step(sim)
						sim.work(cell)
					assert(b.progress==waiting)
					await frame(key+"-stop")
					await restore_shot(key+"-stop",key+"-resume")
					game.replace_game(sim,game.center,game.magnification)
					game.set_speed(0)
					game.hidden_ui=true
					b.paused=false
					Shift.staff(sim,cell)
					assert(b.progress==waiting)
			for sub in STEPS:inspect(sim,cell,order,previous,sub)
			s.tick+=1
			var old:float=b.progress
			sim.work(cell)
			var clip:=Work.work(sim,cell,old)
			if clip:
				var pos:=Work.source_point(sim,cell,clip)
				assert(clip==("flag" if heard.size()%2 else "winch"))
				var mark:=Load.mark(heard.size()>>1,goods.size(),Load.LAND if clip=="flag" else Load.LIFT)*10.
				assert(old<mark and b.progress>=mark)
				assert(pos.distance_to(pier.berth if clip=="flag" else pier.places[-1])<=21.)
				heard.append(clip)
			if tick<99:assert(s.orders==i and b.stock==order)
		assert(heard.size()==2*order.size())
		assert(s.orders==i+1)
		for good in returns:assert(sim.amount(cell,good)==returns[good])
		assert(b.progress==0. and goods.all(func(good):return sim.amount(cell,good)==0))
		var departing:=Activity.sailing(sim,cell,s.tick*sim.STEP,lane)
		assert(departing[8]==goods and departing[5]==0.)
		for j in goods.size():assert(previous[j].distance_to(Fleet.deck(departing,j,s.tick*sim.STEP))<2.)
		if i==n:
			await frame("leaving-"+str(i))
			await restore_shot("leaving-"+str(i),"leaving-again-"+str(i))
			game.replace_game(sim,game.center,game.magnification)
			game.set_speed(0)
			game.hidden_ui=true

func run() -> void:
	start()
	for nation in 4:await shifts(nation)
	assert(lifts>1000 and aboard>1000)
	print("PASS 32 ship orders, %d parcel positions, %d in slings, %d aboard, longest step %.2f and exact held and departing saves"%[checks,lifts,aboard,stride])
	await finish()
