extends "../tests/play_scene.gd"

const Wood = preload("forestry.gd")
const Phase = Wood.Wood.Phase

func run() -> void:
	start()
	var count:=0
	var completed:=0
	var bends:=0
	var worst:=0.0
	var layer:={}
	for output in 13:
		for amount in 7:
			var slots:={}
			for n in Wood.SLOTS.size():
				if Wood.stocked(output,amount,n):
					slots[Wood.load_at(Vector2.ZERO,n,Vector2.ONE)]=true
					assert(Wood.stocked(output+1,amount+1,n))
			assert(slots.size()==amount)
			if amount<6:assert(not slots.has(Wood.load_at(Vector2.ZERO,output,Vector2.ONE)))
	for c in game.Sim.Communities.NAMES.size():
		var sim=game.Sim.new()
		sim.begin(144,"village",c)
		var cell:int=sim.of_kind("lodge")
		var p:=G.pos(cell)
		var landing:=Wood.Doors.landing(sim.s,cell)
		var gate:=p+landing
		game.replace_game(sim,p-Vector2(0,20),3.2)
		game.set_speed(0)
		game.hidden_ui=true
		var b:Dictionary=sim.s.sites[cell]
		assert(Wood.SLOTS.size()==sim.LOCAL_LIMIT)
		var storage:Dictionary=b.stock.duplicate()
		game.selected=cell
		game.close_up=true
		for i in [0,1,2,3,4,5,6]:
			b.stock.log=i
			if not c or i in [0,6]:
				await frame("wood%d-%d"%[c,i])
		b.stock=storage
		var prev_foot:=Vector2.INF
		var lowered:=0.
		var prev:=-1
		for step in 2300:
			sim.advance()
			if not b.has("harvest"):
				if prev==Phase.STORE:
					completed+=1
				prev=-1
				continue
			var root_at:=Wood.root(sim.s,b.harvest.tree)
			for j in 6:
				var w:=Wood.job(sim,cell,root_at,j/6.0)
				if w.phase<Phase.HAUL:
					prev=w.phase
					continue
				if prev>=Phase.HAUL:
					var displacement:=prev_foot.distance_to(w.pos)
					worst=maxf(worst,displacement)
					assert(displacement<8.,str([c,step,j,w.phase,w.fraction,prev_foot,w.pos]))
				if w.phase==Phase.HAUL:
					lowered=0.
					assert(w.pose==Wood.Pen.Pose.LADEN and w.handoff==Vector3.ZERO)
					var grip:=Wood.Pen.in_hands(null,c,w.pos,w.direction,w.frame,6)
					assert(grip.y<w.pos.y and grip.distance_to(w.pos)<23.)
					if b.harvest.trail.size()>2:bends+=1
				else:
					# Settlers II: no rack; the log goes down at the flag.
					var expected:=Wood.Lens.pos(sim.front(cell))+Vector2(-6,4)
					assert(Vector2(w.handoff.x,w.handoff.y)==expected)
					assert(w.handoff.z>=lowered)
					lowered=w.handoff.z
					if w.fraction>=Wood.SET_DOWN:assert(lowered==1. and w.pose==Wood.Pen.Pose.WALK)
					else:assert(w.pose==Wood.Pen.Pose.LADEN and w.pos==gate)
				prev_foot=w.pos
				count+=1
				prev=w.phase
				if j or c>0:
					continue
				var key:="%s-%d"%["haul" if w.phase==Phase.HAUL else "rack",mini(5,int(w.fraction*6))]
				if not layer.has(key):
					layer[key]=true
					game.center=w.pos-Vector2(0,18)
					await frame(key)
		assert(completed>0)
	assert(layer.size()==12 and bends>0 and completed>=16)
	game.reset_tools()
	for phase in [Phase.HAUL,Phase.STORE]:
		var restored:=false
		for step in 850:
			game.sim.advance()
			var cell:int=game.sim.of_kind("lodge")
			var b:Dictionary=game.sim.s.sites[cell]
			if not b.has("harvest"):
				continue
			var w:=Wood.job(game.sim,cell,Wood.root(game.sim.s,b.harvest.tree),0.0)
			if w.phase==phase and w.fraction>.14:
				game.center=w.pos-Vector2(0,20)
				await frame("woodshop%d"%phase)
				await restore_shot("woodshop%d"%phase,"after%d"%phase)
				restored=true
				break
		assert(restored)
	print("PASS %d hand and rack samples, %d homecomings, %.2f px peak foot movement and six places on the flag rack"%[count,completed,worst])
	await finish()
