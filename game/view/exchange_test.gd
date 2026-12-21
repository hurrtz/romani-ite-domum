extends "../tests/play_scene.gd"

const Shift=preload("../tests/shift.gd")
const Craft=preload("craft.gd")
const Voices=preload("../audio/work.gd")

# The prepared village has streets through the old plots. Take the
# nearest legal one around it, in a fixed order.
func near(sim,around:int,kind:String) -> int:
	for plot in G.near(around,4.):
		if sim.can_build(plot,kind)=="":return plot
	assert(false,kind+" plot missing")
	return -1

# Any plot takes a fishing hut now; take one with fish in reach.
func fishing(sim,around:int) -> int:
	for plot in G.near(around,5.):
		if sim.can_build(plot,"pier")=="" and sim.Fishery.any(sim.s,plot):return plot
	assert(false,"fishing plot missing")
	return -1

func run() -> void:
	start()
	for i in 4:
		var sim=game.Sim.new()
		sim.begin(144,"village",i)
		var cell:=near(sim,G.at(2,2),"stall")
		assert(sim.build(cell,"stall")=="")
		for t in 950:
			sim.advance()
			if sim.s.sites[cell].ready:break
		var b: Dictionary=sim.s.sites[cell]
		assert(b.ready)
		var item: String=["board","fish","log","stone"][i]
		# Exchange grain for planks, then open a second fishing post.
		if item=="fish":
			assert(sim.build(fishing(sim,G.at(4,2)),"pier")=="")
			assert(sim.Surplus.list_goods(sim,cell,"grain",4)=="")
			assert(Shift.until(sim,func():return b.output==1,2600))
			assert(sim.Surplus.list_goods(sim,cell,"",4)=="")
			assert(Shift.until(sim,func():return sim.available(G.HOME,"board")>=4,1600))
			sim.s.equipment.rod+=1
		if item=="fish":
			# Settlers II shoals run out and people eat fish as it lands:
			# wait for six catches, then stock the Hall for the sale.
			var caught:int=sim.s.made.get("fish",0)
			assert(Shift.until(sim,func():return sim.s.made.get("fish",0)>=caught+6,9500),item)
			assert(sim.s.people.values().any(func(p):return p.trade=="Fisher"))
			assert(sim.s.eaten>=6 and sim.s.made.fish>6)
			var hall:Dictionary=sim.s.sites[G.HOME].stock
			hall.fish=hall.get("fish",0)+40
		else:
			assert(Shift.until(sim,func():return sim.available(G.HOME,item)>=6,9500),item)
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
