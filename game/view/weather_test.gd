extends "../tests/play_scene.gd"

const Weather = preload("weather.gd")
const Breeze = preload("breeze.gd")
const Litter = preload("litter.gd")
const Haze = preload("haze.gd")
const Calendar = Weather.Calendar
const ISLAND := 144

func run() -> void:
	schedule()
	wind()
	await scenes()
	await finish()

# The weather is read off the clock: showers that swell and fade, ground
# that dries slowly, fog that is gone by the middle of the morning.
func schedule() -> void:
	var town=preload("../island.gd").Sim.new()
	town.begin(ISLAND,"village")
	var last:=[0.,0.,0.]
	var foggy:=[0,0,0,0]
	var mornings:=[0,0,0,0]
	var light:=1.
	var heavy:=0.
	var heard:=[0,0]
	for i in 32*1500:
		var t:=i*.1
		town.s.tick=i
		var now:=Calendar.cycle(ISLAND,t)
		var number:=int(now.x)
		var rain:=Calendar.falling(now.y)
		var wet:=Weather.wetness(ISLAND,t)
		var fog:=Weather.morning_fog(ISLAND,t)
		assert(is_equal_approx(Calendar.rainfall(ISLAND,t),0. if Calendar.frozen(ISLAND,number) else rain*Calendar.abundance(ISLAND,number)))
		if rain>.2:assert(town.raining(),"It falls when the town says so")
		for pair in [[rain,last[0]],[wet,last[1]],[fog,last[2]]]:
			assert(pair[0]>=0. and pair[0]<=1. and absf(pair[0]-pair[1])<.06,str([t,pair]))
		last=[rain,wet,fog]
		if i%10==0:
			var snow:=int(Calendar.frozen(ISLAND,number))
			if town.raining():heard[snow]+=int(Weather.pouring(town))+(1000 if snow else 0)
			else:assert(not Weather.pouring(town))
		if rain>.99:
			var plenty:=Calendar.abundance(ISLAND,number)
			light=minf(light,plenty)
			heavy=maxf(heavy,plenty)
			assert(plenty>=.55 and plenty<=1.)
			assert(Calendar.frozen(ISLAND,number) or wet>.3)
		if Calendar.frozen(ISLAND,number) and now.y>Calendar.STARTS:
			assert(not wet and Calendar.season_at(t-22.)==3)
		if now.y>40. and now.y<Calendar.STARTS:assert(not wet)
		var phase:=fposmod(t/Calendar.DAY,1.)
		if phase>.11 and phase<.80 or t<100.:assert(not fog,str(t))
		if i%1500==0 and i:
			var season:=town.season()
			mornings[season]+=1
			foggy[season]+=int(fog>.3)
	assert(heard[0]>50 and heard[1]>=1000 and heard[1]%1000==0,"Rain is heard, snow is not")
	assert(Weather.fireflies(1)>Weather.fireflies(0) and not Weather.fireflies(2) and not Weather.fireflies(3))
	assert(heavy-light>.2,str([light,heavy]))
	assert(foggy[2]>foggy[1] and foggy[2]*2>mornings[2],str(foggy))
	print("showers from %.2f to 1 of the heaviest %.2f; foggy mornings per season %s of %s"%[light,heavy,foggy,mornings])

# One wind: what the shaders are told is what bends the trees, and it
# turns with the view.
func wind() -> void:
	var material:=ShaderMaterial.new()
	material.shader=preload("showers.gdshader")
	var area:=Rect2(-450,-280,900,560)
	var calm:=0
	for turn in 4:
		Breeze.Lens.turn=turn
		assert((Breeze.heading().x>0.)==(turn in [0,3]))
		for i in 1200:
			var t:=i*.5
			Breeze.tell(material,ISLAND,t)
			var forces:Vector4=material.get_shader_parameter("forces")
			var since:float=material.get_shader_parameter("since")
			assert(since>=Breeze.EVERY and since<2.*Breeze.EVERY)
			var stirred:=Litter.stirred(ISLAND,area,t)
			calm+=int(not stirred)
			for p in [Vector2.ZERO,area.position,area.end,Vector2(300,-200)]:
				var force:=Breeze.force(ISLAND,p,t)
				var clock:float=since-Breeze.Lens.to_map(p).dot(Breeze.TOWARDS)/Breeze.SPEED
				var n:=floori(clock/Breeze.EVERY)
				var age:=clock-n*Breeze.EVERY
				var told:=forces[n]*pow(sin(PI*age/Breeze.LASTS),2.) if age<Breeze.LASTS else 0.
				assert(absf(told-force)<.0001,str([turn,t,p,told,force]))
				assert(stirred or not force,str([turn,t,p]))
				var lean:=Breeze.lean(ISLAND,p,t,7,1)
				assert(not lean or force and signf(lean)==signf(Breeze.heading().x))
	Breeze.Lens.turn=0
	assert(calm>4800*.5,"Quiet between gusts")

