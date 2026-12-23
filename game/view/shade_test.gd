extends "../tests/play_scene.gd"

const Shade:=preload("shade.gd")
const Pen:=preload("brush.gd")
const Life:=preload("life.gd")
const Lens:=preload("lens.gd")
const DAY:=Shade.Calendar.DAY

func run() -> void:
	course()
	solids()
	assert(Life.casts([0.,"tree"])==Pen.Frames.Casts.ALL and Life.casts([0.,"person"])==Pen.Frames.Casts.FOLK)
	assert(Life.casts([0.,"watch"])==Pen.Frames.Casts.NONE)
	await ground()
	print("PASS shadows west in the morning, north at noon, east in the evening, none at night")
	await finish()

# East is positive x and north positive y, whatever the view.
func course() -> void:
	for day in 16:
		var last:=Vector2.INF
		var shortest:=INF
		var noon:=0.
		for i in 1500:
			var t:=(day+Shade.RISE+i/1500.)*DAY
			var hour:=Shade.height(t)
			if hour.y<=.02:
				last=Vector2.INF
				continue
			var tip:=Shade.tip(t)
			assert(tip.y>0. and tip.length()<=Shade.LONGEST)
			# The sun moves on evenly: no jump at a new day or season.
			if last!=Vector2.INF:assert(tip.x>last.x and tip.distance_to(last)<.02,str([day,i,tip,last]))
			last=tip
			if tip.length()<shortest:
				shortest=tip.length()
				noon=float(i)/1500./Shade.DAYLIGHT
		assert(absf(noon-.5)<.03,"Shortest at noon")
		assert(Shade.tip((day+Shade.RISE+.08)*DAY).x<-1. and Shade.tip((day+1.+Shade.SET-.08)*DAY).x>1.)
	assert(Shade.tip((7.24)*DAY).y>Shade.tip((3.24)*DAY).y+.4,"Lower sun in winter")

# Every building that is drawn on walls has a solid under its picture.
func solids() -> void:
	var sockets=Pen.Measurements
	assert(Shade.Bodies.BODIES.size()==Pen.FACADES.size()*sockets.STRIDE)
	for face in Pen.FACADES.size():
		for id in sockets.STRIDE:
			var kind:String=Pen.TYPES[id]
			var index:int=face*sockets.STRIDE+id
			if kind in ["","site","sails","hull","rig","skylark"]:
				assert(not Shade.body(index,false,INF),kind)
				continue
			var mesh:=Shade.body(index,false,INF)
			assert(mesh,kind)
			var picture:Rect2=sockets.BOUNDS[index]
			var arrays:=mesh.surface_get_arrays(0)
			var top:=0.
			for i in arrays[Mesh.ARRAY_VERTEX].size():
				var at:Vector2=arrays[Mesh.ARRAY_VERTEX][i]
				var height:float=arrays[Mesh.ARRAY_TEX_UV][i].x
				top=maxf(top,height)
				# Seen from the front, the solid stays inside the picture.
				assert(picture.grow(5.).has_point(at-Vector2(0,height)),str([face,kind,at,height]))
			assert(top>.12*picture.size.y,str([face,kind,top,picture]))
			assert(Shade.body(index,false,8.).get_aabb().size.x>0. and Shade.body(index,true,INF)!=mesh)

func light(picture:Image,at:Vector2) -> float:
	var sum:=0.
	for y in range(-9,10):
		for x in range(-9,10):sum+=picture.get_pixelv(Vector2i(at)+Vector2i(x,y)).get_luminance()
	return sum/361.

# The same ground beside the Hall in the morning and in the evening.
func ground() -> void:
	start()
	var town=game.Sim.new()
	town.begin(144,"village",0)
	game.replace_game(town,game.HOME_CAMERA,game.DEFAULT_ZOOM)
	game.set_speed(0)
	game.hidden_ui=true
	var shade=game.world.shade
	town.s.tick=int(2.72*DAY*10.)
	await frame("night")
	assert(not shade.visible)
	for turn in 4:
		game.Lens.turn=turn
		town.s.tick=int(2.08*DAY*10.)
		await frame("morning%d"%turn)
		assert(shade.visible)
		var morning:Vector2=shade.reach
		var lit:=picture()
		town.s.tick=int(2.40*DAY*10.)
		await frame("evening%d"%turn)
		var evening:Vector2=shade.reach
		assert(Lens.to_map(morning).x<0. and Lens.to_map(evening).x>0.)
		if not lit:continue
		var later:=picture()
		# The deepest change on either side: darker in the morning to the
		# west, darker in the evening to the east.
		var west:=beside(town,morning).map(func(at):return light(lit,game.screen(at))/light(later,game.screen(at)))
		var east:=beside(town,evening).map(func(at):return light(later,game.screen(at))/light(lit,game.screen(at)))
		print(turn,"  darkest against the other time of day: west ",west.min()," east ",east.min())
		assert(west or east)
		if west:assert(west.min()<.85,str(turn))
		if east:assert(east.min()<.85,str(turn))
	game.Lens.turn=0

# Places in the shadow of the Hall that its picture does not hide.
func beside(town,reach:Vector2) -> Array:
	var side:int=Lens.side(town.s.sites[G.HOME].facing)
	return range(60,150,10).map(func(height):return reach*height).filter(func(at):
		return [Vector2(-12,-12),Vector2(12,-12),Vector2(-12,12),Vector2(12,12)].all(func(corner):
			return not Pen.hall_at(0,side,at+corner)))

func picture() -> Image:
	return null if DisplayServer.get_name()=="headless" else root.get_texture().get_image()
