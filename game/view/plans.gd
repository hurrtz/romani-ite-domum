extends Node2D

# What is drawn on the ground for planning: building sites, the road that
# is being laid, the building about to be placed and geologists' signs.

const Lens=preload("lens.gd")
const Surface=preload("surface.gd")
const G = preload("../core/grid.gd")
const Book = preload("../core/catalog.gd")
const Artifacts = preload("../core/artifacts.gd")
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
var line:=[]

func pin_at(cell:int) -> Vector2:
	return Lens.ground(game.shown().s,cell)

func edge(cell:int,index:int) -> PackedVector2Array:
	var p:=Lens.pos(cell)
	return Surface.segment(game.shown().s,p+G.corner(index-1,Lens.turn),p+G.corner(index,Lens.turn))

# Every free point of the country with the largest building it takes.
func plots(sim) -> Dictionary:
	# Only re-run the route searches when the board changes.
	var key := [sim,sim.revision]
	if checked != key:
		permitted = {}
		flag_only = {}
		seams = {}
		for cell in sim.open_land:
			if sim.veins.has(cell) and sim.capacity(cell):
				seams[cell]=true
			elif sim.site_issue(cell,"well",false,0) == "":
				permitted[cell] = sim.capacity(cell)
			elif not sim.s.roads.has(cell) and not sim.flag_issue(cell):
				flag_only[cell] = 0
		checked = key
	var free:=permitted.duplicate()
	for path in sim.field_trips().values():
		for n in path:free.erase(n)
	return free

# The badges to draw: every plot except those out of sight behind a
# building.
func marks(sim) -> Dictionary:
	var shown:=plots(sim)
	shown.merge(flag_only)
	for cell in seams:shown[cell]=SiteMark.MINE
	var key:=[checked,game.world.ground.version]
	if unseen_key!=key:
		unseen.clear()
		for group in [permitted,flag_only,seams]:
			for cell in group:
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
			if front==cell or G.distance(front,cell)>4.5 or not sim.s.sites.has(front):continue
			if Lens.pos(front).y+Pen.nearness(sim.s,front)<=here.y:continue
			if Pen.covers(sim.s,front,point-pin_at(front)):return true
	return false

# A mine's badge moves aside for the sign a geologist left on the point.
func mark_position(sim,cell:int) -> Vector2:
	return pin_at(cell)+(Vector2(24,7) if sim.veins.has(cell) and signs(sim).has(cell) else Vector2.ZERO)

# At chart zoom the peak of a floating marker can reach beyond the
# plot boundary. Search only the plots near the pointer.
func mark_at(sim,pos:Vector2) -> int:
	var under:=Lens.nearest(sim.s,pos)
	if under<0:return -1
	var candidates:=marks(sim)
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

# What the geologists have found, and with the south-pointing spoon every ore
# under a place for a mine while the building sites are on show.
func signs(sim) -> Dictionary:
	var standing:Dictionary=sim.Patrol.signs(sim.s)
	if not game.sites or not Artifacts.has(sim.s,Artifacts.SPOON):return standing
	plots(sim)
	for n in seams:
		if not standing.has(n):standing[n]={"ore":sim.Geology.ore(sim.s,n),"units":sim.Geology.units(sim.s,n)}
	return standing

const PLATES:={"mine":Color("f6ae75"),"coalpit":Color("a9b3c9"),
	"goldpit":Color("ffd75e"),"granitepit":Color("efe6d6")}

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
		var gem:String=Book.RECIPES[sign.ore].out
		var tone:Color=PLATES[sign.ore]
		var grade:int=mini(sign.units/3,2)
		var half:=8+3*grade
		var box:=Rect2(-half,-18-2*half,2*half,2*half)
		draw_rect(box,Color("19282c"))
		draw_rect(box.grow(-1),tone,false,1.)
		Pen.icon(self,gem,box.get_center(),2.*half-4)
	else:
		draw_line(Vector2(-6,-16),Vector2(6,-16),Color("e8d6b0"),2.)
	draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	if not game or game.hidden_ui or game.front:
		return
	var sim = game.shown()
	var standing:Dictionary=signs(sim)
	for n in standing:signpost(sim,n,standing[n])
	var planning:bool=game.sites and not game.road_draft
	if planning or game.road_draft:border(sim)
	if planning:
		var candidates := marks(sim)
		for n in candidates:SiteMark.draw(self,mark_position(sim,n),candidates[n],game.magnification)
	harbours(sim,planning)
	for pane in game.hud.panes:
		if pane.key.begins_with("house/") and (sim.s.sites.get(pane.page.cell,{}).get("kind")==sim.Climate.KIND or sim.Climate.hearths(sim.s,false).has(pane.page.cell)):warmth(sim,pane.page.cell)
		if pane.key.get_slice("/",0) in ["ground","raze"]:outline(pane.page.cell,Color("fff4a8"),2.4)
	if sim.closing:clearance(sim,sim.closing,Color("ffb448"))
	if game.road_draft:road(sim)
	elif game.ghost:site(sim,game.ghost)

