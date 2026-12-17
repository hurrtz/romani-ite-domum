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
	for c in 4:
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
		var end:=Vector2.INF
		var tail:=Vector2.INF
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
				var a:Vector2=w.log_start
				var z:Vector2=w.log_end
				assert(absf(((a-z)*Vector2(1,2)).length()-45.0)<.0003)
				if prev>=Phase.HAUL and (prev==Phase.HAUL or w.fraction<.27):
					var displacement:=maxf(a.distance_to(end),z.distance_to(tail))
					worst=maxf(worst,displacement)
					assert(displacement<13.0,str([c,step,j,w.phase,w.fraction,a,z,end,tail,displacement]))
				if w.phase==Phase.STORE and w.fraction>=.27:
					var expected:=Wood.load_at(gate,sim.amount(cell,"log"),landing.sign())
					assert(minf(a.distance_to(expected),z.distance_to(expected))<.2)
				if w.phase==Phase.HAUL and b.harvest.trail.size()>2:
					bends+=1
				end=a
				tail=z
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
	print("PASS %d projected logs, %d homecomings, %.2f px peak end movement and six places on the flag rack"%[count,completed,worst])
	await finish()
