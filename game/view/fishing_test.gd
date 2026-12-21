extends "../tests/play_scene.gd"

const Shift=preload("../tests/shift.gd")
const Field=preload("../core/field_walk.gd")
const Fishery=preload("../core/fishery.gd")
const Work = preload("../audio/work.gd")
const Lens=preload("lens.gd")

# Settlers II: the fisher walks to the shore within seven points and
# fishes from the bank; the hut has no boat of its own.
func run() -> void:
	start()
	game.hidden_ui = true
	for culture in 2:
		var sim = game.sim
		sim.begin(144,"village",culture)
		var home := int(sim.of_kind("pier"))
		sim.s.equipment.rod=sim.s.equipment.get("rod",0)+1
		Shift.staff(sim,home)
		var site: Dictionary = sim.s.sites[home]
		assert(Shift.until(sim,func():return site.has("fishing"),600))
		var job:Dictionary=site.fishing
		var ends:Array=Fishery.times(job)
		var water:=0
		var last:=Vector2.INF
		var stages:=[]
		var t:=0.
		var pictured:=false
		site.progress=0.
		while t<ends.back()-.01:
			var before:float=site.progress
			t=minf(t+.05,ends.back()-.01)
			site.progress=t
			if Work.work(sim,home,before)=="water":water+=1
			var motion:=Field.motion(sim.s,"pier",job,t,Vector2.INF,Lens.turn)
			if stages.is_empty() or stages.back()!=motion.stage:stages.append(motion.stage)
			if last.is_finite():assert(motion.pos.distance_to(last)<G.EDGE*.7,str([t,motion.stage,motion.pos,last]))
			last=motion.pos
			if motion.stage==Fishery.Phase.WORK and stages.size()==2 and t>ends[0]+.5 and not pictured:
				pictured=true
				# At the water's edge, beside the point he fishes.
				assert(motion.pos.distance_to(G.pos(job.trail.back(),Lens.turn))<40.)
				game.center=motion.pos-Vector2(0,20)
				game.magnification=3.
				await frame("fishing%d"%culture)
		assert(stages.slice(0,3)==[Fishery.Phase.LEAVE,Fishery.Phase.WORK,Fishery.Phase.HOME],str(stages))
		assert(water>=1)
		site.progress=0.
	print("PASS the fisher walks to the shore, fishes from the bank and walks home")
	await finish()
