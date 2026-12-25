extends "../tests/play_scene.gd"

# The tree window: what is shut, what can begin, what is at hand, the ways
# that lead there, the cheat, an opponent's academy and an ordered road.
const Saves:=preload("../storage/saves.gd")
const Shift:=preload("../tests/shift.gd")

func flash() -> void:
	game.hud.queue_redraw()
	await process_frame
	await process_frame

func press(command:String) -> void:
	await flash()
	hit(command)
	await flash()

func offers(command:String) -> bool:
	return game.hud.hits.any(func(item):return item[1]==command)

func valid() -> void:
	assert(Saves.new().valid({"version":Saves.VERSION,"state":game.sim.s,"center":Vector2.ZERO,"zoom":1.}))

func island(mode:String,options:={}) -> void:
	game.hud.close_all()
	game.front=true
	game.next_seed=144
	game.next_culture=0
	game.next_mode=mode
	game.next_options=game.Sim.Options.STANDARD.merged(options)
	game.next_opponents=[{"culture":2,"level":0}]
	game.begin_island()
	game.set_speed(0)
	await flash()

func tree():
	return game.hud.find("research").page

func run() -> void:
	start()
	# The chapters leave a mark: two options and Aurelia's own branch.
	game.treasury.opened=[2,0,0,0,0]
	await shelf()
	await island("village")
	var Research=game.Sim.Research
	var s:Dictionary=game.sim.s
	assert(s.research.open==[2,0,0,0,0,0])
	await press("toggle/menu")
	assert(offers(".open/options"))
	await press(".open/research")
	var page=tree()
	assert(page.columns()==[0,1,2,3,4,5] and page.title()=="Research" and page.usual()=="salvage")
	assert(page.heading(0,Research.column(0,0))=="0 of 5 discovered" and page.heading(5,Research.column(0,5))=="Opens with a gate")
	assert([page.state("salvage"),page.state("roadbed"),page.state("saddles"),page.state("concrete")]==[page.State.OPEN,page.State.WAITS,page.State.SHUT,page.State.SHUT])
	assert(page.outlook(page.State.OPEN)=="Nobody studies yet. Build an academy.")
	assert(page.ties("roadbed",page.State.WAITS)=="Needs Salvage. Leads to Pack saddles, Switchbacks.")
	# What is not open yet is only told about.
	await press(".study/concrete")
	assert(Research.subject(s)=="" and page.picked=="concrete")
	await cheat()
	var cell:=Shift.fit(game.sim,"academy",game.sim.G.STEPS[0])
	await press(".study/concrete")
	assert(Research.subject(s)=="concrete" and page.state("concrete")==page.State.NOW)
	assert("studies here. About 6 of 6 minutes to go. The next discovery takes 8 minutes and 4 loads." in page.outlook(page.State.NOW))
	valid()
	game.hud.close_all()
	game.hud.open("house/%d"%cell)
	await press("open/research")
	assert(game.hud.has("research"))
	Research.learn(game.sim,"paving")
	await flash()
	assert(page.rank("paving",page.State.MADE)=="First discovery on this island")
	await road()
	await rival()
	# For nobody: no academy to build and nothing in the menu.
	await island("village",{"research":1})
	assert(not Research.on(game.sim.s))
	game.hud.open("houses")
	assert("academy" not in game.hud.find("houses").page.kinds())
	game.hud.close_all()
	game.hud.open("menu")
	await flash()
	assert(not offers(".open/research"))
	await letter()
	print("PASS the tree, its ways in, the cheat, a paved road, an opponent's academy, no research, and what the campaign keeps")
	await finish()

# New island says how much is open.
func shelf() -> void:
	game.front=true
	game.hud.front.open(game)
	await press("open/new")
	var page=game.hud.find("new").page
	assert(page.studies(0)=="Research: 2 of 30" and page.studies(1)=="Research: 2 of 30")
	page.act([".advance","research","1"])
	assert(page.studies(0)=="No research")
	page.act([".usual"])
	assert(page.studies(0)=="Research: 2 of 30")

func cheat() -> void:
	var before:Array=game.treasury.opened.duplicate()
	var key:=InputEventKey.new()
	key.keycode=KEY_F8
	key.pressed=true
	assert(not game.playtest_key(key))
	game.winter=true
	assert(game.playtest_key(key) and not game.sim.s.research.has("open"))
	assert(game.sim.Research.choices(game.sim.s)==["salvage","nursery","marks","manure","signals","concrete","paving"])
	assert(game.playtest_key(key))
	game.treasury.collect(game.sim.s)
	assert(game.treasury.opened==before)
	game.winter=false
	valid()

func road() -> void:
	var sim=game.sim
	game.hud.close_all()
	var line:Array=sim.sections.lines.filter(func(way):return way.size()>2 and sim.Patrol.bare(sim.s,way)).front()
	var middle:int=line[1]
	assert(not sim.s.markers.has(middle))
	game.hud.open("ground/%d"%middle)
	await flash()
	var stock:int=sim.reserve("stone")
	var price:int=sim.Patrol.slabs(sim.s,line)
	await press("pave/%d"%middle)
	assert(sim.reserve("stone")==stock-price and not game.hud.has("ground/%d"%middle))
	valid()
	game.hud.open("ground/%d"%middle)
	await flash()
	assert(not offers("pave/%d"%middle) and game.hud.hits.any(func(item):return item[1].begins_with("recall/")))

func rival() -> void:
	await island("battle")
	var town=game.sim.rivals[0]
	var home:int=town.s.home
	assert(game.sim.Research.study(town,"salvage")=="")
	game.hud.open("research/%d"%home)
	await flash()
	assert(not game.hud.has("research/%d"%home),"Out of sight, out of mind")
	for n in game.sim.G.within(home,3):game.sim.s.sight[n]=game.sim.Vision.HERE
	game.hud.open("research/%d"%home)
	await flash()
	var page=game.hud.find("research/%d"%home).page
	assert(page.foreign() and page.title()=="Fjord Clans 1" and page.state("salvage")==page.State.NOW)
	await press(".study/salvage")
	assert(not offers("study/roadbed") and game.sim.Research.subject(game.sim.s)=="" and page.outlook(page.State.NOW)=="")

# What a chapter opens is kept at once.
func letter() -> void:
	game.hud.close_all()
	game.treasury.opened=[0,0,0,0,0]
	game.front=true
	assert(game.begin_chapter(0,0))
	game.set_speed(0)
	assert(game.treasury.opened==[1,0,0,0,0] and game.hud.has("letter"))
	await press("open/research")
	assert(tree().columns()==[0,1,2,3,4,5] and tree().state("salvage")==tree().State.OPEN and tree().state("roadbed")==tree().State.SHUT)
	# A wish fulfilled opens the next one and is written down within a second.
	var s:Dictionary=game.sim.s
	s.chapter=2
	for i in 10:game.step()
	assert(game.treasury.opened==[mini(5,game.sim.Research.earned(game.sim)),0,0,0,0] and game.treasury.opened[0]>1,str(game.treasury.opened))
	valid()
