extends Node2D

const Lens=preload("lens.gd")

const Surface=preload("surface.gd")
const Relief=Surface.Relief
const G = preload("../core/grid.gd")
const Life = preload("life.gd")
const Trails = preload("../core/trails.gd")
const Book = preload("../core/catalog.gd")
const Pen = preload("brush.gd")
const SiteMark=preload("site_mark.gd")
var game
var checked := []
var permitted := {}
var flag_only := {}
var seams := {}
var unseen_key := []
var unseen := {}
var last_route:=[]
var proposal:={}
var freight_lines:={}
var freight_version:=Vector2i(-1,-1)

func pin_at(cell:int) -> Vector2:
	return Lens.ground(game.shown().s,cell)

func edge(cell:int,index:int) -> PackedVector2Array:
	var p:=Lens.pos(cell)
	return Surface.segment(game.shown().s,p+G.corner(index-1,Lens.turn),p+G.corner(index,Lens.turn))

# White delivery strokes have no arrowheads. A pair of opposing trips
# covers the same ground twice, just like two parcels heading one way.
static func delivery_counts(freight:Dictionary) -> Dictionary:
	var counts:={}
	for p in freight.values():
		if p.good=="":continue
		for j in range(p.cursor+1,p.path.size()):
			var a:int=p.path[j-1]
			var b:int=p.path[j]
			var link:=Vector2i(mini(a,b),maxi(a,b))
			counts[link]=counts.get(link,0)+1
	return counts

# One translucent stroke leaves (1 - alpha) of the background visible.
static func delivery_color(loads:int) -> Color:
	const INK:=Color("fff0a790")
	return Color(INK,1.-pow(1.-INK.a,loads))

# Keep the bends of each street until the terrain or road network changes.
func freight_line(sim,first:int,last:int) -> PackedVector2Array:
	var version:=Vector2i(game.world.ground.version,sim.revision)
	if freight_version!=version:
		freight_version=version
		freight_lines.clear()
	var key:=Vector2i(first,last)
	if not freight_lines.has(key):
		freight_lines[key]=Surface.segment(sim.s,Lens.pos(first),Lens.pos(last))
	return freight_lines[key]

func walks(sim, cell: int) -> Dictionary:
	return sim.woodland_walks(cell)

func tracks(sim, cell: int) -> Array:
	var paths := walks(sim,cell)
	var result := []
	for a in sim.s.wildlife:
		if sim.sees(a.cell) and paths.has(a.cell) and not a.has("hunter") and not a.has("return_at") and sim.Wildlife.clear(sim.s,a.cell):
			result.append(a)
	return result

func game_trails(sim, cell: int) -> void:
	var range_color := Color("79deda99")
	var paths := walks(sim,cell)
	for n in paths:
		for i in G.FAN.size():
			var side:int=G.FAN[i]
			if n+side!=cell and not paths.has(n+side):
				draw_polyline(edge(n,i),range_color,1.3)
	for a in tracks(sim,cell):
		var spot: Vector2 = Life.Fauna.motion(a,sim.s.tick+game.world.life.fraction).pos
		spot=Lens.lift(sim.s,spot)
		draw_arc(spot,21,0,TAU,25,Color("82ffbe"),1.8,true)
		var pin := spot+Vector2(0,-53)
		draw_circle(pin,13,Color("122f37eb"))
		Pen.icon(self,"tracks",pin,20)

func nursery(sim, hut: int, cell: int) -> void:
	var paths := walks(sim,hut)
	outline(hut,Color("ffe16d"),2.6)
	var hint := Color("ff835c")
	for n in paths:
		if sim.Forester.can_order(sim,hut,n,paths).is_empty():
			var p := pin_at(n)
			draw_circle(p,6,Color("132e2ab2"))
			draw_circle(p,4,Color("99ee95"))
			if n==cell:
				hint = Color("99ee95")
				trace(paths[n])
		if sim.s.plots.has(n) and sim.s.plots[n]==hut:
			outline(n,Color("ffd35a"),1.8,true)
			if n==cell:
				hint = Color("ffd35a")
		if sim.s.stumps.has(n):
			draw_arc(pin_at(n),16,0,TAU,20,Color("f6ae66"),2)
	if cell>=0:
		outline(cell,hint,2.4,true)

