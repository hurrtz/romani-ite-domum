extends "../tests/play_scene.gd"

const Pen = preload("brush.gd")
const Lamps = Pen.LAMPLIGHT
const Anchors = Pen.Measurements

func aperture_test() -> void:
	var visible := Image.new()
	assert(visible.load_png_from_buffer(FileAccess.get_file_as_bytes(Lamps.TEXTURES[0]))==OK)
	var seen := {}
	var count := 0
	for slot in Anchors.LAMPS:
		var frame: int = Anchors.LAMPS[slot]
		assert(not seen.has(frame))
		seen[frame]=true
		var culture := floori(float(slot)/Anchors.STRIDE)
		var id: int = slot%Anchors.STRIDE
		var mask := Pen.Frames.bounds(Lamps,frame)
		var house := Pen.Frames.bounds(Pen.FACADES[culture],id)
		assert(house.encloses(mask))
		var pos := Pen.Frames.origin(Lamps,frame)
		for p in Anchors.WINDOWS.get(slot,[]):
			var anchor: Vector2 = p*Lamps.DENSITY+Lamps.PIVOT
			assert(mask.has_point(anchor))
			var px := Vector2i(pos+anchor-mask.position)
			assert(visible.get_pixelv(px).a>.5)
			count+=1
	for slot in Anchors.WINDOWS:
		assert(Anchors.LAMPS.has(slot))
	for culture in Pen.HOUSES.size():
		for kind in ["hall","house","lodge","fort","outpost","mine","kiln"]:
			assert(Anchors.LAMPS.has(Pen.key(culture,kind)),str([culture,kind]))
	for kind in Anchors.DISTRICT+["terrace","lodge","forester","house","quarry","farm","saw","pier","mill","oven","fold","loom","wharf","light","yard","well"]:
		for n in Pen.FACADES.size():
			var site:=Pen.key(n,kind)
			assert(Anchors.LAMPS.has(site) and Anchors.WINDOWS.has(site),str([n,kind]))
			var sheet=Pen.FACADES[n]
			var id:=Pen.TYPES.find(kind)
			assert(Pen.Frames.origin(sheet,id)!=Pen.Frames.origin(sheet,id+Anchors.STRIDE),str([kind,n]))
	for n in Pen.HOUSES.size():
		for side in G.STEPS:
			var site:=Pen.key(Pen.profile(n,side),"light")
			var axis:=Pen.direction(n,"light",side)
			var lens:=Pen.beacon(n,side)
			var distance:=INF
			for offset in Anchors.WINDOWS[site]:
				distance=minf(distance,lens.distance_to(offset*axis))
			assert(distance<1 and lens.y< -62 and (lens.x<0)==(absi(side)==1),str([site,side,distance,lens]))
	assert(count>=300 and seen.size()==Lamps.PER_BANK)

func run() -> void:
	aperture_test()
	start()
	for culture in 4:
		var town=game.Sim.new()
		town.begin(144,"village",culture)
		var hut:=G.at(-3,0)
		game.replace_game(town,G.pos(hut)+Vector2(12,-35),3.2)
		game.set_speed(0)
		game.hidden_ui=true
		for i in 1150:
			town.advance()
			if i==10 or i==868:
				await frame("day%d-%d"%[culture,i])
				var light: float = game.world.life.night
				assert(light==game.world.weather.night)
				assert(light==0 if i==10 else light>0 and light<1)
		await frame("lit%d"%culture)
		assert(game.world.life.night==1 and game.world.weather.night==1)
		await restore_shot("lit%d"%culture,"restored%d"%culture)
	print("PASS visible panes on %d elevations, day and night with a porter in front, identical on reload"%Lamps.PER_BANK)
	await finish()
