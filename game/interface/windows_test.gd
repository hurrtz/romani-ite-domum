extends "../tests/play_scene.gd"

# The window manager and the rules for the pointer and the keys.
const Saves:=preload("../storage/saves.gd")

func mouse(point:Vector2,button:int,down:bool) -> void:
	var event:=InputEventMouseButton.new()
	event.button_index=button
	event.pressed=down
	event.position=point
	game._input(event)

func press(point:Vector2,button:=MOUSE_BUTTON_LEFT) -> void:
	mouse(point,button,true)
	mouse(point,button,false)

func move(point:Vector2,by:Vector2) -> void:
	var event:=InputEventMouseMotion.new()
	event.position=point
	event.relative=by
	game._input(event)

func key(code:Key,shift:=false) -> void:
	var event:=InputEventKey.new()
	event.keycode=code
	event.pressed=true
	event.shift_pressed=shift
	game._input(event)

func keys() -> Array:
	return game.hud.panes.map(func(pane):return pane.key)

# Where a click hits this command, on the screen.
func place(command:String) -> Vector2:
	for item in game.hud.hits:
		if item[1]==command and game.hud.hit(item[0].get_center())==command:return item[0].get_center()*game.hud.scale.x
	assert(false,"Button missing "+command)
	return Vector2.ZERO

func ledge() -> void:
	# Four buttons and nothing else on the screen of a running island.
	game.set_speed(1)
	await frame("ledge")
	var commands:Array=game.hud.hits.map(func(item):return item[1])
	game.set_speed(0)
	assert(commands==["block","toggle/map","toggle/menu","sites","toggle/mail"],str(commands))
	for pair in [["toggle/map","map"],["toggle/menu","menu"],["toggle/mail","mail"]]:
		press(place(pair[0]))
		await frame(pair[1])
		assert(keys()==[pair[1]])
		press(place(pair[0]))
		await frame(pair[1])
		assert(keys()==[])
	press(place("sites"))
	assert(game.sites)
	press(place("sites"))
	assert(not game.sites)
	# The main menu makes way for what is chosen in it.
	key(KEY_M)
	await frame("menu")
	press(place(".open/stock"))
	assert(keys()==["stock"])
	game.hud.close_all()

func dragging() -> void:
	game.hud.open("stock")
	game.hud.open("shares")
	await frame("two")
	var stock=game.hud.find("stock")
	var shares=game.hud.find("shares")
	assert(keys()==["stock","shares"])
	# A press on its frame picks a window up and brings it to the front.
	var ratio:float=game.hud.scale.x
	game.hud.lift(stock)
	await frame("lifted")
	assert(keys()==["shares","stock"])
	var corner:Vector2=(stock.box.position+Vector2(30,8))*ratio
	var from:Vector2=stock.at
	var camera:Vector2=game.center
	mouse(corner,MOUSE_BUTTON_LEFT,true)
	move(corner+Vector2(90,-60)*ratio,Vector2(90,-60)*ratio)
	mouse(corner+Vector2(90,-60)*ratio,MOUSE_BUTTON_LEFT,false)
	assert(stock.at.is_equal_approx(from+Vector2(90,-60)) and game.center==camera and not game.hud.held)
	# It opens there again, and never leaves the screen.
	await frame("moved")
	from=stock.at
	game.hud.toggle("stock")
	game.hud.toggle("stock")
	await frame("again")
	stock=game.hud.find("stock")
	assert(stock.at==from)
	corner=(stock.box.position+Vector2(30,8))*ratio
	mouse(corner,MOUSE_BUTTON_LEFT,true)
	move(corner+Vector2(9000,9000),Vector2(9000,9000))
	mouse(corner+Vector2(9000,9000),MOUSE_BUTTON_LEFT,false)
	await frame("edge")
	assert(Rect2(Vector2.ZERO,game.hud.size).encloses(stock.box) and stock.at!=from)
	# The cross, a right click and Escape each close one window.
	press(place("close/stock"))
	assert(keys()==["shares"])
	press(game.hud.find("shares").box.get_center()*ratio,MOUSE_BUTTON_RIGHT)
	assert(keys()==[])
	game.hud.open("stock")
	game.hud.open("army")
	key(KEY_ESCAPE)
	assert(keys()==["stock"])
	key(KEY_ESCAPE)
	assert(keys()==[])
	key(KEY_ESCAPE)
	assert(keys()==["options"])
	key(KEY_ESCAPE)

func ground() -> void:
	# Clicks behind a window do not reach the island, drags move it.
	var sim=game.sim
	game.hud.open("army")
	await frame("army")
	var pane=game.hud.find("army")
	var inside:Vector2=pane.box.end-Vector2(20,20)
	assert(game.hud.hit(inside)=="frame")
	press(inside*game.hud.scale.x)
	assert(keys()==["army"])
	game.hud.close_all()
	await frame("free")
	var camera:Vector2=game.center
	var start:Vector2=game.screen(G.pos(G.at(3,-3)))
	mouse(start,MOUSE_BUTTON_LEFT,true)
	move(start+Vector2(40,24),Vector2(40,24))
	mouse(start+Vector2(40,24),MOUSE_BUTTON_LEFT,false)
	assert(keys()==[] and game.center!=camera and not game.dragging)
	game.center=game.HOME_CAMERA
	await frame("back")
	press(game.screen(G.pos(G.HOME)))
	assert(keys()==["house/%d"%G.HOME])
	# Several buildings may be open at once, but only one place.
	var other:int=sim.of_kind("forester")
	game.world_click(other)
	assert(keys()==["house/%d"%G.HOME,"house/%d"%other])
	game.world_click(sim.front(other))
	var plot:=-1
	for n in sim.open_land:
		if plot<0 and sim.capacity(n)>1:plot=n
	game.world_click(plot)
	assert(keys()==["house/%d"%G.HOME,"house/%d"%other,"ground/%d"%plot])
	# The window opens beside the place, not on top of it.
	game.hud.close_all()
	game.center=G.pos(plot)
	await frame("beside")
	game.world_click(plot)
	await frame("plot")
	assert(not game.hud.panes[0].box.has_point(game.hud.spot(plot)))
	# R turns the entrance that a new building gets.
	var page=game.hud.panes[0].page
	key(KEY_R)
	var side:int=page.side
	key(KEY_R)
	assert(side and page.side!=side)
	key(KEY_R,true)
	assert(page.side==side)
	game.hud.close_all()

