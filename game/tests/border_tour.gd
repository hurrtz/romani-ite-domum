extends SceneTree

# The guide uses the unmodified free play simulation, the ordinary
# inspector and trades paid from the Hall. Cuts skip time while the post is built.
const G=preload("res://core/grid.gd")
const Island=preload("res://island.tscn")
const Watch=preload("res://view/watch.gd")
const Guard=Watch.Guard
const Plan=preload("res://tests/workshop_town.gd")
const FPS:=30
const LENGTH:=46
enum Event { RECRUIT, DISPATCH, ARRIVAL }
const BOOKMARKS:=[20,117,185,256,294,326,380,426,464,531,598,640,684,750,799,834,904,988,1040,1085,1120,1153,1192,1240,1319,1358]
var game
var sim
var camp:=G.at(0,6)
var post:=G.at(-3,5)
var dispatch:=-1
var origin:={}
var first:={}
var frames:=""
var probe:=false

class Guide extends "res://interface/paint.gd":
	var scene
	var clock:=0.
	var circle:=Vector2.INF
	var title:=""
	var heading:=""
	var action:=""
	var top:=false

	func highlight(rect:Rect2) -> void:
		var outer:=rect.grow(6.+1.8*sin(clock*5))
		for k in [Vector2.ZERO,Vector2(1,0),Vector2.ONE,Vector2(0,1)]:
			var p:Vector2=(outer.position+outer.size*k).round()
			var signum:Vector2=Vector2.ONE-2.*k
			var line:=PackedVector2Array([p+Vector2(0,14*signum.y),p,p+Vector2(15*signum.x,0)])
			draw_polyline(line,INK,7.)
			draw_polyline(line,GOLD,4.)

	func _draw() -> void:
		var game=scene.game
		var town=scene.sim
		if clock>32. and game.modal.is_empty():
			for n in town.territory:
				if scene.origin.has(n):continue
				var extra:bool=not scene.first.is_empty() and not scene.first.has(n)
				var tint:=GOLD if extra else Color("8affe2")
				var here:Vector2=game.screen(G.pos(n))
				var r:=4.+1.6*sin(clock*4.)
				draw_circle(here,r+2.,INK)
				draw_circle(here,r,tint)
		if circle.is_finite():
			var foot:Vector2=game.screen(circle)
			draw_set_transform(foot,0.,Vector2(1.,.51))
			var r:=27.+2.*sin(clock*6.)
			draw_arc(Vector2.ZERO,r,0.,TAU,48,INK,5.,true)
			draw_arc(Vector2.ZERO,r,0.,TAU,48,GOLD,3.,true)
			draw_set_transform(Vector2.ZERO)
		if action:
			for row in game.hud.hits:
				if row[1]==action:
					highlight(row[0])
					break
		var x:=286. if not game.hidden_ui and not top else 352.
		var y:=111. if top else (742. if game.hidden_ui else 674.)
		var box:=Rect2(x,y,738.,116.)
		border(box,Color("132d30f9"),true)
		var gold:=GOLD if town.territory.size()==scene.origin.size() else MINT
		write(heading,x+26,y+34,16,GOLD,heavy)
		write(title,x+26,y+68,25,IVORY,display)
		assert(length_of(title,25,display)<551,title)
		var hall:=Guard.roster(town.s,G.HOME).size()
		var label:="Town guards    %d / %d       ·       At the Hall    %d"%[town.s.guards.size(),Guard.capacity(town),hall]
		if clock>26. and town.s.sites.has(scene.post):
			label+="       ·       At the post    %d / 2"%Guard.roster(town.s,scene.post).size()
		write(label,x+26,y+96,17,Color("cbe4d9"),heavy)
		draw_line(Vector2(x+593,y+20),Vector2(x+593,y+96),LINE,1.)
		centered(str(town.territory.size()),Rect2(x+593,y+16,137,51),37,gold,display)
		centered("PLOTS",Rect2(x+593,y+66,137,28),16,FAINT,heavy)

var guide:=Guide.new()

func _init() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg=="--probe":probe=true
		if arg.begins_with("--frames="):frames=arg.trim_prefix("--frames=")
	run.call_deferred()

func skip(to:int) -> void:
	assert(sim.s.tick<=to)
	while sim.s.tick<to:sim.advance()
	sim.notices.clear()
	game.message_left=0.
	game.accumulator=0.