func plots(sim, kind: String, automatic: bool, side := 0) -> Dictionary:
	# Only re-run the route searches when the board or an unlock changes.
	var key := [sim,sim.revision,kind,automatic,side,sim.s.orders >= 3,sim.s.ribbon,sim.s.has("launch_tick")]
	if checked != key:
		permitted = {}
		flag_only = {}
		seams = {}
		for cell in sim.open_land:
			if not kind and sim.veins.has(cell) and sim.capacity(cell):
				seams[cell]=true
				continue
			if sim.site_issue(cell,kind if kind else "well",automatic,side) == "":
				permitted[cell] = sim.capacity(cell)
			elif not kind and not sim.s.roads.has(cell) and not sim.flag_issue(cell):
				flag_only[cell] = 0
		checked = key
	var free:=permitted.duplicate()
	for path in sim.field_trips().values():
		for n in path:free.erase(n)
	return free

# The badges to draw: every plot that can take the building, except
# those out of sight behind a building.
func marks(sim, kind: String, automatic: bool, side := 0) -> Dictionary:
	var shown:=plots(sim,kind,automatic,side)
	shown.merge(flag_only)
	var key:=[checked,game.world.ground.version]
	if unseen_key!=key:
		unseen.clear()
		for cell in permitted:
			if covered(sim,cell):unseen[cell]=true
		for cell in flag_only:
			if covered(sim,cell):unseen[cell]=true
		unseen_key=key
	for cell in unseen:shown.erase(cell)
	return shown

# A badge marks ground the player can see. Where the picture of a
# building in front covers the plot, the mark would seem to stand on
# its roof. Pictures reach at most three plots up the screen. Pass the
# pointer to ask about one spot of the plot instead of its centre.
func covered(sim,cell:int,point:=Vector2.INF) -> bool:
	if point==Vector2.INF:point=pin_at(cell)
	var here:=Lens.pos(cell)
	for y in range(-4,5):
		for x in range(-4,5):
			var front:int=cell+x+y*G.SIDE
			if front==cell or G.distance(front,cell)>4.5 or Lens.pos(front).y<=here.y:continue
			if sim.s.sites.has(front) and Pen.covers(sim.s,front,point-pin_at(front)):return true
	return false

func mark_position(sim,cell:int) -> Vector2:
	var mine:bool=game.kind in sim.Geology.MINES
	return pin_at(cell)+(Vector2(24,7) if mine and sim.veins.has(cell) else Vector2.ZERO)

# At chart zoom the peak of a floating marker can reach beyond the
# plot boundary. Search only the plots near the pointer.
func mark_at(sim,pos:Vector2) -> int:
	var under:=Lens.nearest(sim.s,pos)
	if under<0:return -1
	var candidates:=marks(sim,game.kind,game.auto_road,game.facing)
	for cell in [under]+G.FAN.map(func(d):return under+d)+G.RING.map(func(d):return under+d):
		if candidates.has(cell) and SiteMark.rect(mark_position(sim,cell),candidates[cell],game.magnification).has_point(pos):
			return cell
	return -1

func outline(cell: int, color: Color, thickness := 1.0, fill := false) -> void:
	if cell < 0:
		return
	var ring:=PackedVector2Array()
	for i in G.FAN.size():
		var side:=edge(cell,i)
		side.remove_at(side.size()-1)
		ring.append_array(side)
	if fill:draw_colored_polygon(ring,Color(color,.20))
	ring.append(ring[0])
	draw_polyline(ring,color,thickness,true)

