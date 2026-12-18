extends "../tests/play_scene.gd"

const Shift=preload("../tests/shift.gd")
const Craft=preload("craft.gd")
const Voices=preload("../audio/work.gd")

func run() -> void:
	start()
	for i in 4:
		var sim=game.Sim.new()
		sim.begin(144,"village",i)
		var cell:=G.at(2,2)
		assert(sim.build(cell,"stall")=="")
		for t in 950:
			sim.advance()
			if sim.s.sites[cell].ready:break
		var b: Dictionary=sim.s.sites[cell]
		assert(b.ready)
		var item: String=["board","fish","log","stone"][i]
		# Exchange grain for planks and trade spare planks for a real
		# tool crate before equipping the second fisher.
		if item=="fish":
			assert(sim.build(G.at(4,2),"pier")=="")
			assert(sim.Surplus.list_goods(sim,cell,"grain",4)=="")
			assert(Shift.until(sim,func():return b.output==1,2600))
			assert(sim.Surplus.list_goods(sim,cell,"",4)=="")
			assert(Shift.until(sim,func():return sim.available(G.HOME,"board")>=4,1600))
			assert(sim.barter("tools")=="")
			assert(sim.Residents.fit(sim,"rod")=="")
		assert(Shift.until(sim,func():return sim.available(G.HOME,item)>=6,9500),item)
		if item=="fish":
			assert(Shift.until(sim,func():return sim.s.people.values().filter(func(p):return p.trade=="Fisher").size()==2))
			assert(sim.s.eaten>=6 and sim.s.made.fish>6)
		var sales: int=b.output
		assert(sim.Surplus.list_goods(sim,cell,item,4)=="")
		game.replace_game(sim,G.pos(cell)-Vector2(0,22),3.2)
		game.set_speed(0)
		game.hidden_ui=true
		var label:="sale%d"%i
		var axles: Array=Craft.YARDS.stall.AXLES
		var track:=[]
		for f in 2400:
			var before: float=b.progress
			sim.advance()
			var fx:=Voices.work(sim,cell,before)
			if fx:
				track.append(fx)
				await frame(label+"-"+fx)
			if b.output>sales:break
			if b.progress<=0:continue
			var pose:=Craft.source("stall",0,b.progress/sim.work_seconds(b))
			assert(axles[pose].x>=19 and axles[pose].x<=47)
			if before<7.7 and b.progress>=7.7:
				var dusk: int=[180,1120,9350,10600][i]
				var tick:int=sim.s.tick
				sim.s.tick=dusk
				await frame(label)
				sim.s.tick=tick
		assert(track==["quill","stitch","page","wheel"] and b.output==sales+1,item)
		for f in 2600:
			sim.advance()
			if b.progress>4.5:break
		assert(b.progress>4.5)
		await frame(label+"-pay")
		await restore_shot(label+"-pay",label+"-back")
	print("PASS each exchange in motion, real supplies, timed sound cues, seasonal cart and exact reload at payment")
	await finish()