func border(sim) -> void:
	for n in sim.territory:
		for i in G.FAN.size():
			if not sim.territory.has(n+G.FAN[i]):draw_polyline(edge(n,i),Color("ffe6a4b9"),2,true)

# Harbour points show wherever the land is known, and on the way of a
# ship that waits for orders.
func harbours(sim,planning:bool) -> void:
	var bound:=[]
	for pane in game.hud.panes:
		if pane.key.begins_with("ship/") and not pane.page.gone() and pane.page.waits():
			bound.append_array(sim.Ships.ways(sim,pane.page.ship(),Lens.turn).values())
	if not planning and not bound:return
	for n in sim.Harbours.points(sim.s):
		if not sim.s.sites.has(n) and (sim.charted(n) or n in bound):
			SiteMark.anchor(self,mark_position(sim,n)-Vector2(0,17)/game.magnification*float(sim.territory.has(n)),game.magnification,Color("fff3c4") if n in bound else Color("ffd98a"))

# The road so far, the points it could take next and the way to the pointer.
func road(sim) -> void:
	var draft:Array=game.road_draft
	for n in sim.territory:
		if sim.open_land.has(n) and not sim.s.roads.has(n):
			draw_circle(pin_at(n),4,Color("2c4d38b3"))
			draw_circle(pin_at(n),2.5,Color("e0f6a0d4"))
	trace(draft,true)
	for point in draft.slice(1):
		draw_circle(pin_at(point),5.,Color("392617"))
		draw_circle(pin_at(point),3.,Color("ffd361"))
	flags(sim,[draft.front()])
	var cell:int=game.hover
	if cell<0 or cell in draft:return
	var possible:=road_possible(sim,cell)
	outline(cell,Color("fff1a6") if possible else Color("ff7352"),2.2)
	var link:=forecast(sim,cell)
	if link.size()>draft.size():trace(link.slice(draft.size()-1),true)

# The building chosen in the window, on its plot.
func site(sim,plan:Dictionary) -> void:
	var cell:int=plan.cell
	var kind:String=plan.kind
	var ok:bool=sim.can_build(cell,kind,false,plan.side)==""
	if ok and kind in Book.GARRISONS:
		var first:int=sim.Garrison.holds(sim.s,cell,1,kind)
		for n in G.within(cell,sim.Garrison.holds(sim.s,cell,sim.Research.quarters(sim.s,kind),kind)):
			if not sim.s.land.has(n) or sim.territory.has(n):continue
			var early:=G.hops(cell,n)<=first
			draw_circle(pin_at(n),6.,Color("325140c4"))
			draw_circle(pin_at(n),4. if early else 2.5,Color("74f8df") if early else Color("faca78"))
	if ok and kind==sim.Climate.KIND:warmth(sim,cell)
	var link:Array=sim.Entrances.plan(sim,cell,false,plan.side,kind) if ok else []
	if link:trace(link)
	var color:=Color("baffb5") if ok else Color("ff7352")
	outline(cell,color,2.2,true)
	var side:int=link[1]-cell if link else plan.side
	Pen.house(self,kind,pin_at(cell)+Pen.Approach.seat(sim.s.culture,kind,Lens.side(side)),sim.s.culture,1.,Color(color,.78),Lens.side(side))
	if not side:return
	var door:=pin_at(cell+side)
	var dir:=(door-pin_at(cell)).normalized()
	var cross:=dir.orthogonal()
	var point:=door-dir*15.
	draw_colored_polygon([point+dir*6.,point-dir*9.+cross*10.,point-dir*9.-cross*10.],Color("321e22"))
	draw_colored_polygon([point+dir*3.,point-dir*7.+cross*7.,point-dir*7.-cross*7.],Color("ffde74") if ok else Color("ff775d"))
	if link:flags(sim,link.filter(func(n):return n!=cell))

# How far a bathhouse reaches, and the workplaces it would keep warm or cool.
func warmth(sim,cell:int) -> void:
	var area:Dictionary=sim.Climate.around(sim.s,[cell])
	for n in area:
		if not sim.s.land.has(n):continue
		for i in G.FAN.size():
			if not area.has(n+G.FAN[i]):draw_polyline(edge(n,i),Color("ffc978d8"),2.4,true)
		var b:Dictionary=sim.s.sites.get(n,{})
		if b and n!=cell and sim.Climate.workplace(sim.s,b,sim.Climate.coming(sim.s)):outline(n,Color("ffd994"),2.,true)

# The flags at both ends of a way, drawn where none stands yet.
func flags(sim,way:Array) -> void:
	if not way:return
	for cell in [way.front(),way.back()] if way.size()>1 else [way.front()]:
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

func road_possible(sim,cell:int) -> bool:
	var draft:Array=game.road_draft
	var stop:int=game.road_stop(cell)
	if stop in draft:return true
	return (game.boat_road or sim.road_point(stop)) and forecast(sim,cell).size()>draft.size()

func forecast(sim,last:int) -> Array:
	var key:=[sim,sim.revision,sim.s.tick,last,game.road_draft,game.boat_road]
	if key!=last_route:
		last_route=key
		line=game.extend_road(last)
	return line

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