# A geologist's sign (RttR nodeObjs/noSign.cpp): a post with the ore's
# colour, a small, middle or large plate by amount, or a bare post.
func signpost(sim,cell:int,sign:Dictionary) -> void:
	if not sim.sees(cell) or sim.s.sites.has(cell) or sim.s.roads.has(cell):return
	var p:=pin_at(cell)
	var zoom:float=game.magnification
	draw_set_transform(p.round(),0.,Vector2.ONE*clampf(zoom,.89,1.32)/zoom)
	draw_line(Vector2(1,1),Vector2(1,-17),Color("2a1d22"),4.)
	draw_line(Vector2.ZERO,Vector2(0,-18),Color("b98250"),2.)
	if sign.ore:
		var gem:="malachite" if sign.ore=="copperpit" else "ore"
		var tone:=Color("8de2c4") if gem=="malachite" else Color("f6ae75")
		var grade:int=mini(sign.units/3,2)
		var half:=8+3*grade
		var box:=Rect2(-half,-18-2*half,2*half,2*half)
		draw_rect(box,Color("19282c"))
		draw_rect(box.grow(-1),tone,false,1.)
		Pen.icon(self,gem,box.get_center(),2.*half-4)
	else:
		draw_line(Vector2(-6,-16),Vector2(6,-16),Color("e8d6b0"),2.)
	draw_set_transform(Vector2.ZERO)

# While a mine is being placed, every free mountain point is marked.
func mountain(sim,cell:int) -> void:
	if not sim.sees(cell) or sim.s.land[cell]!="" or sim.s.sites.has(cell) or sim.s.roads.has(cell):return
	var p:=pin_at(cell)
	var base:=PackedVector2Array([p+Vector2(-19,0),p+Vector2(0,-11),p+Vector2(19,0),p+Vector2(0,11),p+Vector2(-19,0)])
	draw_colored_polygon(base,Color("282337cd"))
	draw_polyline(base,Color("ffe7ba"),1.5,true)
	for j in [-1,0,1]:
		var at:=p+Vector2(j*7,0)
		draw_line(at+Vector2(-2,4),at+Vector2(2,-4),Color("ffd086"),2.6)

