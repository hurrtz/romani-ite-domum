extends RefCounted

const G=preload("../core/grid.gd")
const Lens=preload("../view/lens.gd")
const Mark=preload("../view/site_mark.gd")
const Pen=preload("../view/brush.gd")
const Sites=preload("site_actions.gd")
const INK:=Color("221924")
const GOLD:=Color("ffda70")
const MINT:=Color("91ffd3")
const CORAL:=Color("ff9574")

# The pointer remains free for menus. Only its ground target snaps.
# Never identify a resource or an obstruction through fog.
static func hint(game,cell:int) -> Dictionary:
	if cell<0 or game.front or game.modal or game.hidden_ui or game.dragging or game.read_only():return {}
	var sim=game.sim
	var s:Dictionary=sim.s
	if not sim.sees(cell):
		return {"neutral":true} if game.tool=="scout" else {}
	if s.get("burns",{}).has(cell):return {"blocked":true}
	match game.tool:
		"road":return {"blocked":not game.plans.road_possible(sim,cell)}
		"marker":return {"blocked":not sim.flag_issue(cell).is_empty()}
		"build":return {"blocked":not sim.can_build(cell,game.kind,game.auto_road,game.facing).is_empty()}
		"scout","survey":return {"blocked":not sim.Patrol.issue(sim,game.origin_flag,game.tool,cell).is_empty()}
		"plant":
			var cancel:bool=s.plots.get(cell)==game.nursery
			return {"blocked":not cancel and not sim.Forester.can_order(sim,game.nursery,cell,game.plans.walks(sim,game.nursery)).is_empty()}
		"remove":
			return {"blocked":G.hall(s,cell) or not (s.sites.has(cell) or s.roads.has(cell) or s.plots.has(cell))}
	if s.sites.has(cell):return {}
	if sim.sections.flags.has(cell):return {"icon":"road"}
	if sim.Sea.channel(s,cell):return {"icon":"paddle"}
	if s.roads.has(cell):return {"flag":sim.flag_issue(cell).is_empty(),"icon":"road"}
	if s.landmarks.get(cell,{}).get("found",-1)>=0 and sim.Landmarks.blocks(s,cell):return {"icon":"treaty"}
	if s.plots.has(cell):return {"icon":"sapling"}
	if game.winter and sim.landing(cell):return {"icon":"home"}
	if not sim.open_land.has(cell):
		return {"icon":"sapling"} if s.stumps.has(cell) else {"blocked":true}
	var offer:=Sites.offer(sim,cell)
	offer.blocked=not offer.flag and not offer.ceiling
	return offer

# Screen-sized, inward pointing ticks keep the centre visible over
# both stone and snow. Orient the six ticks with the camera.
static func draw(on) -> void:
	var game=on.game
	var cell:int=game.hover
	var action:=hint(game,cell)
	if not action:return
	var p:Vector2=game.world.to_global(Lens.ground(on.sim.s,cell)).round()
	var blocked:bool=action.get("blocked",false)
	var tint:=CORAL if blocked else (GOLD if not game.tool or game.tool=="plots" or action.has("neutral") else MINT)
	# In the plot overlay the upper part of the target is the house
	# or pennant itself. Keep the ticks clear of its pixel silhouette.
	var sign:bool=(game.tool=="plots" or game.palette) and not on.sim.s.roads.has(cell) and not blocked
	for d in G.FAN:
		var v:=Lens.pos(G.HOME+d).normalized()
		if sign and v.y<0.:continue
		var base:=p+(v*16.).round()
		var tip:=p+(v*10.).round()
		var wing:=(v.orthogonal()*2.5).round()
		var points:=PackedVector2Array([base-wing,tip,base+wing])
		on.draw_polyline(points,INK,4.)
		on.draw_polyline(points,tint,2.)
	if blocked:
		for width in [4,2]:
			for side in [-1,1]:
				var stroke:=Vector2(3,3*side)
				on.draw_line(p-stroke,p+stroke,INK if width==4 else CORAL,width)
		return
	on.draw_rect(Rect2(p-Vector2(2,2),Vector2(5,5)),INK)
	on.draw_rect(Rect2(p-Vector2.ONE,Vector2(3,3)),tint)
	# Space and the build palette have already drawn the site badges.
	if sign:return
	var size:int=action.get("ceiling",0)
	var icon:String=action.get("icon","")
	if action.get("mountain",false) and size:icon="pick"
	var flag:bool=action.get("flag",false)
	var badge:=p+Vector2(-13 if flag and (size or icon) else 0,-31)
	# Leave the cloth of a standing flag visible beside the road symbol.
	if on.sim.sections.flags.has(cell):badge.x-=19.
	if icon in ["pick","paddle"]:Pen.tool(on,icon,badge,23.)
	elif icon:Pen.icon(on,icon,badge,21.)
	elif size:Mark.draw(on,badge,size,1.,true)
	if flag:Mark.draw(on,p+Vector2(13 if size or icon else 0,-31),0,1.,true)
