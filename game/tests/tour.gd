extends SceneTree

# The only edits are to time, viewpoint and captions. Place the sawmill
# in Free play, then follow the work on this and other real islands.
const G = preload("../core/grid.gd")
const Island = preload("../island.tscn")
const Stage = preload("busy_shore.gd")
const Titles = preload("tour_titles.gd")
const Shift = preload("shift.gd")
const Watch = preload("../view/watch.gd")
const FPS := 30
const LENGTH := 181
const FADE := [3,6,27,33,38,43,51,59,68,76,80,84,88,95,101,107,114,120,126,131,137,142,150,177]
const STOPS := [1,4,8,11,13,15,17,20,23,26,29,32,34,35,36,39,42,45,47,50,53,56,58,61,65,68,70,72,74,78,82,86,89,93,97,100,103,106,109,112,117,122,125,128,134,139,145,148,151,154,157,161,167,173,176,179]
var game
var sim
var film := Titles.new()
var sample := ""
var probe := false
var saw := G.at(-2,2)
var post := G.at(-3,5)
var origin := {}
var look := Vector2.ZERO
var finish := Vector2.ZERO
var start := 0.
var end := 1.
var wide := 1.
var tight := 1.
var base := 0
var fair_count := 0
var audio := ""

func _init() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg=="--probe":probe=true
		if arg.begins_with("--frames="):sample=arg.trim_prefix("--frames=")
	run.call_deferred()

func skip(to: int) -> void:
	assert(sim.s.tick<=to)
	while sim.s.tick<to:sim.advance()
	sim.notices.clear()
	game.message_left=0.
	game.accumulator=0.

func setup(town) -> void:
	sim=town
	game.replace_game(sim,Vector2.ZERO,1.6)
	game.hidden_ui=true
	sim.notices.clear()

func pan(t: int, duration: float, a: Vector2, b: Vector2, z: float, close: float) -> void:
	start=float(t)
	end=start+duration
	look=a
	finish=b
	wide=z
	tight=close

func landscape(label: String, words: String, speed:=2) -> void:
	game.reset_tools()
	game.hidden_ui=true
	game.set_speed(speed)
	film.note(label,words)

func work(t: int, duration: int, kind: String, label: String, words: String, speed:=2) -> void:
	landscape(label,words,speed)
	var cell: int=sim.of_kind(kind)
	assert(cell>=0,kind)
	game.act("inspect/"+str(cell))
	game.act("watch")
	var p:=G.pos(cell)+Vector2(0,-6)
	pan(t,duration,p+Vector2(-13,-3),p+Vector2(15,9),3.,3.)
	print(t," s  ·  ",kind,"  ·  ",sim.s.tick,"  ·  ",sim.status(cell))

func workshop(t:int, duration:int, kind:String, chapter:String, label:String, earliest:int, speed:=4) -> void:
	var cell: int=sim.of_kind(kind)
	var b: Dictionary=sim.s.sites[cell]
	# Find the start of this job. An earlier batch may already be closing.
	assert(Shift.until(sim,func():return sim.s.tick>=base+earliest and b.progress>0. and b.progress<1.,6500),kind)
	skip(sim.s.tick)
	work(t,duration,kind,chapter,label,speed)

func frontier() -> void:
	skip(2000)
	assert(sim.build(post,"post")=="")
	origin=sim.territory.duplicate()
	var copy=game.Sim.new()
	copy.restore(sim.s.duplicate(true))
	assert(Shift.until(copy,func():return Watch.Guard.roster(copy.s,post).size()>0,4200))
	skip(copy.s.tick-44)
	assert(sim.s.sites[post].ready and not Watch.Guard.roster(sim.s,post))
	film.frontier=true
	landscape("THE WATCH     /     ALDER BAY","A guard walks to the frontier")
	pan(68,8,G.pos(post)+Vector2(140,-14),G.pos(post)-Vector2(92,2),1.84,1.17)

