extends "../tests/play_scene.gd"

const Door=preload("doors.gd")
const Pen=Door.Pen
const Shift=preload("../tests/shift.gd")
const Construction=preload("construction.gd")

func scale_check(culture:int) -> void:
	for step in G.STEPS:
		var previous:=Vector2.ZERO
		for kind in ["house","court","terrace","hall"]:
			var box:=Pen.silhouette(kind,culture,step)
			var size:=box.size
			# At native size a terrace is wider than a court but need not be taller.
			assert(size.x*size.y>previous.x*previous.y,str([culture,step,kind,previous,size]))
			previous=size
		for kind in ["house","court","terrace","lodge","forester","quarry","farm","saw","pier"]:
			# The door is drawn on one of four walls. The flag of a lower
			# diagonal is only 42 pixels out, so measure the sill against it.
			var side:=G.wall(G.side(step,0))
			var scene:={"culture":culture,"sites":{G.HOME:{"kind":kind,"facing":step,"ready":true}}}
			var sill:=Door.entry(scene,G.HOME)
			assert(side.normalized().dot(sill.normalized())>.93)
			assert(sill.length()<G.pos(G.HOME+step).length())
			var box:=Pen.silhouette(kind,culture,step)
			assert(box.grow(2).has_point(sill))
			var other:=G.SIDE*signi(step) if absi(step)==1 else signi(step)
			var opposite:=Pen.silhouette(kind,culture,other)
			assert(box.size==opposite.size and box.position.x==-opposite.end.x)

func run() -> void:
	start()
	for nation in 4:
		scale_check(nation)
		var sim=game.Sim.new()
		sim.begin(144,"shore",nation,{"size":1,"resources":1,"supplies":2})
		# The nearest shore plot that takes a sawmill facing each of the four ways.
		var plot:=G.at(6,3)
		var side:int=G.STEPS[nation]
		game.replace_game(sim,G.pos(plot)-Vector2(12,21),game.DEFAULT_ZOOM)
		game.set_speed(0)
		game.hidden_ui=false
		game.act("palette/Craft")
		if not game.auto_road:game.act("auto")
		await frame("craft"+str(nation))
		hit("choose/saw")
		await frame("preview"+str(nation))
		hit("orient/"+str(side))
		game.set_process(false)
		game.hover=plot
		game.plans.queue_redraw()
		await frame("facing"+str(nation))
		game.set_process(true)
		click(game.screen(G.pos(plot)))
		assert(sim.s.sites.has(plot))
		var b:Dictionary=sim.s.sites[plot]
		assert(b.kind=="saw" and not b.ready and sim.front(plot)==plot+side)
		assert(sim.connected(plot))
		game.magnification=2.7
		game.hidden_ui=true
		await frame("order"+str(nation))
		assert(Shift.until(sim,func():return b.progress>sim.Blueprint.grade("saw")+1.5))
		var work:=Construction.plan(sim,plot,0.)
		# The plan is drawn on the wall that the six facings share.
		var wall:=G.side(side,0)
		assert(work.full and work.supplied==1 and work.face==Pen.profile(nation,wall))
		assert(work.flip==Pen.reflected(nation,"saw",wall))
		await frame("raising"+str(nation))
		assert(Shift.until(sim,func():return b.ready))
		assert(sim.front(plot)==plot+side and b.output==0)
		await frame("ready"+str(nation))
		assert(Shift.until(sim,func():return b.progress>3.4))
		game.selected=plot
		await frame("cut"+str(nation))
		game.reset_tools()
		game.magnification=game.DEFAULT_ZOOM
		assert(Shift.until(sim,func():return b.output>0))
		assert(b.output==2 and sim.amount(plot,"board")==2)
		await frame("working"+str(nation))
		await restore_shot("working"+str(nation),"copy"+str(nation))
	print("PASS four sizes, nine building entrances, four sawmill plans, crews and output after placement and restore")
	await finish()
