extends "../tests/play_scene.gd"

const Cursor=preload("point_cursor.gd")
const Lens=Cursor.Lens

# Independent exhaustive search. Heights, sea points, clear meadows
# and vertical ties all participate before the interaction rules run.
func projections(s:Dictionary) -> void:
	var moved:=0
	var count:=0
	for turn in 4:
		Lens.turn=turn
		var pins:=PackedVector2Array()
		for n in G.COUNT:pins.append(Lens.ground(s,n))
		for i in 72:
			var start:=G.at((i*17)%19-9,(i*7)%21-10)
			var pos:=pins[start]+Vector2((i*23)%97-48,(i*17)%79-39)
			var best:=-1
			var distance:=INF
			for n in pins.size():
				var d:=pos.distance_squared_to(pins[n])
				if d<distance:
					best=n
					distance=d
			assert(Lens.nearest(s,pos)==best,str([turn,start,pos,best]))
			var flat:=Lens.unproject(Lens.flatten(s,pos))
			if best!=G.at(roundi(flat.x),roundi(flat.y)):moved+=1
			count+=1
		for i in 6:
			var step:int=G.FAN[i]
			var v:=Lens.pos(G.HOME+step)
			var opposite:=(i+3)%6
			assert(G.corner(i,turn).is_equal_approx(v+G.corner(opposite-1,turn)))
			assert(G.corner(i-1,turn).is_equal_approx(v+G.corner(opposite,turn)))
	assert(moved>0)
	Lens.turn=0
	# Halfway along an edge down the screen both points are equally near;
	# the lower address wins.
	assert(G.pick(G.pos(G.HOME+G.SIDE+1)*.5)==G.HOME)
	assert(G.pick(G.pos(G.HOME-G.SIDE-1)*.5)==G.HOME-G.SIDE-1)
	assert(Lens.nearest(s,Vector2.INF)==-1 and Lens.nearest(s,Vector2(20000,0))==-1)
	print("PASS %d independent nearest-point searches, %d corrected rounding errors and all shared edges"%[count,moved])

func run() -> void:
	start()
	var sim=game.sim
	sim.begin_free(144,"shore")
	var s:Dictionary=sim.s
	projections(s)
	var flag:int=sim.front(G.HOME)
	var before:=hash(s)
	# Under the Settlers II site rules pick the nearest building plot, the
	# nearest flag-only point and the nearest point that takes neither.
	var site:=-1
	var stone:=-1
	var closed:=-1
	var around:Array=G.near(G.HOME,7)
	around.sort_custom(func(a,b):return G.distance(a)<G.distance(b) or (G.distance(a)==G.distance(b) and a<b))
	for cell in around:
		var tip:=Cursor.hint(game,cell)
		if not tip or tip.has("icon"):continue
		if tip.get("blocked",false):
			if closed<0:closed=cell
		elif tip.get("ceiling",0)>0 and tip.flag:
			if site<0:site=cell
		elif tip.flag and stone<0:stone=cell
	assert(site>=0 and stone>=0 and closed>=0)
	var open:=Cursor.hint(game,site)
	assert(open.ceiling==sim.capacity(site) and open.ceiling>0 and open.flag)
	assert(not Cursor.hint(game,stone).ceiling and Cursor.hint(game,stone).flag)
	assert(Cursor.hint(game,closed).blocked)
	assert(Cursor.hint(game,flag).icon=="road")
	assert(not Cursor.hint(game,G.HOME))
	assert(not Cursor.hint(game,G.at(21,-12)))
	game.dragging=true
	assert(not Cursor.hint(game,site))
	game.dragging=false
	game.hidden_ui=true
	assert(not Cursor.hint(game,site))
	game.hidden_ui=false
	game.tool="remove"
	assert(Cursor.hint(game,G.HOME).blocked and not Cursor.hint(game,flag).blocked)
	game.tool="build"
	game.kind="well"
	for step in G.FAN:
		game.facing=step
		for cell in [site,stone,flag,G.HOME]:
			assert(Cursor.hint(game,cell).blocked==(sim.can_build(cell,game.kind,game.auto_road,step)!=""))
	game.reset_tools()
	game.origin_flag=flag
	game.tool="scout"
	assert(Cursor.hint(game,G.at(21,-12))=={"neutral":true})
	assert(Cursor.hint(game,flag).blocked and not Cursor.hint(game,site).blocked)
	game.tool="marker"
	assert(Cursor.hint(game,flag).blocked)
	for cell in sim.open_land:
		assert(Cursor.hint(game,cell).blocked==(sim.flag_issue(cell)!=""))
	game.tool="road"
	assert(Cursor.hint(game,site).blocked and not Cursor.hint(game,flag).blocked)
	assert(game.pick(game.screen(Lens.pos(G.HOME)))==flag)
	assert(game.road_click(flag)=="")
	assert(Cursor.hint(game,flag).blocked)
	var route:Array=game.extend_road(G.at(-4,1))
	assert(route.size()>=3 and not Cursor.hint(game,route.back()).blocked)
	for n in range(1,route.size()):assert(G.adjacent(route[n-1],route[n]))
	game.reset_tools()
	assert(hash(s)==before)
	for turn in 4:
		for candidate in sim.open_land:
			if Lens.pos(candidate).y>80 and sim.can_build(candidate,"well",false)=="":
				site=candidate
				open=Cursor.hint(game,site)
				break
		for zoom in [.87,1.45,2.4]:
			game.center=Lens.pos(site)
			game.magnification=zoom
			await frame("zoom%d-%d"%[turn,int(zoom*100)])
			var point:Vector2=game.screen(Lens.pos(site),Vector2(-12,8))
			assert(game.pick(point)==site,str([turn,zoom,site,point,game.pick(point)]))
			assert(game.pick(game.screen(Lens.pos(flag),Vector2(9,-21)))==flag)
			click(point)
			assert(game.chosen_plot==site and game.modal=="site" and game.site_actions.ceiling==open.ceiling)
			assert(not Cursor.hint(game,site))
			game.cancel()
			game.reset_tools()
		game.turn_view(1)
	assert(hash(s)==before)
	assert(sim.lay_road(route)=="")
	var split:int=route[2]
	var tip:=Cursor.hint(game,split)
	assert(tip.flag and tip.icon=="road")
	game.world_click(split,false)
	await frame("split")
	assert(game.modal=="site" and game.chosen_plot==split)
	hit("plotflag")
	assert(s.markers.has(split) and Cursor.hint(game,split).icon=="road")
	print("PASS site, flag-only, occupied, hidden, existing flag, road draft and split with twelve rotated and zoomed clicks")
	await finish()