func find(test:Callable,from:=1300.) -> int:
	for i in range(int(from*10),int(from*10)+250000,3):
		if test.call(i*.1):return i
	assert(false,"No such weather")
	return 0

func picture() -> Image:
	return null if album=="" or DisplayServer.get_name()=="headless" else root.get_texture().get_image()

func scenes() -> void:
	start()
	var town=game.Sim.new()
	town.begin(ISLAND,"village")
	var fields:Image=Haze.survey(town.s).get_image()
	var top:int=town.s.land.keys()[0]
	for cell in town.s.land:
		if town.s.rise[cell]>town.s.rise[top]:top=cell
	var most:=0.
	for cell in town.s.land:
		var at:=Vector2i(cell%G.SIDE,floori(cell/float(G.SIDE)))
		if not town.s.land.has(cell+1):most=maxf(most,fields.get_pixelv(at).r)
	assert(most>.6 and fields.get_pixel(top%G.SIDE,floori(top/float(G.SIDE))).r<.35,"Fog at the shore, none on the summit")
	var day:=func(t):return fposmod(t/Calendar.DAY,1.)>.12 and fposmod(t/Calendar.DAY,1.)<.3
	var moments:={
		"rain":find(func(t):return day.call(t) and Calendar.season_at(t)<3 and Calendar.falling(Calendar.cycle(ISLAND,t).y)==1.),
		"snow":find(func(t):return day.call(t) and Calendar.season_at(t)==3 and Calendar.season_at(t-30.)==3 and Calendar.falling(Calendar.cycle(ISLAND,t).y)==1.),
		"gust":find(func(t):return day.call(t) and Calendar.season_at(t)==2 and not Weather.wetness(ISLAND,t) and Calendar.cycle(ISLAND,t).y<95. and Breeze.force(ISLAND,Vector2.ZERO,t)>.7),
		"fog":find(func(t):return Weather.morning_fog(ISLAND,t)>.7 and not Calendar.falling(Calendar.cycle(ISLAND,t).y)),
		"quiet":find(func(t):return day.call(t) and not Calendar.falling(Calendar.cycle(ISLAND,t).y) and not Litter.stirred(ISLAND,Rect2(-1500,-900,3000,1800),t))}
	for name in moments:
		town.s.tick=moments[name]
		town.reindex()
		for turn in 4:
			for zoom in [.52,1.6,3.2]:
				game.replace_game(town,Vector2.ZERO,zoom,turn)
				game.set_speed(0)
				game.hidden_ui=true
				var before:=hash(town.s)
				await process_frame
				await process_frame
				assert(hash(town.s)==before,"Weather changes nothing in the town")
				var sky=game.world.weather
				assert(sky.showers.visible==(name in ["rain","snow"]))
				assert(not sky.showers.visible or sky.snowing==(name=="snow"))
				assert((sky.wet>0.)==(name=="rain") or name in ["fog","quiet"],str([name,sky.wet,town.s.tick]))
				assert(game.world.haze.visible==(name=="fog") and game.world.haze.above.visible==(name=="fog"))
				assert(name!="gust" or sky.litter.visible)
				assert(name!="quiet" or zoom<1. or not sky.litter.visible)
				if sky.showers.visible:
					var tiles:Rect2i=sky.showers.covered
					var room:=Rect2(Vector2(tiles.position)*sky.Showers.TILE,Vector2(tiles.size)*sky.Showers.TILE)
					assert(room.encloses(sky.area) and tiles.get_area()<=sky.Showers.MOST)
				assert(sky.litter.dust.visible==sky.litter.visible and sky.litter.dust.get_parent()==game.world)
				if sky.litter.visible:assert(sky.litter.covered.get_area()<=Litter.MOST)
		if name in ["rain","gust","fog","snow"]:
			game.replace_game(town,Vector2.ZERO,2.,0)
			game.set_speed(0)
			game.hidden_ui=true
			await frame(name+"-still")
			await anchored(name)
			town=game.sim
			game.replace_game(town,Vector2.ZERO,2.,0)
			game.set_speed(0)
			game.hidden_ui=true
			await frame(name+"-saved")
			await restore_shot(name+"-saved",name+"-restored")
			town=game.sim
	print("PASS rain, snow, gusts and fog from the clock alone, one wind in four bearings, on the ground while the view moves, the same after loading")

# Move the paused view by whole dots: everything in the air moves with
# the island.
func anchored(name:String) -> void:
	var before:=picture()
	game.center+=Vector2(60,35)
	await frame(name+"-moved")
	var after:=picture()
	if not before:return
	var step:=Vector2i(120,70)
	var other:=0
	var count:=0
	for y in range(200,700,3):
		for x in range(200,1100,3):
			count+=1
			var a:=before.get_pixel(x+step.x,y+step.y)
			var b:=after.get_pixel(x,y)
			if absf(a.r-b.r)+absf(a.g-b.g)+absf(a.b-b.b)>.02:other+=1
	print("%s: %.2f %% of the dots differ after moving the view"%[name,100.*other/count])
	assert(other<count*.01,name)