func _draw() -> void:
	if not game or game.hidden_ui:
		return
	var sim = game.shown()
	var cell: int = game.hover
	if game.traffic:
		for r in sim.s.roads:
			var pressure := clampf(sim.s.traffic.get(r, 0.0) / 8.0, 0, 1)
			var tone := Color("56e0bc").lerp(Color("ff743b"), pressure)
			draw_circle(pin_at(r), 7.0 + pressure * 6.0, Color(tone, 0.88))
		var counts:=delivery_counts(sim.s.freight)
		for link:Vector2i in counts:
			draw_polyline(freight_line(sim,link.x,link.y),delivery_color(counts[link]),2)
	for plot in sim.s.plots:
		var b: Dictionary = sim.s.sites[sim.s.plots[plot]]
		if b.has("tending") and b.tending.tree==plot and b.progress>=sim.Forester.times(b.tending)[0] and game.tool!="plant":
			continue
		var root := pin_at(plot)
		draw_line(root,root-Vector2(0,21),Color("593445"),3.6)
		draw_line(root-Vector2(1,1),root-Vector2(1,21),Color("ffc573"),1.6)
		draw_circle(root-Vector2(0,19),13,Color("1a3935"))
		Pen.icon(self,"sapling",root-Vector2(0,20),19)
	var mining:bool=game.kind in sim.Geology.MINES
	if mining:
		for n in sim.s.sight:
			if sim.veins.has(n):mountain(sim,n)
	if game.tool!="plots" and not game.palette:
		var standing:Dictionary=sim.Patrol.signs(sim.s)
		for n in standing:signpost(sim,n,standing[n])
	if game.tool=="scout":
		outline(game.origin_flag,Color("ffe16d"),2.6,true)
		if cell>=0 and sim.sees(cell):
			var ok:bool=sim.Patrol.issue(sim,game.origin_flag,game.tool,cell)==""
			outline(cell,Color("8dedbe") if ok else Color("ef855f"),2.,true)
		return
	if game.tool=="plant":
		nursery(sim,game.nursery,cell)
		return
	var planning:bool=game.tool in ["build","plots"] or game.palette
	if planning or game.tool in ["road","marker"]:
		var candidates := marks(sim,game.kind,game.auto_road,game.facing) if planning else {}
		for n in sim.territory:
			var origin := pin_at(n)
			for i in G.FAN.size():
				var side:int=G.FAN[i]
				if not sim.territory.has(n + side):
					draw_polyline(edge(n,i),Color("ffe6a4b9"),2,true)
			if not sim.open_land.has(n) or sim.s.roads.has(n):
				continue
			if planning and seams.has(n):
				if not covered(sim,n):mountain(sim,n)
				continue
			if candidates.has(n):
				SiteMark.draw(self,mark_position(sim,n),candidates[n],game.magnification)
			elif game.tool in ["road","marker"]:
				draw_circle(origin, 4, Color("2c4d38b3"))
				draw_circle(origin, 2.5, Color("e0f6a0d4"))
	if game.shipment.key>=0:
		game.shipment.mark(self,sim)
	if game.suggested >= 0:
		outline(game.suggested,Color("ffe16d"),3.0,true)
		draw_arc(pin_at(game.suggested),9,0,TAU,24,Color("ffea92"),2.5)
	if game.selected >= 0:
		outline(game.selected, Color("fff4a8"), 2.4)
	if game.road_start >= 0:
		outline(game.road_start, Color("ffd361"), 2.4, true)
		trace(game.road_draft,true)
		for point in game.road_draft.slice(1):
			draw_circle(pin_at(point),5.,Color("392617"))
			draw_circle(pin_at(point),3.,Color("ffd361"))
		preview(sim,[game.road_start])
		if game.modal=="roadtip" and sim.s.land.has(game.road_draft.back()):preview(sim,[game.road_draft.back()])
	if sim.closing:
		clearance(sim,sim.closing,Color("ffb448"))
	if game.modal=="cut":
		clearance(sim,sim.Roadworks.plan(sim,{game.selected:true}),Color("ff634e"))
		for site in sim.Roadworks.doors(sim.s,game.selected):
			outline(site,Color("ff634e"),3.5,true)
	if game.tool=="build" and cell<0:cell=game.chosen_plot
	if cell < 0 or game.modal != "":
		return
	if game.tool == "build":
		var ok: bool = sim.can_build(cell, game.kind, game.auto_road, game.facing) == ""
		var color := Color("baffb5") if ok else Color("ff7352")
		if ok and game.kind in sim.Book.GARRISONS:
			var cap: int = sim.Book.GARRISONS[game.kind].capacity
			var first: float = sim.Garrison.radius(game.kind,1)
			for n in G.near(cell,sim.Garrison.radius(game.kind,cap)):
				if sim.s.land.has(n) and not sim.territory.has(n):
					var early := G.distance(cell,n) <= first
					var p := pin_at(n)
					draw_circle(p,6.0,Color("325140c4"))
					draw_circle(p,4.0 if early else 2.5,Color("74f8df") if early else Color("faca78"))
		var link: Array=sim.Entrances.plan(sim,cell,game.auto_road,game.facing,game.kind) if ok else []
		if link:trace(link)
		outline(cell, color, 2.2, true)
		var side: int=link[1]-cell if link else game.facing
		Pen.house(self, game.kind, pin_at(cell), sim.s.culture, 1.0, Color(color, 0.78),Lens.side(side))
		if side:
			var door:=pin_at(cell+side)
			var dir:=(door-pin_at(cell)).normalized()
			var cross:=dir.orthogonal()
			var point:=door-dir*15.
			var fill:=Color("ffde74") if ok else Color("ff775d")
			draw_colored_polygon([point+dir*6.,point-dir*9.+cross*10.,point-dir*9.-cross*10.],Color("321e22"))
			draw_colored_polygon([point+dir*3.,point-dir*7.+cross*7.,point-dir*7.-cross*7.],fill)
			if link:preview(sim,link,cell)
			elif sim.open_land.has(cell):
				for sign in [-1,1]:
					var stroke:=Vector2(7,7*sign)
					draw_line(door-stroke,door+stroke,Color("421819"),6.)
					draw_line(door-stroke,door+stroke,fill,3.)
		if ok and game.kind=="hunter":
			game_trails(sim,cell)
		if ok and game.kind=="forester":
			var paths := walks(sim,cell)
			for plot in paths:
				if sim.s.land[plot]=="tree" or sim.s.stumps.has(plot):
					var c := Color("ffd66c") if sim.s.stumps.has(plot) else Color("84f4a8")
					draw_arc(pin_at(plot),22,0,TAU,25,c,2.1,true)
		if ok and Book.RESOURCE.has(game.kind):
			prospecting(prospect(sim,cell,game.kind))
	elif game.tool == "road":
		var possible:=road_possible(sim,cell)
		outline(cell, Color("fff1a6") if possible else Color("ff7352"), 2.2)
		if game.road_start >= 0:
			var link:Array=forecast(sim,game.road_start,cell).line
			if link.size()>game.road_draft.size():
				trace(link.slice(game.road_draft.size()-1),true)
				if sim.s.roads.has(link.back()):preview(sim,[link.back()])
		elif possible:
			preview(sim,[cell])
	elif game.tool=="marker":
		var valid:bool=sim.flag_issue(cell).is_empty()
		outline(cell,Color("fff1a6") if valid else Color("ff7352"),2.1,true)
		if valid: preview(sim,[cell])
	elif game.tool == "remove":
		outline(cell, Color("ff7256"), 2.1, true)

