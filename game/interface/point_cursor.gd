extends RefCounted

const G=preload("../core/grid.gd")
const Lens=preload("../view/lens.gd")
const Mark=preload("../view/site_mark.gd")
const INK:=Color("221924")
const GOLD:=Color("ffda70")
const CORAL:=Color("ff9574")

# As in Settlers II the point under the pointer shows the largest building
# it takes, or a flag. Nothing is told through the fog.
# → {} for no mark, else {"blocked":bool,"size":int or absent}
static func hint(game,cell:int) -> Dictionary:
	if cell<0 or game.front or game.hidden_ui or game.dragging or game.read_only():return {}
	var sim=game.sim
	var s:Dictionary=sim.s
	if not sim.sees(cell):return {}
	if game.road_draft:return {"blocked":not game.plans.road_possible(sim,cell)}
	if s.get("burns",{}).has(cell) or s.sites.has(cell):return {}
	if game.Gateway.Gate.covers(s,cell) or sim.Landmarks.Cairn.covers(s,cell) or sim.Landmarks.blocks(s,cell):return {}
	var action:={"blocked":false}
	if sim.sections.flags.has(cell) or not sim.territory.has(cell):return action
	if not s.roads.has(cell) and sim.open_land.has(cell) and not sim.Sea.channel(s,cell):
		var mountain:bool=sim.veins.has(cell)
		if sim.can_build(cell,"mine" if mountain else "well",false).is_empty():
			action.size=Mark.MINE if mountain else sim.capacity(cell)
			return action
	if sim.flag_issue(cell).is_empty():action.size=0
	return action

# Six ticks point inwards and keep the centre visible over both stone and
# snow. They turn with the camera.
static func draw(on) -> void:
	var game=on.game
	var cell:int=game.hover
	var action:=hint(game,cell)
	if not action:return
	var p:Vector2=on.spot(cell).round()
	var tint:=CORAL if action.blocked else GOLD
	for d in G.FAN:
		var v:=Lens.pos(G.HOME+d).normalized()
		if action.has("size") and v.y<0.:continue
		var base:=p+(v*16.).round()
		var tip:=p+(v*10.).round()
		var wing:=(v.orthogonal()*2.5).round()
		var points:=PackedVector2Array([base-wing,tip,base+wing])
		on.draw_polyline(points,INK,4.)
		on.draw_polyline(points,tint,2.)
	# With all sites on show the badge stands there already.
	if action.has("size") and not game.sites:Mark.draw(on,p,action.size,1.)
