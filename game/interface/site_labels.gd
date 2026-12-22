extends RefCounted

const Lens=preload("../view/lens.gd")

const Pen=preload("../view/brush.gd")
const G=preload("../core/grid.gd")
const Book=preload("../core/catalog.gd")
const Reports=preload("../core/reports.gd")
const Assignments=preload("../core/assignments.gd")
const Plan=preload("../core/blueprints.gd")

# The percentage measures time working, including time lost to shortages.
# It is the same rolling interval that the workshop report uses.
static func detail(town,cell:int) -> String:
	var b:Dictionary=town.s.sites[cell]
	if b.get("ruined",false):return "Cleared ruins" if b.has("cleared") else "Stores in the ruins"
	if b.closing:return "Closing"
	if b.paused:return "Paused"
	if not town.connected(cell):return "Needs a road"
	if b.get("lacking",""):return "Needs "+town.Trades.LABELS[b.lacking].to_lower()
	if not b.ready:
		if not Plan.grading(b) and town.missing(cell):return "Waiting for goods"
		if not Assignments.ready(b):return "Waiting for crew"
		if Plan.grading(b):return "Levelling"
		return "Building  %d%%"%floori(100.*b.progress/town.work_seconds(b))
	if b.kind in Book.GARRISONS:
		return "%d / %d guards"%[town.Garrison.roster(town.s,cell).size(),b.beds] if b.beds else "Unstaffed"
	if b.kind in Book.HOMES:
		return "%d / %d fed"%[town.servings(b,town.s.tick),Book.HOMES[b.kind]]
	if b.kind in Book.CIVIC:return "Landmark  +25%"
	if b.kind=="hall":return "%d deliveries"%town.s.deliveries
	if b.kind in town.Geology.MINES and not town.Geology.left(town.s,cell):return "Seam depleted"
	if b.kind in Book.RECIPES:
		if not b.has("hunt") and town.rack_full(cell):return "Flag is full" if b.has("errand") else "Waiting for pickup"
		if town.missing(cell):return "Waiting for goods"
		if b.kind=="quarry" and not b.has("cutting") and not town.gathering_routes(cell,"quarry"):return "No granite"
		if b.kind=="pier" and not b.has("fishing") and not town.Fishery.reachable(town,cell):return "No fish"
		if b.kind=="lodge" and not b.has("harvest") and not town.gathering_routes(cell,"lodge"):return "No timber"
		if b.kind=="hunter" and not b.has("hunt") and not b.has("vacancy"):return "Watching for game"
		if not Assignments.ready(b):return "Crew arriving" if b.has("crew") else "Waiting for crew"
		var percent:int=Reports.summary(b).percent
		return "%d%% active"%percent if percent>0 else "Starting work"
	if b.has("vacancy"):return "Waiting for crew"
	if b.kind=="catapult":return town.status(cell)
	if town.missing(cell):return "Waiting for goods"
	if b.kind=="lookout":return "On watch" if Assignments.ready(b) else "Waiting for scout"
	if b.kind=="barracks":return "Training" if Assignments.ready(b) else "Waiting for crew"
	var state:String=town.status(cell).get_slice("  ·  ",0)
	return state if state.length()<=24 else state.left(23).strip_edges()+"…"

# Keep text in screen space. A crowded street can shift a label a little,
# with a leader back to the same roof. Never take input or cover another label.
static func place(bounds:Rect2,used:Array,anchor:Vector2,width:float) -> Rect2:
	var ideal:=Rect2(roundf(anchor.x-width*.5),roundf(anchor.y-48),width,42.)
	for shift in [Vector2.ZERO,Vector2(0,-46),Vector2(-55,-23),Vector2(55,-23),Vector2(0,51),Vector2(-98,-3),Vector2(98,-3),Vector2(-87,49),Vector2(87,49),Vector2(0,-92)]:
		var candidate:=Rect2(ideal.position+shift,ideal.size)
		if not bounds.encloses(candidate):continue
		var free:=true
		for previous in used:
			if candidate.grow(2).intersects(previous):
				free=false
				break
		if free:return candidate
	return Rect2()

static func draw(on) -> void:
	var town=on.sim
	var game=on.game
	var area:=Rect2(8,93,on.size.x-16,on.size.y-193)
	var used:=[]
	for hit in on.hits:
		if area.intersects(hit[0]):used.append(hit[0].grow(3.))
	if game.message_left>0:
		var w:float=on.length_of(game.message,16,on.heavy)+52.
		used.append(Rect2((on.size.x-w)*.5,88,w,42))
	if game.traffic or (game.sound.captions and game.sound.narrator.subtitle):
		used.append(Rect2(0,on.size.y-198 if game.traffic else on.size.y-155,on.size.x,109))
	var panels:=used.size()
	var labels:=[]
	var sites:Array=town.s.sites.keys()
	if game.selected in sites:
		sites.erase(game.selected)
		sites.push_front(game.selected)
	for cell in sites:
		if not town.sees(cell):continue
		var b:Dictionary=town.s.sites[cell]
		var base:Vector2=game.screen(Lens.pos(cell))
		if not area.grow(200).has_point(base):continue
		var roof:=Pen.silhouette(b.kind,town.s.culture,Lens.side(b.facing)).position.y
		var peak:Vector2=base+Vector2(0,(roof if b.ready else -39.)*game.magnification)
		peak.y=maxf(peak.y,area.position.y+2)
		for index in panels:
			var panel:Rect2=used[index]
			if panel.has_point(peak):peak.y=panel.end.y+4
		if peak.y>base.y or not area.has_point(peak):continue
		var title:String=Book.NAMES[b.kind]
		var state:=detail(town,cell)
		var width:=ceilf(maxf(on.length_of(title,14,on.heavy),on.length_of(state,13,on.normal)))+22
		var box:=place(area,used,peak,width)
		if not box.has_area():continue
		used.append(box)
		labels.append([box,title,state])
		var link:=peak.clamp(box.position+Vector2(5,5),box.end-Vector2(5,5))
		on.draw_line(link,peak,on.INK,3.)
		on.draw_line(link,peak,on.GOLD,1.)
		on.draw_circle(peak,3.,on.INK)
		on.draw_circle(peak,2.,on.GOLD)
	for row in labels:
		var box:Rect2=row[0]
		on.plate(box,on.INK,5.)
		on.plate(box.grow(-1),Color("173337"),4.)
		var tone=on.GOLD if row[2].begins_with("Waiting") or row[2].begins_with("Needs") or row[2] in ["Paused","Closing","No timber","No granite","No fish"] else on.MINT
		on.centered(row[1],Rect2(box.position.x,box.position.y+1,box.size.x,21),14,on.IVORY)
		on.centered(row[2],Rect2(box.position.x,box.position.y+20,box.size.x,19),13,tone,on.normal)