func preview(sim, path: Array, plot := -1) -> void:
	var road:=path.filter(func(r): return r!=plot and not sim.s.sites.has(r))
	if road.is_empty(): return
	for cell in [road.front(),road.back()] if road.size()>1 else [road.front()]:
		draw_circle(pin_at(cell),8,Color("4b2a25"))
		draw_circle(pin_at(cell),6,Color("ffe574"))
		if not sim.s.markers.has(cell):
			Pen.mover(self,Pen.FLAGS,sim.s.culture,2,pin_at(cell),.84)

func clearance(sim, plan: Dictionary, color: Color) -> void:
	for index in plan.lines:
		var line: Array=sim.sections.lines[index]
		for i in range(1,line.size()):
			Surface.line(self,sim.s,line[i-1],line[i],color,6,9,Color("511f25aa"),13)
		for stop in [line.front(),line.back()]:
			if sim.s.markers.has(stop) and not plan.cells.has(stop):
				draw_arc(pin_at(stop),12,0,TAU,20,Color("8effca"),3,true)
	for r in plan.cells:
		if sim.s.markers.has(r):
			outline(r,color,3,true)
			for d in [-1,1]:
				var v:=Vector2(12,12*d)
				draw_line(pin_at(r)-v,pin_at(r)+v,color,5,true)
	for r in plan.disconnected:
		outline(r,Color("ffc35e"),2.5)

# Show an unladen resident's journey at ordinary game speed. The two
# directions use the same proposed line, even if a faster return exists.
func road_possible(sim,cell:int) -> bool:
	if game.road_issue(cell):return false
	var draft:Array=game.road_draft
	if not draft:return true
	var stop:int=game.road_stop(cell)
	if stop==draft.back():return game.end_issue().is_empty()
	if draft.size()>1 and stop==draft[-2]:return true
	return forecast(sim,game.road_start,cell).line.size()>draft.size()

func forecast(sim,first:int,last:int) -> Dictionary:
	var check:=[sim,sim.revision,sim.s.tick,first,last,game.road_draft,game.boat_road]
	if check==last_route:return proposal
	last_route=check
	var path:Array=game.extend_road(last) if first==game.road_start else sim.plan_road(first,last)
	proposal={"line":path,"out":0.,"back":0.,"up":0,"down":0}
	if path.size()<2:return proposal
	var s:Dictionary=sim.s
	var home:=path.duplicate()
	home.reverse()
	var unit:float=sim.STEP/(game.GAME_SECONDS_PER_SECOND*sim.Residents.PACE)
	proposal.out=unit*G.duration(path,s.paving,s.rise,s.fortified)
	proposal.back=unit*G.duration(home,s.paving,s.rise,s.fortified)
	for i in range(1,path.size()):
		var slope:int=s.rise[path[i]]-s.rise[path[i-1]]
		proposal.up+=int(slope>0)
		proposal.down+=int(slope<0)
	return proposal

