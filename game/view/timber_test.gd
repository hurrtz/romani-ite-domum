extends "../tests/play_scene.gd"

# The log stays in the woodcutter's hands from the stump to the flag. There
# it goes down in a free place, and the woodcutter walks home. No rack.
const Shift = preload("../tests/shift.gd")
const Wood = preload("forestry.gd")
const Phase = Wood.Wood.Phase
const Life = preload("life.gd")
const Pen = Wood.Pen

func run() -> void:
	start()
	var count:=0
	var completed:=0
	var worst:=0.0
	var layer:={}
	for c in game.Sim.Communities.NAMES.size():
		var sim=game.Sim.new()
		sim.begin(144,"village",c)
		var cell:int=sim.of_kind("lodge")
		game.replace_game(sim,G.pos(cell)-Vector2(0,20),3.2)
		game.set_speed(0)
		game.hidden_ui=true
		var b:Dictionary=sim.s.sites[cell]
		var foot:=Vector2.INF
		var homecomings:=0
		var set_down:=0
		var made:int=b.output
		for step in 1500:
			sim.advance()
			for j in 6:
				var w:=Life.field(sim,cell,j/6.)
				if w.is_empty() or not w.visible or not b.has("errand") and w.phase!=Phase.HAUL:
					foot=Vector2.INF
					continue
				if foot.is_finite():
					worst=maxf(worst,foot.distance_to(w.pos))
					assert(foot.distance_to(w.pos)<4.,str([c,step,j,foot,w.pos]))
				foot=w.pos
				count+=1
				var key:="walk"
				if not b.has("errand"):
					key="haul-%d"%mini(5,int(w.fraction*6))
					assert(w.pose==Pen.Pose.LADEN)
					var grip:=Pen.in_hands(null,c,w.pos,w.direction,w.frame,6)
					assert(grip.y<w.pos.y and grip.distance_to(w.pos)<23.)
				elif b.errand.lay:
					key="set-%d"%b.errand.lay
					# Beside the flag, within reach of its places.
					assert(w.pos.distance_to(Wood.Lens.pos(sim.front(cell)))<34.)
					var q:Dictionary=sim.s.freight[b.errand.order]
					assert(q.good=="log" and q.aboard and q.has("slot") and q.path[q.cursor]==sim.front(cell))
					assert(b.stock.get("log",0)==0)
				if b.has("errand") and b.errand.lay==3 and j==0:set_down+=1
				if j or c or layer.has(key):continue
				layer[key]=true
				game.center=w.pos-Vector2(0,18)
				await frame(key)
			if b.output>made and not b.has("errand"):
				made=b.output
				homecomings+=1
		assert(homecomings>=4 and set_down>=homecomings,str([c,homecomings,set_down]))
		completed+=homecomings
	assert(layer.has_all(["haul-0","haul-5","set-3","set-2","set-1"]),str(layer.keys()))
	game.reset_tools()
	var sim=game.sim
	var lodge:int=sim.of_kind("lodge")
	var b:Dictionary=sim.s.sites[lodge]
	assert(Shift.until(sim,func():return b.has("harvest") and Wood.Wood.phase(b.harvest,b.progress)==Phase.HAUL,900))
	await frame("carrying")
	await restore_shot("carrying","carrying-again")
	sim=game.sim
	var site:Dictionary=sim.s.sites[lodge]
	assert(Shift.until(sim,func():return site.has("errand") and site.errand.lay==2,300))
	await frame("lowering")
	await restore_shot("lowering","lowering-again")
	print("PASS %d carrying samples, %d homecomings, %.2f px peak foot movement, every log set down at the flag"%[count,completed,worst])
	await finish()
