extends "../tests/play_scene.gd"

const Pen=preload("brush.gd")
const Shift=preload("../tests/shift.gd")

func place(sim, side: int) -> int:
	for distance in range(3,8):
		for site in G.near(G.HOME,distance):
			if sim.can_build(site,"papermill",true,side)!="":continue
			assert(sim.build(site,"papermill",true,side)=="")
			var b: Dictionary=sim.s.sites[site]
			b.ready=true
			b.stock=sim.needs(b).duplicate()
			Shift.staff(sim,site)
			return site
	assert(false,"No place for the mill")
	return -1

func run() -> void:
	start()
	# A mill whose wheel is only painted, as on the Celtic shore, has no axle.
	for n in Pen.WHEEL.AXLES.size():
		if Pen.WHEEL.AXLES[n]==null:continue
		var low: int=n*(Pen.WHEEL.PER_BANK/Pen.WHEEL.AXLES.size())
		for index in 4:
			var side: int=G.STEPS[index]
			var sim=game.Sim.new()
			sim.begin(144,"village",n)
			var site:=place(sim,side)
			var b: Dictionary=sim.s.sites[site]
			assert(Pen.axle(sim,site,.8)==low)
			assert(sim.producing(site) and b.facing==side)
			var sampled:={}
			for i in 58:
				sim.work(site)
				for fraction in [0,.25,.5,.75]:
					var frame_id:=Pen.axle(sim,site,fraction)
					assert(frame_id>=low and frame_id<low+32)
					sampled[frame_id]=true
			assert(sampled.size()==32)
			var stop:=Pen.axle(sim,site,0)
			b.paused=true
			for i in 20:
				sim.work(site)
				assert(Pen.axle(sim,site,i/20.0)==stop)
			b.paused=false
			game.replace_game(sim,G.pos(site)+Vector2(0,-14),3.2)
			game.set_speed(0)
			game.hidden_ui=true
			var label:="%s-%s"%[n,index]
			await frame(label)
			if index==n:
				await restore_shot(label,label+"-restored")
				assert(Pen.axle(game.sim,site,0)==stop)
			assert(Shift.until(sim,func():return b.output>0))
			assert(Pen.axle(sim,site,0)==low)
	print("PASS moving waterwheels on sixteen facades, pauses and exact resumes")
	await finish()
