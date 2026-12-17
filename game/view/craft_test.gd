extends "../tests/play_scene.gd"

const Shift=preload("../tests/shift.gd")
const Craft = preload("craft.gd")
const Workshop = preload("workshop.gd")
const Book = preload("../core/catalog.gd")
const STAGES := [0.0,.07,.22,.38,.54,.73,.84,.945]

func run() -> void:
	start()
	game.hidden_ui = true
	var culture := -1
	var only := ""
	for opt in OS.get_cmdline_user_args():
		if opt.begins_with("--culture="):
			culture = opt.trim_prefix("--culture=").to_int()
		if opt.begins_with("--only="):
			only = opt.trim_prefix("--only=")
	for kind in Craft.YARDS:
		if only and not kind in only.split(","):
			continue
		assert(kind in Book.NAMES and Workshop.ROLE.has(kind))
		var sheet = Craft.YARDS[kind]
		var frame_count := int(sheet.ROWS*sheet.COLUMNS/4.0)
		assert(sheet.COLUMNS==16 and frame_count>=80 and sheet.DENSITY==2 and sheet.PER_BANK==frame_count)
		for community in 4:
			var first := Craft.source(kind,community,0)
			var last := Craft.source(kind,community,1)
			assert(first==community*frame_count)
			assert(last==(community+1)*frame_count-1)
			assert(Craft.source(kind,community,.00001)==first+1)
		var sim = game.sim
		sim.begin(144,"village",culture if culture>=0 else Craft.YARDS.keys().find(kind)%4)
		var cell := G.at(4,2) if kind in Book.COASTAL else G.at(-2,2)
		sim.put(cell,kind,true)
		sim.reindex()
		var b: Dictionary = sim.s.sites[cell]
		if kind=="stall":
			assert(sim.Surplus.list_goods(sim,cell,"hide",16)=="")
			b.sale.pair=true
		if kind=="factor":
			assert(sim.commission(cell,0,true)=="")
		# Inspect a funded batch at eight precise stages. Separately run
		# the 54-site simulation from normal supplies in workshop_town_test.
		b.stock = sim.needs(b).duplicate()
		Shift.staff(sim,cell)
		game.selected = cell
		game.close_up = true
		game.magnification = 3.2
		game.center = G.pos(cell)+Vector2(0,-12)
		for index in STAGES.size():
			b.progress = sim.work_seconds(b)*STAGES[index]
			await frame(kind+str(index))
			if not index:
				continue
			var pose := Craft.source(kind,sim.s.culture,STAGES[index])
			b.paused = true
			for i in 12: sim.work(cell)
			assert(Craft.source(kind,sim.s.culture,b.progress/sim.work_seconds(b))==pose)
			b.paused = false
		b.progress = sim.work_seconds(b)-sim.STEP
		sim.work(cell)
		assert(b.progress==0 and b.output>0)
	print("PASS workshop tools, material stages, paused clock and live output in four atlas banks")
	await finish()
