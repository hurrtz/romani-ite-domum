extends "play_scene.gd"

const Shift=preload("../tests/shift.gd")
const Errands=preload("../view/errands.gd")
const Craft=Errands.Workshop.Craft
const Pen=Errands.Pen
const Sounds=preload("../audio/work.gd")
const Batches=preload("../core/batches.gd")

func operating(sim,cell:int,site:Dictionary) -> void:
	var culture:int=sim.s.culture
	# Six doors share the four drawn walls of the artwork.
	var step:int=G.side(site.facing,0)
	for citizen in site.crew:
		var resident:Dictionary=sim.s.people[citizen]
		var role:=Errands.role(site.kind,resident.seat,Errands.Workers.SHOP)
		# Below ground there is nothing to see: the miner waits at the door.
		var feet:Vector2=Errands.Doors.entry(sim.s,cell) if Errands.Residents.Places.hidden(site.kind,culture) else Craft.station(site.kind,culture,step,role)
		assert(Errands.station(sim.s,resident)==feet,str([site.kind,culture,step,role,Errands.station(sim.s,resident),feet]))
		assert(Errands.locate(sim.s,resident,0)==G.pos(cell)+feet)
		assert(feet.length()<59. and (feet.y>0. or Errands.Residents.Places.hidden(site.kind,culture)))
	# Settlers II: one piece at a time. Between two pieces the worker is
	# out with the good, and the bench stands still.
	var pieces:=[[]]
	var recipe:Dictionary=sim.Book.RECIPES[site.kind]
	var count:int=recipe.units if not recipe.has("tool") else 1
	var walks:=0
	var laid:=false
	var poured:=false
	for tick in 3000:
		if site.output==count and not site.has("errand"):break
		var before:float=site.progress
		var walking:bool=site.has("errand")
		if walking:sim.carry_out(cell)
		else:sim.work(cell)
		if site.crew.any(func(id):return sim.s.people[id].has("return_step")):Shift.step(sim)
		var id:=Sounds.work(sim,cell,before)
		if walking or site.has("errand") and not id:
			var lays:bool=site.get("errand",{}).get("lay",0)>0
			if lays and not laid:walks+=1
			laid=lays
			continue
		laid=false
		if not id:continue
		if id:
			# The stroke that finishes a piece still belongs to that piece.
			var piece:int=site.get("turned",0)-int(site.has("errand") and site.progress>0.)
			if site.has("errand") and site.progress==0.:piece=Batches.pieces(site.kind)-1
			while piece>=pieces.size():pieces.append([])
			var sounds:Array=pieces[-1]
			sounds.append(id)
			var pin:=Sounds.source_point(sim,cell,id)
			if site.kind in Pen.Measurements.BENCHES:
				var bench:Dictionary=Pen.Measurements.BENCHES[site.kind]
				var axis:=Pen.direction(culture,site.kind,step)
				var pos:Vector2=bench[id]
				if site.kind=="butcher" and id in ["slice","chop"]:pos.x=-6 if sounds.count(id)<3 else 6
				# Two pots of honey, the second after the first, however long each takes.
				if site.kind=="apiary" and id=="honey":
					poured=poured or pin==G.pos(cell)+(Craft.pivot(site.kind,culture,step)+bench.ceramic)*axis
					pos=bench.ceramic if poured else bench.honey
				assert(pin==G.pos(cell)+(Craft.pivot(site.kind,culture,step)+pos)*axis,str([site.kind,id,sounds]))
				assert(Craft.axis(site.kind,culture,step)==axis)
			if site.kind=="oven":
				assert(pin==G.pos(cell)+Pen.Measurements.OVENS[culture]*Pen.direction(culture,"oven",step))
			if site.kind=="well":
				var axis:=Pen.direction(culture,"well",step)
				var trough:Vector2=Pen.Measurements.TROUGHS[culture]*axis
				var wheel:Vector2=Pen.Measurements.SHEAVES[culture]*axis
				# The pulley hangs over the shaft at the plot centre, at least
				# twenty units up: the redrawn wells are small stone rings.
				assert(pin==G.pos(cell)+trough and wheel.x==0 and wheel.y< -20)
				var sheet=Craft.YARDS.well
				for f in range(1,sheet.PER_BANK):
					var foot:=Craft.station("well",culture,step,3,f)
					# Clear of the trough by the width of somebody as small as people are drawn.
					assert(foot.x*trough.x>0 and absf(foot.x)-absf(trough.x)>=12*Craft.Frames.SMALL and foot.y>trough.y+6*Craft.Frames.SMALL,str([culture,step,f,foot,trough]))
	assert(pieces.size()==Batches.pieces(site.kind),str([site.kind,pieces]))
	assert(poured==(site.kind=="apiary"))
	completed(site.kind,pieces)
	assert(site.output==count)
	# Every good went to the flag in somebody's hands, each on its own walk.
	var flag:int=sim.front(cell)
	var set_down:=0
	for q in sim.s.freight.values():
		if q.from!=cell:continue
		assert(q.has("slot") and q.path[q.cursor]==flag)
		set_down+=1
	assert(set_down==Batches.units(site.kind) and walks==set_down,str([site.kind,set_down,walks]))
	for good in Batches.Book.products(site.kind):assert(site.stock.get(good,0)==0,good)

func compare(kinds:Array) -> void:
	start()
	for kind in kinds:
		for n in 4:
			for i in 4:
				var sim=game.Sim.new()
				sim.begin(144,"village",n)
				var step:int=[G.FAN[0],G.FAN[2],G.FAN[4],G.FAN[5]][i]
				var cell:=Shift.fit(sim,kind,step)
				var b:Dictionary=sim.s.sites[cell]
				var label:="%s-%d-%d"%[kind,n,i]
				game.replace_game(sim,G.pos(cell)+Vector2(0,-16),3.2)
				game.set_speed(0)
				game.hidden_ui=true
				assert(sim.producing(cell) and b.facing==step)
				var instant:=.304 if i%2==0 else .853
				b.progress=sim.work_seconds(b)*instant
				await frame(label)
				if DisplayServer.get_name()!="headless":
					var index:int=Craft.source(kind,n,instant)%Craft.YARDS[kind].PER_BANK
					for id in Craft.YARDS[kind].CAST:
						var point:=G.pos(cell)+Craft.station(kind,n,G.side(step,0),id,index)
						var key:=Vector3i(cell,id,Errands.Workers.SHOP)
						assert(game.world.life.staff.feet[key]==point)
				if i==n:
					game.drop_tools()
					await frame(label+"-pause")
					await restore_shot(label+"-pause",label+"-saved")
				b.progress=0.
				b.erase("turned")
				operating(sim,cell,b)
	print("PASS measured workstations, arrivals and selection in four directions, sound, output and saved pose")
	await finish()

# Settlers II lets a stroke repeat for as long as a piece needs, and so do the
# LOOPS of batches.gd (2026-12-23). Here every round counts once: blows that
# follow each other, and rounds of up to four different sounds.
static func rounds(sounds:Array) -> Array:
	var list:=sounds.duplicate()
	for size in range(1,5):
		var i:=0
		while i+2*size<=list.size():
			if list.slice(i,i+size)==list.slice(i+size,i+2*size):list=list.slice(0,i)+list.slice(i+size)
			else:i+=1
	return list

func completed(_kind:String,_pieces:Array) -> void:
	assert(false,"Check the audible steps of every piece")