func inspect(cell:int) -> void:
	game.act("inspect/"+str(cell))
	game.act("watch")
	game.center=G.pos(cell)+Vector2(33,-17)
	game.magnification=2.7

# Use a private copy to locate each event before filming it. Freight
# timing can change the arrival of the last piece of construction stock.
func ahead(event:Event) -> int:
	var future=game.Sim.new()
	future.restore(sim.s.duplicate(true))
	var stationed:=Guard.roster(sim.s,post).size()
	for i in 4200:
		future.advance()
		match event:
			Event.RECRUIT:
				if future.s.guards.size()>sim.s.guards.size():return future.s.tick
			Event.DISPATCH:
				if Guard.marching(future.s,post):return future.s.tick
			Event.ARRIVAL:
				if Guard.roster(future.s,post).size()>stationed:return future.s.tick
	assert(false,"The planned shift did not finish")
	return -1

# Cut to the last part of the actual walk. Leave a few frames for
# the new boundary to settle before the captain counts the extra plots.
func arrival(frames_left:int) -> void:
	var ticks:=floori((frames_left-6)*game.speed*game.GAME_SECONDS_PER_SECOND/(FPS*sim.STEP))
	skip(maxi(sim.s.tick,ahead(Event.ARRIVAL)-ticks))

func prepare() -> void:
	game=Island.instantiate()
	game.isolated=true
	root.add_child(game)
	game.set_process_input(false)
	game.set_process(false)
	game.sound.narrator.configure(false,false,0.)
	sim=game.sim
	sim.begin(144,"village",0,{"size":1,"resources":1,"supplies":2})
	# Trade planks for the extra cloth needed for a full kit. The new
	# sawmill supplies the remaining boards for the barracks and post.
	for good in ["cloth","cloth","cloth","cloth","ale","buckler","mail","helm","boots","sword","tools"]:
		assert(sim.barter(good)=="",good)
	Plan.develop(sim,[[-2,0,"saw"],[2,2,"house"],[-3,2,"house"],[0,6,"barracks"],[-2,2,"picket"]])
	# Households have eaten the opening loaves by the time the school opens.
	assert(Plan.Shift.until(sim,func():return sim.s.sites[camp].ready))
	for good in ["fish","fish","bread"]:assert(sim.barter(good)=="",good)
	skip(ahead(Event.RECRUIT)-192)
	assert(sim.Assignments.count(sim.s.sites[camp])==2 and Guard.roster(sim.s,G.HOME).size()==3)
	origin=sim.territory.duplicate()
	inspect(camp)
	game.set_speed(4)
	guide.scene=self
	game.hud.get_parent().add_child(guide)

func caption(label:String, text:String, action:="", top:=false) -> void:
	guide.heading=label
	guide.title=text
	guide.action=action
	guide.top=top

