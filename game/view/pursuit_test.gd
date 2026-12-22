extends "../tests/play_scene.gd"

const Tracker = preload("tracker.gd")
const Hunt = Tracker.Hunt
const Work = preload("../audio/work.gd")
const Modest = preload("../tests/modest.gd")

# The legal plot nearest the hall, ties by map address.
func plot_for(town,kind:String) -> int:
	var cells:Array=town.territory.keys()
	cells.sort_custom(func(a,b):return [G.hops(a,G.HOME),a]<[G.hops(b,G.HOME),b])
	for cell in cells:
		if town.can_build(cell,kind)=="":return cell
	return -1

func run() -> void:
	start()
	var seen := {}
	var checked:=0
	var flights:=0
	var blocked := false
	var hut:=G.at(-2,2)
	for culture in range(4):
		var town=game.Sim.new()
		town.begin([144,7,172,927][culture],"village",culture)
		Modest.shrink(town)
		# Each island has its own first legal hunter plot.
		hut=plot_for(town,"hunter")
		assert(town.build(hut,"hunter")=="")
		game.replace_game(town,Vector2.ZERO,1.3)
		game.set_speed(0)
		var b: Dictionary=town.s.sites[hut]
		var photos:={}
		var last:=Vector2.INF
		var calls:=[]
		for i in 1500:
			var before:float=b.progress
			town.advance()
			if not b.has("hunt"):
				if b.output:
					break
				continue
			if game.selected<0:
				game.act("inspect/"+str(hut))
				game.act("watch")
			var sound:=Work.work(town,hut,before)
			if sound:calls.append(sound)
			var shot:=Tracker.job(town,hut,0)
			var n:int=shot.phase
			if sound=="bow":
				assert(Work.source_point(town,hut,sound)==shot.point+Vector2(13*shot.side,-21))
			if shot.flight>=Hunt.DRAW and shot.flight<Hunt.CHASE:
				# Lattice positions are irrational now; allow float rounding.
				assert(shot.pos.is_equal_approx(shot.point) and shot.frame>=Tracker.HANDS.DRAW)
				if shot.flight<Hunt.RELEASE:
					assert(shot.frame<Tracker.HANDS.DRAW+Tracker.HANDS.RELEASE)
					assert(town.status(hut)=="Drawing the bow")
				else:
					assert(shot.frame>=Tracker.HANDS.DRAW+Tracker.HANDS.RELEASE)
					assert(town.status(hut)=="Releasing the arrow")
				checked+=1
			if shot.flight>=Hunt.RELEASE and shot.flight<Hunt.HIDDEN:
				var pos:=Tracker.arrow(shot.point,shot.cover,shot.side,shot.flight)
				# The arrow crosses the four points to the animal in 16 GF.
				var span:float=shot.point.distance_to(shot.cover)/((Hunt.HIDDEN-Hunt.RELEASE)/(town.STEP*town.rate("hunter")))/6.
				for k in 6:
					var alpha:=k/6.
					var after:=Tracker.job(town,hut,alpha)
					var tip:=Tracker.arrow(after.point,after.cover,after.side,after.flight)
					assert(tip.distance_to(pos)<span*1.6+2.2)
					pos=tip
					flights+=1
			if n==Hunt.Phase.TRACK and shot.flight>=-.23 and not photos.has("nock"):
				photos.nock=true
				game.center=shot.pos+Vector2(39,-24)
				await frame("nock%d"%culture)
			if n==Hunt.Phase.PURSUIT and shot.flight>=.36 and not photos.has("arrow"):
				photos.arrow=true
				assert(Tracker.arrow(shot.point,shot.cover,shot.side,Hunt.RELEASE).is_equal_approx(shot.point+Vector2(17*shot.side,-21)*Tracker.Pen.Frames.SMALL))
				assert(Tracker.arrow(shot.point,shot.cover,shot.side,Hunt.HIDDEN).is_equal_approx(shot.cover-Vector2(0,8)))
				game.center=shot.pos+Vector2(39,-24)
				await frame("release%d"%culture)
				game.reset_tools()
				game.hidden_ui=true
				await frame("shot%d"%culture)
				await restore_shot("shot%d"%culture,"flight%d"%culture)
				assert(Tracker.job(game.sim,hut,0.)==shot)
				game.replace_game(town,game.center,3.2)
				game.set_speed(0)
				game.hidden_ui=false
				game.act("inspect/"+str(hut))
				game.act("watch")
			seen[shot.kind]=true
			if n>Hunt.Phase.WRAP:
				assert(shot.animal.is_empty() and b.output==0)
			elif shot.flight>=0:
				# Shot: the animal lies where it stood until gutted.
				assert(shot.animal.get("dead",false))
			if last!=Vector2.INF:
				# One flat edge in 20 GF: at most 64 px in 10/3 ticks.
				assert(shot.pos.distance_to(last)<G.EDGE/G.EDGE_TICKS*town.rate("hunter")+2.,str([last,shot.pos,n]))
			last=shot.pos
			var moment:float=[.7,.32,.49,.5,.5,.64][n]
			var key:=str(n)
			if n==Hunt.Phase.PURSUIT and shot.fraction>.71:key="run"
			if n==Hunt.Phase.TRACK and shot.fraction>.78:key="look"
			if photos.has(key) or shot.fraction<moment:continue
			photos[key]=true
			b.paused=true
			var held:=Tracker.job(town,hut,.8)
			assert(held==shot,str(held.keys().filter(func(k):return held[k]!=shot.get(k)).map(func(k):return [k,held[k],shot[k]])))
			b.paused=false
			await frame("trail%d-%s"%[culture,key])
			assert(game.center.is_equal_approx(shot.pos+Vector2(39,-24)))
			assert(game.world.life.field_mask==game.world.weather.field_mask)
			if game.world.life.field_mask.has_point(G.pos(hut)):
				blocked=true
			if n==Hunt.Phase.PURSUIT and key=="run":
				game.hidden_ui=true
				game.close_up=false
				await frame("approach%d"%culture)
				assert(Tracker.job(town,hut,0)==shot)
				game.hidden_ui=false
				game.close_up=true
		assert(b.output>0 and photos.size()==Hunt.LABELS.size()+4,str([b.output,photos.keys()]))
		assert(calls==["leaves","bow","cloth"],str(calls))
		# A later delivery can change which animal is in range on opening
		# day. Follow consecutive actual hunts, including a trail behind the
		# hut that may only cross the facade between two key poses.
		var returning := false
		for tick in 4800:
			town.advance()
			if not b.has("hunt"):
				continue
			var shot := Tracker.job(town,hut,0)
			if shot.phase==Hunt.Phase.TRACK and not seen.has(shot.kind):
				await frame("tracks%d"%culture)
				assert(not shot.animal.is_empty() and game.center.is_equal_approx(shot.pos+Vector2(39,-24)))
				seen[shot.kind]=true
			var gap: Vector2 = G.pos(hut)-shot.pos
			if not blocked and absf(gap.x)<80 and gap.y>10 and gap.y<65:
				await frame("behind%d"%culture)
				assert(game.world.life.field_mask==game.world.weather.field_mask)
				assert(game.world.life.field_mask.has_point(G.pos(hut)))
				blocked=true
			if shot.phase==Hunt.Phase.HOME and ((seen.size()==3 and blocked) or tick>3900):
				returning=true
				break
		assert(returning)
		game.reset_tools()
		game.hidden_ui=true
		game.center=Tracker.job(town,hut,0).pos
		await frame("haul%d"%culture)
		await restore_shot("haul%d"%culture,"reload%d"%culture)
	assert(seen.size()==3, str(seen))
	assert(blocked, "The camera never had to fade the hunter's own hut")
	# RttR looses the arrow in 16 GF: two or three ticks of flight a hunt.
	assert(checked>=36 and flights>=48,str([checked,flights]))
	print("PASS six hunting phases, ",checked," bow poses and ",flights," arrow positions, mid-flight and return replay with ",seen)
	await finish()
