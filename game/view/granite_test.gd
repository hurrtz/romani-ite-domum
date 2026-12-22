extends "../tests/play_scene.gd"

const Shift=preload("../tests/shift.gd")
const Granite=preload("../core/granite.gd")
const Pen=preload("brush.gd")

func run() -> void:
	start()
	var sim=game.sim
	sim.begin(144,"village")
	var origin:int=sim.of_kind("quarry")
	var site:Dictionary=sim.s.sites[origin]
	var face:int=Granite.path(sim,origin).back()
	assert(Shift.until(sim,func():return sim.available(origin,"stone")==sim.amount(origin,"stone")))
	Shift.staff(sim,origin)
	var trail:Array=Granite.path(sim,origin)
	game.replace_game(sim,G.pos(face)+Vector2(12,-23),3.2)
	game.set_speed(0)
	game.hidden_ui=true
	var appearances:={}
	var stock:=Granite.capacity(sim.s,face)
	var form:=Pen.outcrop(sim.s,face)
	for i in stock:
		var step:=Granite.stage(sim.s,face)
		site.stock.stone=0
		if not appearances.has(step):
			appearances[step]=true
			assert(Pen.outcrop(sim.s,face)==form and game.sim.s.land[face]=="rock")
			await frame("bank"+str(step))
			if step==3:
				await restore_shot("bank3","bank3-again")
				sim=game.sim
				site=sim.s.sites[origin]
		# Work this one face to the end, whatever the random choice.
		site.cutting={"trail":trail,"grades":Granite.Waytimes.profile(sim.s,trail)}
		for tick in 400:
			if site.has("errand"):sim.carry_out(origin)
			else:sim.work(origin)
			if not site.has("cutting") and not site.has("errand"):break
		# Nobody walks here but the stonemason: take the block away.
		for key in sim.s.freight.keys():
			if sim.s.freight[key].from==origin:sim.s.freight.erase(key)
		assert(site.output==i+1 and Granite.left(sim.s,face)==stock-i-1)
	assert(sim.open_land.has(face) and not sim.s.rock_left.has(face))
	await frame("cleared")
	for obj in game.world.life.scenery:
		assert(obj[1]!="prop" or obj.size()<6 or obj[5]!=face)
	Shift.step(sim)
	# Settlers II: the next cut waits until the last stone is out.
	site.stock.stone=0
	site.rest_until=sim.s.tick
	sim.work(origin)
	assert(site.cutting.trail.back()!=face)
	await frame("next")
	var act:Dictionary=game.world.life.Activity.worker(sim,origin,0.)
	assert(act.stage==0 and act.job.trail==site.cutting.trail)
	await restore_shot("next","next-again")
	assert(appearances.size()==7)
	print("PASS seven visible granite stages, exact mid-cut and next-face reload, exhausted ground clear")
	await finish()