func action(f:int) -> void:
	match f:
		0:caption("BARRACKS     /     RECRUITMENT","The barracks train guards for the town.")
		104:guide.action="workforce"
		145:
			game.act("workforce")
			caption("BARRACKS     /     MEET CREW","One instructor stays to train each recruit.")
		249:
			game.act("workforce")
			caption("BARRACKS     /     ONE SHIFT","Choose a sword or bow for each class.")
		288:
			assert(sim.s.guards.size()==5 and Guard.roster(sim.s,G.HOME).size()==3)
			assert(sim.territory==origin)
			caption("NEW GUARD     /     ON THE ROAD","The graduate walks to the Hall.")
			game.set_speed(2)
			game.hidden_ui=true
			game.reset_tools()
		433:game.set_speed(4)
		464:
			assert(Guard.roster(sim.s,G.HOME).size()==4 and sim.territory==origin)
			game.hidden_ui=false
			inspect(camp)
			caption("BARRACKS     /     THE RESERVE","Four guards now wait at the Hall.")
		534:guide.action="palette/Watch"
		586:
			game.act("palette/Watch")
			game.sound.cue("touch")
			caption("EXPAND BORDERS     /     WATCH","Choose a garrison for the frontier.","choose/post",true)
		650:
			if not game.auto_road:game.act("auto")
			game.act("choose/post")
			game.sound.cue("touch")
			caption("WATCH POST     /     PLACEMENT","Green dots mark the first guard’s reach.","",true)
		790:
			skip(sim.s.tick+285)
			game.world_click(post,false)
			assert(sim.s.sites[post].kind=="post")
			game.hidden_ui=true
			caption("WATCH POST     /     CONSTRUCTION","The builders prepare the new post.")
		814:
			dispatch=ahead(Event.DISPATCH)
			skip(dispatch-68)
			assert(not sim.s.sites[post].ready)
		860:
			skip(dispatch)
			assert(Guard.marching(sim.s,post))
			assert(sim.s.sites[post].ready and sim.territory==origin)
			assert(Guard.set_staff(sim,post,1)=="")
			game.set_speed(1)
			game.hidden_ui=false
			inspect(post)
			caption("WATCH POST     /     EMPTY","The post is ready. The guard is on the way.")
		960:
			game.hidden_ui=true
			game.reset_tools()
			game.set_speed(4)
			arrival(1075-f)
			caption("WATCH POST     /     FIRST ARRIVAL","Watch the boundary stones.")
		1075:
			assert(Guard.roster(sim.s,post).size()==1)
			assert(sim.territory.size()-origin.size()==52)
			first=sim.territory.duplicate()
			caption("WATCH POST     /     ONE GUARD","The first guard claims 52 plots.")
		1130:
			game.hidden_ui=false
			inspect(post)
			game.act("garrison")
			caption("WATCH POST     /     STAFFING AND RANKS","Request a second guard.","staff/1")
		1175:
			game.act("staff/1")
			assert(sim.s.sites[post].beds==2)
		1186:
			game.act("close")
			game.hidden_ui=true
			game.reset_tools()
			arrival(1328-f)
			caption("WATCH POST     /     SECOND ARRIVAL","A second guard extends the border.")
		1328:
			assert(Guard.roster(sim.s,post).size()==2)
			assert(sim.territory.size()-first.size()==11)
			caption("WATCH POST     /     TWO GUARDS","Eleven more plots. A gain of 63 in all.")

func camera(f:int) -> void:
	var t:=f/float(FPS)
	guide.circle=Vector2.INF
	if f>=288 and f<464:
		var g:Dictionary=sim.s.guards.back()
		var p:=Watch.road(sim.s,g,game.accumulator/sim.STEP) if g.path else G.pos(G.HOME)+Watch.Doors.entry(sim.s,G.HOME)
		if g.path:guide.circle=p
		var amount:=smoothstep(9.6,10.5,t)
		game.center=(G.pos(camp)+Vector2(33,-17)).lerp(p+Vector2(0,-18),amount)
		game.magnification=lerpf(2.7,2.25,amount)
	if f>=586 and f<790:
		var amount:=smoothstep(19.53,21.8,t)
		game.center=(G.pos(camp)+Vector2(33,-17)).lerp(G.pos(post)+Vector2(-67,-10),amount)
		game.magnification=lerpf(2.7,1.19,amount)
	elif f>=790 and f<860:
		game.center=G.pos(post)-Vector2(0,30)
		game.magnification=lerpf(1.82,2.65,smoothstep(26.3,28.6,t))
	elif f>=960 and f<1130 or f>=1186:
		var first_guard:=f<1130
		var shift:=smoothstep(33.,35.65,t) if first_guard else smoothstep(40.9,43.48,t)
		game.center=G.pos(post)+Vector2(172,-18).lerp(Vector2(-47,12),shift)
		game.magnification=lerpf(1.82,1.21,shift)
		for g in sim.s.guards:
			if g.path and g.station==post:
				guide.circle=Watch.road(sim.s,g,game.accumulator/sim.STEP)

func run() -> void:
	prepare()
	var old:=[]
	for f in LENGTH*FPS:
		action(f)
		camera(f)
		guide.clock=f/float(FPS)
		sim.notices.clear()
		game.message_left=0.
		game._process(1./FPS)
		if game.tool=="build":game.hover=post
		guide.queue_redraw()
		var state:=[sim.s.guards.size(),Guard.roster(sim.s,G.HOME).size(),Guard.roster(sim.s,post).size(),sim.territory.size()]
		if state!=old:
			print("Frame %4d · tick %d · town / Hall / post / plots "%[f,sim.s.tick],state)
			old=state
		if not frames.is_empty() and f in BOOKMARKS:
			await RenderingServer.frame_post_draw
			assert(root.get_texture().get_image().save_png(frames.path_join(str(f)+".png"))==OK)
		if not probe:await process_frame
	print("PASS isolated watch post tour")
	await game.shutdown()