func community(t:int) -> void:
	film.frontier=false
	var culture:=1+floori((t-76)/4.)
	var town=game.Sim.new()
	town.begin(144,"village",culture)
	setup(town)
	skip(65)
	landscape("THE FOUR SHORES     /     HARBOUR HALL",town.Communities.NAMES[culture])
	pan(t,4,Vector2(-38,-73),Vector2(29,-55),2.2,2.2)

func scene(t: int) -> void:
	match t:
		3:
			game.act("new")
			game.sound.cue("touch")
		6:
			game.act("begin")
			sim=game.sim
			assert(sim.s.seed==144 and sim.s.mode=="village")
			game.hidden_ui=true
			film.note("AURELIA     /     ALDER BAY","The Harbour Hall")
			pan(t,4,Vector2(0,-62),Vector2(-50,-22),2.25,1.36)
		10:
			game.hidden_ui=false
			game.act("palette/Craft")
			game.sound.cue("touch")
		12:
			if not game.auto_road:game.act("auto")
			game.act("choose/saw")
			game.act("orient/-1")
			game.center=G.pos(saw)+Vector2(110,-38)
			game.magnification=1.77
			game.sound.cue("touch")
		14:
			game.act("rotate/back")
			game.sound.cue("touch")
		16:
			assert(sim.s.tick==50 and game.facing==G.SIDE)
			game.world_click(saw,false)
			assert(sim.s.sites[saw].facing==G.SIDE)
			game.set_speed(2)
		17:
			work(t,10,"lodge","THE GROVE     /     WOODCUTTER","From standing tree to timber")
		27:
			assert(sim.s.sites[saw].progress>0 and sim.Blueprint.grading(sim.s.sites[saw]))
			work(t,6,"saw","CONSTRUCTION     /     SURVEYOR","A level foundation",1)
			game.act("workforce")
		33:
			skip(215)
			assert(sim.s.freight.values().any(func(q):return q.good=="log" and q.aboard))
			landscape("THE RELAY     /     ONE CARRIER PER ROAD","Timber changes hands at a flag")
			pan(t,5,Vector2(-226,-50),Vector2(-119,-4),3.,3.)
		38:
			skip(574)
			assert(sim.s.carriers.any(func(p):return p.mule and p.loaded))
			landscape("THE RELAY     /     THE FIRST UPGRADE","A busy dirt road can take one mule")
			pan(t,5,Vector2(52,27),Vector2(-28,30),2.6,2.6)
		43:
			skip(635)
			work(t,8,"saw","CONSTRUCTION     /     FOUR BUILDERS","From a timber frame to a roof",4)
		51:
			assert(sim.s.sites[saw].ready)
			workshop(t,8,"saw","THE SAWMILL     /     SAWYER AND CARRIAGE HAND","One log makes two planks",1260,2)
		54:game.Workforce.welcome(sim,saw,game.sound.narrator)
		59:
			assert(sim.s.sites[saw].output>0)
			workshop(t,9,"pier","THE BAY     /     FISHER","A cast beyond the jetty",1550)
			var point: Vector2=game.center
			pan(t,9,point+Vector2(-50,-20),point+Vector2(32,10),2.,2.)
		68:frontier()
		73:
			assert(sim.territory.size()>origin.size())
			film.note("WATCH POST     /     FIRST ARRIVAL","%d new plots inside the border" % (sim.territory.size()-origin.size()))
		76,80,84:community(t)
		88:
			setup(Stage.load_town("one"))
			base=sim.s.tick
			assert(sim.s.made.size()==sim.Book.GOODS.size() and sim.s.fairs.size()==4)
			landscape("AURELIA     /     THE GROWING TOWN","%d buildings and %d residents"%[sim.s.sites.size(),sim.population()],1)
			pan(t,7,Vector2(-114,-82),Vector2(114,41),1.,1.)
		95:workshop(t,6,"brew","THE BREWERY     /     NIGHT SHIFT","Grain and water for the copper mines",360)
		101:workshop(t,6,"tanner","THE TANNERY     /     LEATHER","Hides for the bookbinder",1140)
		107:workshop(t,7,"papermill","THE PAPER MILL     /     REEDS","Lift a sheet from the pulp",1620)
		114:workshop(t,6,"printer","THE PRINT SHOP     /     TYPE","Paper and ink at the press",2100)
		120:workshop(t,6,"compassmaker","THE COMPASS SHOP     /     NAVIGATION","Set the needle beneath glass",3600)
		126:workshop(t,5,"chartroom","THE CHART ROOM     /     NAVIGATION","Trace the coast in ink",4700)
		131:workshop(t,6,"dyer","THE DYE HOUSE     /     MADDER","Cloth for a tailor or a signal loft",5000)
		137:workshop(t,5,"pastryshop","THE PASTRY SHOP     /     HONEY","A tray of apple tarts",5900)
		142:
			workshop(t,8,"wharf","THE TRADING QUAY     /     EXPORTS","A ship leaves the island",6600)
			var quay: Vector2=game.center
			pan(t,8,quay+Vector2(-28,-26),quay+Vector2(28,85),1.8,1.8)
		150:
			setup(Stage.load_town("two"))
			assert(sim.s.fair.stage=="arriving")
			var venue: int=sim.of_kind("pavilion")
			fair_count=sim.s.fairs[3]
			work(t,6,"pavilion","LANTERN NIGHTS     /     JADE RIVERS","Guests arrive at the pavilion")
			var p:=G.pos(venue)
			pan(t,6,p-Vector2(52,56),p-Vector2(0,5),2.,2.)
		156:
			assert(sim.s.fair.stage=="open")
			work(t,9,"pavilion","LANTERN NIGHTS     /     FOUR SHORES","A lute for the visitors")
		165:
			film.note("","")
			game.hidden_ui=false
			game.act("workforce")
		169:game.act("workforce")
		173:
			landscape("LANTERN NIGHTS     /     THE LAST DANCE","Trading partners and neighbours")
			pan(t,4,G.pos(sim.of_kind("pavilion")),Vector2(310,73),2.24,1.54)
		177:
			assert(sim.s.fairs[3]==fair_count+1)
			film.note("ROMANI ITE DOMUM     /     THE FOUR SHORES","Alder Bay")
			pan(t,4,Vector2(310,73),Vector2(0,-91),1.54,.56)

