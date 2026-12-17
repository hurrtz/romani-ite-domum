extends "../tests/play_scene.gd"

const Shift=preload("../tests/shift.gd")
const Errands=preload("errands.gd")
const Craft=Errands.Workshop.Craft
const Pen=Errands.Pen
const Sounds=preload("../audio/work.gd")

func operating(sim,cell:int,site:Dictionary) -> void:
	var culture:int=sim.s.culture
	var step:int=site.facing
	for citizen in site.crew:
		var resident:Dictionary=sim.s.people[citizen]
		var role:=Errands.role(site.kind,resident.seat,Errands.Workers.SHOP)
		var feet:=Craft.station(site.kind,culture,step,role)
		assert(Errands.station(sim.s,resident)==feet)
		assert(Errands.locate(sim.s,resident,0)==G.pos(cell)+feet)
		assert(feet.y>0. and feet.length()<59.)
	var sounds:=[]
	var recipe:Dictionary=sim.Book.RECIPES[site.kind]
	while site.output==0:
		var before:float=site.progress
		sim.work(cell)
		assert(site.progress>before or site.output>0)
		var id:=Sounds.work(sim,cell,before)
		if id:
			sounds.append(id)
			var pin:=Sounds.source_point(sim,cell,id)
			if site.kind in Pen.Measurements.BENCHES:
				var bench:Dictionary=Pen.Measurements.BENCHES[site.kind]
				var axis:=Pen.direction(culture,site.kind,step)
				if site.kind=="fitter" and id=="fire":
					assert(pin==G.pos(cell)+Pen.Measurements.FORGES[culture]*axis)
					continue
				var pos:Vector2=bench[id]
				if site.kind=="curer":
					match id:
						"slice":pos.x=[-6,6][sounds.count(id)-1]
						"stitch":pos.x=[12,0,-12][sounds.count(id)-1]
						"cloth":pos.x=[46,33,20][sounds.count(id)-1]
				if site.kind=="saddler" and id=="cloth" and sounds.count(id)==2:pos=Vector2(21,-27)
				if id=="planks" and sounds.count(id)==2:pos=Vector2(12,10)
				if site.kind=="apiary" and id=="honey" and sounds.count(id)==2:pos=Vector2(33,-19)
				assert(pin==G.pos(cell)+(Craft.pivot(site.kind,culture)+pos)*axis)
				assert(Craft.axis(site.kind,culture,step)==axis)
			if site.kind=="oven":
				assert(pin==G.pos(cell)+Pen.Measurements.OVENS[culture]*Pen.direction(culture,"oven",step))
			if site.kind=="well":
				var axis:=Pen.direction(culture,"well",step)
				var trough:Vector2=Pen.Measurements.TROUGHS[culture]*axis
				var wheel:Vector2=Pen.Measurements.SHEAVES[culture]*axis
				assert(pin==G.pos(cell)+trough and wheel.x==0 and wheel.y< -26)
				var sheet=Craft.YARDS.well
				for f in range(1,sheet.PER_BANK):
					var foot:=Craft.station("well",culture,step,3,f)
					assert(foot.x*trough.x>0 and absf(foot.x)-absf(trough.x)>=12 and foot.y>trough.y+6)
	if site.kind=="curer":
		assert(recipe.units==3 and sounds==["slice","slice","sift","stitch","cloth","stitch","cloth","stitch","cloth"])
	if site.kind=="saddler":
		var unit:=["scrape","stitch","stitch","stitch","stitch","coins","cloth"]
		assert(recipe.units==2 and sounds==unit+unit)
	if site.kind=="joiner":
		var unit:=["saw","saw","scrape","scrape","hammer","hammer","hammer","planks"]
		assert(recipe.units==2 and sounds==unit+unit)
	if site.kind=="cooper":
		var unit:=["scrape","scrape","hoop","hoop","hoop","hoop","hoop","hoop","hoop","hoop","hammer","hammer","planks"]
		assert(recipe.units==2 and sounds==unit+unit)
	if site.kind=="fitter":
		assert(recipe.units==3 and sounds.size()==18)
		for i in 3:assert(sounds.slice(i*6,i*6+6)==["fire","anvil","anvil","anvil","sizzle","coins"])
	if site.kind=="pantry":assert(sounds==["fire","sizzle","honey","sizzle","slice","slice","cloth"])
	if site.kind=="apiary":assert(sounds==["bees","cloth","honey","honey","ceramic"])
	if site.kind=="stable":assert(sounds==["water","sift","cloth","coins","hooves","hooves","hooves"])
	if site.kind=="ranch":assert(sounds==["water","sift","cow","cloth"])
	if site.kind=="brew":assert(sounds==["water","brew","brew","brew","brew","brew","flag"])
	if site.kind=="tanner":assert(sounds==["water","scrape","scrape","scrape","scrape","scrape","scrape","scrape","cloth"])
	if site.kind=="loom":assert(sounds.size()==7 and sounds.count("cloth")==7)
	if site.kind=="mill":assert(sounds==["mill","mill","mill"])
	if site.kind=="well":assert(sounds==["water","water","water"])
	if site.kind=="oven":assert(sounds==["fire","scrape","scrape","scrape"])
	assert(sim.amount(cell,recipe.out)==recipe.units and site.output==recipe.units)

func run() -> void:
	start()
	for kind in ["oven","well","mill","loom","brew","tanner","ranch","stable","apiary","pantry","fitter","joiner","cooper","saddler","curer"]:
		for n in 4:
			for i in 4:
				var sim=game.Sim.new()
				sim.begin(144,"village",n)
				var step:int=G.STEPS[i]
				var cell:=Shift.fit(sim,kind,step)
				var b:Dictionary=sim.s.sites[cell]
				var label:="%s-%d-%d"%[kind,n,i]
				game.replace_game(sim,G.pos(cell)+Vector2(0,-16),3.2)
				game.set_speed(0)
				game.hidden_ui=true
				game.selected=cell
				assert(sim.producing(cell) and b.facing==step)
				var instant:=.304 if i%2==0 else .853
				b.progress=sim.work_seconds(b)*instant
				await frame(label)
				if DisplayServer.get_name()!="headless":
					var index:int=Craft.source(kind,n,instant)%Craft.YARDS[kind].PER_BANK
					for id in Craft.YARDS[kind].CAST:
						var point:=G.pos(cell)+Craft.station(kind,n,step,id,index)
						var key:=Vector3i(cell,id,Errands.Workers.SHOP)
						assert(game.world.life.staff.feet[key]==point)
				if i==n:
					game.reset_tools()
					await frame(label+"-pause")
					await restore_shot(label+"-pause",label+"-saved")
				b.progress=0.
				operating(sim,cell,b)
	print("PASS measured workstations, arrivals and selection in four directions, sound, output and saved pose")
	await finish()