func trace(path:Array,grades:=false) -> void:
	var s:Dictionary=game.shown().s
	for i in range(1,path.size()):
		var start:int=path[i-1]
		var finish:int=path[i]
		var delta:int=s.rise[finish]-s.rise[start] if grades else 0
		var mark:=Color("ffed99")
		if delta>0:mark=Color("ff8150") if delta>=9 else Color("ffaf53")
		elif delta<0:mark=Color("78eff4")
		Surface.line(self,s,start,finish,mark,4.,9.,Color("412632be"),8.)
		if delta==0:continue
		var p:=Lens.lift(s,Lens.pos(start).lerp(Lens.pos(finish),.5))
		var v:=pin_at(start).direction_to(pin_at(finish))
		var side:=v.orthogonal()
		for j in (2 if absi(delta)>=9 else 1):
			var point:=p+v*(4-j*9)
			var arrow:=PackedVector2Array([point-7*v+6*side,point,point-7*v-6*side])
			draw_polyline(arrow,Color("42253b"),5.8,true)
			draw_polyline(arrow,mark,2.7,true)

static func prospect(sim, cell: int, kind: String) -> Dictionary:
	var survey := {"targets":[],"way":[],"wood":Book.RESOURCE[kind]=="tree","waiting":false}
	if kind in ["lodge","quarry"]:
		var trails: Array = sim.gathering_routes(cell,kind)
		if kind=="lodge":
			var today := Trails.paths(sim.s,cell,kind,true)
			survey.waiting = today.is_empty()
			if not survey.waiting:
				trails = today
		if not trails.is_empty():
			survey.way = trails.front()
		for path in trails:
			survey.targets.append(path.back())
	else:
		for n in G.near(cell,Trails.RADIUS):
			if sim.s.land.get(n)==Book.RESOURCE[kind]:
				survey.targets.append(n)
	return survey

func prospecting(survey: Dictionary) -> void:
	var color := Color("78ffe8") if not survey.waiting else Color("f6ae66")
	var shadow := Color("112e31e3")
	var way: Array = survey.way
	var points := {}
	for cell in survey.targets:
		var point := pin_at(cell)
		if survey.wood:
			point = Lens.lift(game.shown().s,game.world.life.trees.get(cell,Lens.pos(cell)))
		points[cell] = point
		var active: bool = not way.is_empty() and cell==way.back()
		draw_set_transform(point,0,Vector2(1,.51))
		var radius := 26.0 if active else 18.0
		draw_arc(Vector2.ZERO,radius,0,TAU,40,shadow,4.0,true)
		draw_arc(Vector2.ZERO,radius,0,TAU,40,Color(color,1.0 if active else 0.75),2.0,true)
		draw_set_transform(Vector2.ZERO)
	if way.is_empty():
		return
	var end: Vector2 = points[way.back()]
	# Translate the entire trail so a road along the same edge stays legible.
	var a := pin_at(way.front())
	var side := (pin_at(way[1])-a).orthogonal().normalized()*5.0
	for i in range(1,way.size()):
		var b := end if i==way.size()-1 else pin_at(way[i])
		draw_line(a+side,b+side,shadow,4.8,true)
		draw_dashed_line(a+side,b+side,color,2.4,5.0)
		a = b
	var badge := end+Vector2(0,-54 if survey.wood else -34)
	draw_circle(badge,15,shadow)
	draw_arc(badge,14,0,TAU,32,color,1.8,true)
	Pen.icon(self,"log" if survey.wood else "stone",badge,20)
