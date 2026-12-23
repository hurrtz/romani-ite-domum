extends "../tests/play_scene.gd"

const Work = preload("construction.gd")
const Assembly = Work.Stockyard.Assembly

# Settlers II sizes and spacing: take the legal plot nearest the old
# shore plot (4,2) for each kind.
func nearest(sim,around:int,kind:String) -> int:
	var best:=-1
	for plot in G.near(around,7.):
		if sim.can_build(plot,kind)!="":continue
		if best<0 or G.distance_squared(plot,around)<G.distance_squared(best,around) or (G.distance_squared(plot,around)==G.distance_squared(best,around) and plot<best):best=plot
	assert(best>=0,kind)
	return best

func run() -> void:
	start()
	var observed:={}
	var largest:=0.0
	# No terrace: Settlers II has no homes.
	# The great works are what still costs glass, fittings, leather and pots.
	for kind in ["saw","factor","quartermaster","cistern","keelhouse","tidehall","granaries"]:
		var sim=game.Sim.new()
		sim.begin(144,"shore",Assembly.Book.CIVIC[kind].shore if kind in Assembly.Book.CIVIC else observed.size()%4)
		for home in sim.s.sites.values(): home.paused=true
		var cell:=nearest(sim,G.at(4,2),kind)
		assert(sim.build(cell,kind)=="")
		var here:Dictionary=sim.s.sites[cell]
		var bill:Dictionary=Assembly.Book.COST[kind]
		here.stock=bill.duplicate()
		var initial:Dictionary=sim.total_stock()
		game.replace_game(sim,G.pos(cell)-Vector2(0,32),3.2)
		game.set_speed(0)
		game.hidden_ui=true
		var phases:={}
		var last:={}
		var resumed:=false
		for i in 1400+sim.Blueprint.seconds(kind)*sim.HZ:
			sim.advance()
			if here.ready:break
			assert(here.stock==bill)
			var data:=Work.plan(sim,cell,0)
			if not data.has("rig"):continue
			for f in 6:
				var work:=Work.plan(sim,cell,f/6.0)
				if not work.has("rig"):continue
				assert(Work.ascent(work,1).up)
				var rig:Dictionary=work.rig
				assert(rig.reach>=-1 and rig.reach<=31)
				if work.stores.time>=Assembly.TOP and work.stores.time<Assembly.LOWER:
					assert(rig.reach in range(8,25))
					var pull:=smoothstep(13,24,rig.reach)
					var grip:Vector2=Work.ascent(work,1).pos+Vector2(-12+8*pull,-10-sin(PI*pull)*3)
					assert(grip.distance_to(rig.load-Vector2(0,5))<3.2)
				assert(rig.hook.y+17<rig.tray.y and rig.turn>=0 and rig.turn<16)
				if not last.is_empty():
					largest=maxf(largest,rig.tray.distance_to(last.tray))
					var turn:=posmod(rig.turn-last.turn+8,16)-8
					if rig.tray.y<last.tray.y:assert(turn>=0)
					if rig.tray.y>last.tray.y:assert(turn<=0)
					assert(absi(turn)<=2)
				last=rig
			var cargo:Dictionary=data.stores.cargo
			if cargo.is_empty():
				if data.stores.time>.76 and not phases.has("empty"):
					await frame(kind+"-empty")
					phases.empty=true
				continue
			assert(data.stores.time<Assembly.LOWER)
			var good:String=cargo.good
			var tag:String=kind+"-"+good
			if data.stores.time>.28 and not phases.has(good):
				await frame(tag)
				phases[good]=true
				observed[good]=true
				if not resumed:
					assert(not data.paused)
					# Pause at the sampled tick, before the next predicted swing.
					last=data.rig
					here.paused=true
					data.paused=true
					data.merge({"present":0,"bits":0,"full":false},true)
					for j in 17:sim.advance()
					assert(Work.plan(sim,cell,.83)==data)
					await frame(tag+"-hold")
					await restore_shot(tag+"-hold",tag+"-reload")
					sim=game.sim
					here=sim.s.sites[cell]
					assert(here.paused and Work.plan(sim,cell,0)==data)
					here.paused=false
					resumed=true
			if data.stores.time>.54 and not phases.has("high"+good):
				await frame(tag+"-high")
				phases["high"+good]=true
				if kind=="quartermaster" and good=="iron":
					# Settlers II gives nothing back: what the site had is lost.
					var elsewhere:Dictionary=sim.total_stock()
					for ware in elsewhere:elsewhere[ware]-=here.stock.get(ware,0)
					assert(sim.retire(cell)=="")
					for tick in 2200:
						sim.advance()
						if not sim.s.sites.has(cell):break
					assert(not sim.s.sites.has(cell) and sim.total_stock()==elsewhere and elsewhere!=initial)
					break
		assert(kind=="quartermaster" or here.ready)
		if kind!="quartermaster":
			for good in bill:assert(phases.has(good) and phases.has("high"+good))
	# Furniture was only in the terrace's bill, and homes cannot be built.
	# No building takes logs, as in Settlers II.
	var lifted:=Assembly.ORDER.filter(func(good):return good not in ["furniture","log"])
	assert(largest<3.0 and observed.size()==lifted.size() and lifted.all(func(good):return observed.has(good)),str([largest,observed]))
	print("PASS %d materials on the winch, %.2f px peak at 60 Hz. Exact suspended reload, nothing back from the deck"%[observed.size(),largest])
	await finish()
