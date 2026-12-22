extends RefCounted

const Book = preload("../core/catalog.gd")
const Workers = preload("../view/workers.gd")
const Brigade = preload("../view/brigade.gd")
const Pen = preload("../view/brush.gd")
const Roster = preload("crewbook.gd")
const Duties = preload("duties.gd")
const Inspection = preload("inspection.gd")

var site := -1
var team := Workers.SHOP
func clear() -> void:
	site=-1
	team=Workers.SHOP

func toggle(game) -> void:
	if site>=0:
		clear()
		return
	var b: Dictionary = game.shown().s.sites.get(game.selected,{})
	if not Roster.available(b):
		game.tell("Select a workplace or building site first")
		return
	site=game.selected
	team=Workers.SHOP if b.ready else Workers.BUILD
	greet(game.shown(),site,team,0,game.sound.narrator)

static func welcome(town, cell: int, voice) -> bool:
	var b: Dictionary=town.s.sites[cell]
	if not b.ready or b.paused or b.closing: return false
	if b.kind in Book.GARRISONS:
		return not town.Garrison.roster(town.s,cell).is_empty() and voice.visit(b)
	if Roster.available(b):
		if not town.Assignments.ready(b): return false
		return greet(town,cell,Workers.SHOP,0,voice)
	if b.has("family") and not b.family.any(func(id):return town.s.people[id].phase=="idle"): return false
	return voice.visit(b)

static func greet(town, cell: int, party: int, i: int, voice) -> bool:
	var id:=Roster.resident(town.s,cell,i,party)
	return id>=0 and greet_person(town,town.s.people[id],voice)

static func greet_person(town, p: Dictionary, voice) -> bool:
	if p.duty not in ["build","shop"]: return false
	var credit:=Roster.Residents.name_of(town.s,p.id)
	var i: int=p.seat
	var shop: bool=p.duty=="shop"
	var track: String=p.kind+(str(i) if i else "") if shop else "frame%d"%Roster.seat(p.kind,i)
	if p.phase=="back": return voice.greet(track,credit,"homeward")
	var cell: int=p.site
	var b: Dictionary=town.s.sites.get(cell,{})
	if b.is_empty() or b.closing or b.paused or not town.connected(cell): return false
	if p.phase in ["fetch","collect"]: return voice.greet(track,credit,"outfit")
	if p.phase=="out": return voice.greet(track,credit,"onfoot")
	if p.phase!="ready": return false
	if not shop:
		if town.Blueprint.grading(b): return voice.greet("level",credit) if i==0 else false
		if not town.missing(cell).is_empty(): return voice.greet(track,credit,"supply")
		return voice.greet(track,credit) if town.Assignments.ready(b) else false
	if b.progress>0: return voice.greet(track,credit)
	if b.kind!="store" and not town.missing(cell).is_empty(): return voice.greet(track,credit,"supply")
	return voice.visit(b,credit) if not i else false

func refresh(game) -> void:
	var b:Dictionary=game.shown().s.sites.get(site,{})
	if site!=game.selected or b.is_empty() or b.closing or not Roster.available(b):
		clear()
	else:
		team=Workers.SHOP if b.ready else Workers.BUILD

static func portrait(on, p: Vector2, kind: String, team_id: int, i: int, pose: int) -> void:
	var c: int=on.sim.s.culture
	if team_id==Workers.SHOP:
		Pen.person(on,c,Roster.Errands.wears(kind,i,team_id),0,Pen.Pose.IDLE,pose,p,1.2)
	else:
		var frame:=Brigade.pose(c,Roster.seat(kind,i),0,pose,true)
		Pen.Frames.draw(on,Brigade.PEOPLE,frame,p,1.2)

func row(on, p: Vector2, b: Dictionary, i: int) -> void:
	var rect:=Rect2(p,Vector2(326,54))
	var name:=Roster.name_for(on.sim.s,site,i,team)
	var title:=Roster.job(b.kind,i,team)
	var doing:=Duties.task(on.sim,site,team,i,on.game.accumulator/on.game.Sim.STEP)
	var inside:=Roster.resident(on.sim.s,site,i,team)<0
	on.plate(rect,on.LINE)
	on.plate(rect.grow(-1),on.OCEAN)
	on.plate(Rect2(p+Vector2(4,4),Vector2(39,46)),on.INK)
	if inside:
		var kit: String=Roster.Trades.KIT.get(Roster.Assignments.jobs(b)[i],"")
		if kit: Roster.Errands.Outfit.icon(on,kit,p+Vector2(24,27),33)
		elif b.kind=="barracks": Pen.icon(on,b.get("weapon","sword"),p+Vector2(24,27),26)
		else: Pen.icon(on,"water",p+Vector2(24,27),26)
	else:
		portrait(on,p+Vector2(24,46),b.kind,team,i,int(on.sim.s.tick*.37+i)%8)
	on.write(name,p.x+54,p.y+22,15,on.IVORY,on.heavy)
	on.write(title,p.x+185,p.y+22,13,on.GOLD,on.normal,on.R,129)
	on.write(doing,p.x+54,p.y+43,14,on.FAINT)

func draw(on) -> void:
	var b: Dictionary=on.sim.s.sites[site]
	var total:=Roster.slots(b.kind,team)
	var x: float = on.size.x-388
	var y := 226.0 if on.game.sim.rival else 100.0
	var h := 210+58*total
	on.window(Rect2(x,y,370,h),Book.NAMES[b.kind],"workforce")
	var caption: String = "Work crew" if team==Workers.SHOP else "Construction crew"
	var present: int=on.sim.Assignments.count(b)
	var progress:=Inspection.progress(on.sim,b)
	var count:="%d of %d here"%[present,total]
	if team==Workers.SHOP and present==total:
		count="%d on shift"%total
	on.write(caption,x+23,y+89,16,on.GOLD,on.heavy)
	on.write(count,x+212,y+89,14,on.IVORY,on.normal,on.R,135)
	if progress>=0:
		on.progress_bar(Rect2(x+22,y+99,326,5),progress,on.MINT)
	for i in total:
		row(on,Vector2(x+22,y+116+58*i),b,i)
	var bottom:=y+h
	var hint:="Duties change as work progresses."
	if b.has("lacking"):
		on.button(Rect2(x+22,bottom-86,326,27),"View "+Roster.Trades.LABELS[b.lacking].to_lower()+" supply","equipment/"+b.lacking,false,"","kit/hammer",14)
	else:
		on.write(hint,x+23,bottom-67,14,on.FAINT)
	on.button(Rect2(x+22,bottom-54,148,35),"Site details","workforce",false,"Back to the inspection  ·  J","",15)
	on.button(Rect2(x+177,bottom-54,171,35),"Previous view" if on.game.close_up else "Watch up close","watch",on.game.close_up,"","",15)