func gestures() -> void:
	var zoom:float=game.magnification
	var camera:Vector2=game.center
	var swipe:=InputEventPanGesture.new()
	swipe.position=Vector2(200,400)
	swipe.delta=Vector2(20,-10)
	# Measure the visible displacement over hills at both zoom limits.
	for level in [.52,zoom,3.2]:
		game.magnification=level
		game.center=camera
		var before:Vector2=game.Lens.lift(game.sim.s,camera)
		game._input(swipe)
		var moved:Vector2=(game.Lens.lift(game.sim.s,game.center)-before)*level
		assert(moved.distance_to(Vector2(13.2,-6.6))<.01,str([level,moved]))
		assert(game.magnification==level)
	game.center=camera
	game.magnification=zoom
	press(Vector2(200,400),MOUSE_BUTTON_WHEEL_UP)
	assert(game.magnification>zoom)
	game.hud.open("stock")
	await frame("wheel")
	zoom=game.magnification
	swipe.position=game.hud.find("stock").box.get_center()*game.hud.scale.x
	camera=game.center
	game._input(swipe)
	assert(game.center==camera)
	press(swipe.position,MOUSE_BUTTON_WHEEL_UP)
	assert(game.magnification==zoom)
	game.hud.close_all()
	game.magnification=game.DEFAULT_ZOOM

func chart() -> void:
	# Pressing on the map looks there, and the drag goes on.
	game.hud.open("map")
	await frame("map")
	var page=game.hud.page_of("map")
	var middle:Vector2=page.sheet.get_center()*game.hud.scale.x
	mouse(middle,MOUSE_BUTTON_LEFT,true)
	var first:Vector2=game.center
	assert(first.distance_to(page.look(middle/game.hud.scale.x))<1.)
	move(middle+Vector2(60,20),Vector2(60,20))
	assert(game.center.x>first.x and game.center.y>first.y)
	mouse(middle+Vector2(60,20),MOUSE_BUTTON_LEFT,false)
	assert(keys()==["map"] and game.charting=="")
	game.hud.close_all()
	key(KEY_H)
	assert(game.center==game.HOME_CAMERA)

func keyboard() -> void:
	for pair in [[KEY_M,"menu"],[KEY_L,"map"],[KEY_N,"mail"],[KEY_I,"stock"],[KEY_F12,"options"],[KEY_F2,"saves/save"]]:
		key(pair[0])
		assert(keys()==[pair[1]],pair[1])
		await frame("key")
		game.hud.close_all()
	key(KEY_SPACE)
	assert(game.sites)
	key(KEY_SPACE)
	for n in [1,2,0]:
		key(KEY_C)
		assert(game.names==n)
		await frame("names%d"%n)
	game.set_speed(1)
	key(KEY_P)
	assert(game.speed==0)
	await frame("paused")
	press(place("pause"))
	assert(game.speed==1)
	game.set_speed(0)
	key(KEY_Q)
	assert(game.Lens.turn==1)
	key(KEY_Q,true)
	assert(game.Lens.turn==0)
	key(KEY_F10)
	await frame("hidden")
	assert(game.hidden_ui and not game.hud.hits)
	key(KEY_ESCAPE)
	assert(not game.hidden_ui)
	await frame("shown")

# While something must be settled the clock and all other input rest.
func halting() -> void:
	game.set_speed(1)
	game.hud.open("ask/exit_error")
	await frame("ask")
	var tick:int=game.sim.s.tick
	game._process(1.)
	assert(game.sim.s.tick==tick and game.hud.halted())
	for code in [KEY_ESCAPE,KEY_M,KEY_SPACE,KEY_F12]:key(code)
	press(game.hud.top().box.get_center()*game.hud.scale.x,MOUSE_BUTTON_RIGHT)
	assert(keys()==["ask/exit_error"] and not game.sites)
	press(place("close/ask/exit_error"))
	for i in 4:game._process(.2)
	assert(keys()==[] and game.sim.s.tick>tick)
	game.set_speed(0)

func fitting() -> void:
	# Whole screen pixels for the art wherever that changes the size of the
	# interface by less than a fifth.
	for pair in [[1.,1.,1.],[1.889,2.,2./1.889],[2.,2.,1.],[1.5,1.5,1.],[1.1,1.,1./1.1],[.7,.7,1.]]:
		game.hud.fit(Vector2(1440,900),pair[0])
		assert(is_equal_approx(game.hud.grain,pair[1]) and is_equal_approx(game.hud.scale.x,pair[2]),str(pair))
		assert((game.hud.size*game.hud.scale.x).distance_to(Vector2(1440,900))<2.)

func run() -> void:
	start()
	await ledge()
	await dragging()
	await ground()
	await gestures()
	await chart()
	await keyboard()
	await halting()
	fitting()
	print("PASS four buttons, movable windows, clicks, two-finger pan, wheel, map, keys and questions that stop the clock")
	await finish()
