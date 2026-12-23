extends "../tests/play_scene.gd"

const Pen=preload("brush.gd")
const Shift=preload("../tests/shift.gd")

func run() -> void:
	start()
	# A donkey drives the Roman mill, which has no sails (2026-12-23).
	assert(Pen.Measurements.WINDMILLS[0]==null)
	for nation in range(1,4):
		for i in 4:
			var step:int=G.STEPS[i]
			var sim=game.Sim.new()
			sim.begin(144,"village",nation)
			var cell:=Shift.fit(sim,"mill",step)
			var b:Dictionary=sim.s.sites[cell]
			assert(sim.producing(cell) and b.facing==step)
			var pin:Vector2=Pen.Measurements.WINDMILLS[nation]*Pen.direction(nation,"mill",step)
			var box:=Pen.silhouette("mill",nation,step)
			var last:=0.
			game.replace_game(sim,G.pos(cell)+Vector2(0,-38),3.2)
			game.set_speed(0)
			game.hidden_ui=true
			var key:="%s-%s"%[nation,i]
			for tick in 110:
				if tick==29:
					b.paused=true
					for j in 10:
						sim.work(cell)
						assert(Pen.mill_angle(sim,cell,j/10.)==last)
					b.paused=false
					await frame(key)
				var first:=Pen.mill_angle(sim,cell,.5)
				sim.work(cell)
				var next:=Pen.mill_angle(sim,cell,0.)
				assert(first>last and first<=next and next-last<.15)
				for x in [first,next]:
					var rotor:=Pen.rotor(nation,step,Vector2.ZERO,1.,x)
					assert(rotor.origin==pin)
					for blade in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
						var end:Vector2=rotor*(blade*42.)
						assert(box.has_point(end))
						assert(end.distance_to(pin)>25.)
				last=next
				if b.output>0:break
			assert(b.output==1 and not sim.producing(cell))
			assert(is_equal_approx(last,Pen.MILL_TURN) and last==Pen.mill_angle(sim,cell,.93))
			game.drop_tools()
			if i==nation:
				await frame(key+"-empty")
				await restore_shot(key+"-empty",key+"-again")
				assert(Pen.mill_angle(game.sim,cell,.5)==last)
	print("PASS projected canvas sails on 12 mill sites, including the last grain, a pause and an empty reload")
	await finish()
