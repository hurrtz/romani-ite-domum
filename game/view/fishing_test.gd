extends "../tests/play_scene.gd"

const Shift=preload("../tests/shift.gd")
const Fleet = preload("fleet.gd")
const Activity = preload("activity.gd")
const Work = preload("../audio/work.gd")

func run() -> void:
	start()
	for flip in [1,-1]:
		for side in [1,-1]:
			var skiff:=[0,"skiff",Vector2.ZERO,1,Vector2(flip,side)]
			var expected:=Vector2(-13*flip,-9) if side==1 else Vector2(-11*flip,-3)
			assert(Fleet.fisher(skiff,0.0)==expected)
	game.hidden_ui = true
	for culture in 4:
		var sim = game.sim
		sim.begin(144,"village",culture)
		var home := int(sim.of_kind("pier"))
		Shift.staff(sim,home)
		var lane := Activity.channel(sim,home,true)
		var site: Dictionary = sim.s.sites[home]
		var span := float(sim.work_seconds(site))
		var seen := {}
		var splashes := 0
		for i in roundi(span*10):
			var before: float = site.progress
			site.progress = (i+1)*.1
			var boat := Fleet.skiff(sim,home,float(i)/10.0,lane,0.0)
			if Work.work(sim,home,before)=="water":
				assert(boat[3]==Fleet.Stage.CAST)
				splashes+=1
			var pose := Fleet.fishing(boat[6])
			if boat[3]==Fleet.Stage.CAST:
				seen[pose]=true
			if i in [51,66,74,81,82,84,86,88,92,105,110,114,115,126]:
				game.center = boat[2]-Vector2(0,21)
				game.magnification = 3.2
				await frame("%s-%s"%[culture,i])
		assert(splashes==Fleet.CATCH)
		for index in Fleet.CATCH*16:
			assert(seen.has(index))
		assert(Fleet.fishing(.8)==16*Fleet.CATCH)
		site.progress = 11.6
		site.paused = true
		game.center = lane[0]+lane[1]-Vector2(0,25)
		await frame("land%s"%culture)
		await restore_shot("land%s"%culture,"reload%s"%culture)
	print("PASS one cast and splash per fish, every reeling frame and a paused trip through reload")
	await finish()
