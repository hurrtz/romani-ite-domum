extends "../tests/play_scene.gd"

const Activity = preload("activity.gd")
const Chart = preload("../interface/cartography.gd")
const Shores = G.Shores

func water(town, cell: int, shape: PackedVector4Array, small: bool) -> void:
	var lane:=Activity.channel(town,cell,small)
	var half:=26 if small else 55
	var size:int=town.s.options["size"]
	var number:int=town.s.seed
	# An edge is 64 pixels on every bearing now, up to 71.6 before.
	assert(lane[1].length()>18,str([number,G.offset(cell),small,lane]))
	var at_sea:=false
	for k in 13:
		var u:=k/12.0
		var point:=G.pos(cell).lerp(lane[0],u)
		var below:=G.elevation(G.unproject(point),number,size,shape)
		if at_sea:assert(below<.0,str([number,cell,u,lane]))
		if below<-.05:at_sea=true
		var sailing:=lane[0]+lane[1]*u
		for dx in [-half,0,half]:
			var depth:=G.elevation(G.unproject(sailing+Vector2(dx,0)),number,size,shape)
			assert(depth<-.08,str([number,cell,u,lane,depth]))

func rim(cell:int) -> bool:
	for step in G.FAN:
		var p:=G.offset(cell+step)
		if absf(p.x)>=G.CENTER or absf(p.y)>=G.CENTER:return true
	return false

func run() -> void:
	start()
	game.center=Chart.CENTER
	game.magnification=.52
	var town=game.sim
	var atlas=game.hud.coast
	var land=game.world.surface
	var last:Image
	var checked:=0
	var settings:Dictionary=town.Options.STANDARD.duplicate()
	for r in [1,2,3,4,0]:
		town.Options.choose_coast(settings,r)
		town.begin(144,"village",r%4,settings)
		var shape:=Shores.profile(144,settings)
		await frame("coast%d"%r)
		assert(atlas.current_region==r and atlas.terrain!=last)
		assert(land.get_shader_parameter("part_count")==shape.size())
		for j in shape.size():
			assert(land.get_shader_parameter("profile")[j]==shape[j])
		last=atlas.terrain
		game.act("chart")
		await frame("chart%d"%r)
		game.act("close")
		for cell in town.s.land:
			assert(game.hud.map_rect.has_point(Chart.pos(game.hud.map_rect,cell)))
	for r in range(1,Shores.NAMES.size()):
		settings.landscape=r
		for n in 3:
			settings["size"]=n
			var number:int=[960,1145,690150][n]
			town.begin(number,"village",r%4,settings)
			var shape:=Shores.profile(number,settings)
			for cell in town.s.land:
				# A harbour stands on dry ground beside a shore point. The
				# ring of shore points (land by one dry triangle) only takes
				# flags. Skip plots on the rim of the address space, whose
				# missing neighbours are not sea (reported separately).
				if town.s.land[cell]!="" or not town.Lots.seaside(town.s,cell) or rim(cell):continue
				for small in [true,false]:
					water(town,cell,shape,small)
					checked+=1
	print("PASS chart, shader profile and %d harbours with clear water for both types of vessel"%checked)
	await finish()