func camera(t: float) -> void:
	if not game.hidden_ui:return
	if t>=68. and t<73.:
		for guard in sim.s.guards:
			if guard.station==post and guard.path:
				var pos:=Watch.road(sim.s,guard,game.accumulator/sim.STEP)
				look=pos+Vector2(0,-18)
				break
	var u:=smoothstep(start,end,t)
	game.magnification=lerpf(wide,tight,u)
	# A pan moves by whole screen pixels to keep eaves and cobblestones steady.
	game.center=(look.lerp(finish,u)*game.magnification).round()/game.magnification

func run() -> void:
	game=Island.instantiate()
	game.isolated=true
	root.add_child(game)
	game.set_process_input(false)
	game.set_process(false)
	if probe:game.sound.narrator.configure(false,true,0.)
	film.scene=self
	game.hud.get_parent().add_child(film)
	assert(game.front)
	for frame in FPS*LENGTH:
		var t:=float(frame)/FPS
		var second:=floori(t)
		if frame%FPS==0:scene(second)
		camera(t)
		if sim and t<150.:
			sim.notices.clear()
			game.message_left=0.
		game._process(1./FPS)
		if game.tool=="build":game.hover=saw
		film.reveal+=1./FPS
		film.wipe=0.
		for now in FADE:
			film.wipe=maxf(film.wipe,1.-smoothstep(0.,.16,absf(t-now)))
		film.queue_redraw()
		if game.sound.narrator.subtitle!=audio:
			audio=game.sound.narrator.subtitle
			if audio:print("%.1f s   %s"%[t,audio])
		if not sample.is_empty() and frame%FPS==15 and second in STOPS:
			await RenderingServer.frame_post_draw
			assert(root.get_texture().get_image().save_png(sample.path_join(str(second)+".png"))==OK)
		if not probe:await process_frame
	print("PASS isolated gameplay tour")
	await game.shutdown()
