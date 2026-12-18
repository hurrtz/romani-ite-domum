extends RefCounted

const G = preload("../core/grid.gd")
const Book = preload("../core/catalog.gd")
const Workers = preload("../view/workers.gd")
const Brigade = preload("../view/brigade.gd")
const Colleagues = preload("../view/colleagues.gd")
const Pen = preload("../view/brush.gd")
const Roster = preload("crewbook.gd")
const Duties = preload("duties.gd")
const Inspection = preload("inspection.gd")

var site := -1
var team := Workers.SHOP
var pin := -1
var identity := -1
var was_close := false
var hover := Workers.NONE

func release(game) -> void:
	pin=-1
	identity=-1
	game.world.life.staff.selected=Workers.NONE
	hover=Workers.NONE

func clear(game) -> void:
	release(game)
	site=-1
	team=Workers.SHOP
	was_close=false

func stop(game) -> void:
	if pin>=0 and game.close_up:
		if was_close:
			game.center=G.pos(site)+Vector2(15,-13)
		else:
			game.act("watch")
	release(game)

func toggle(game) -> void:
	if site>=0:
		stop(game)
		clear(game)
		return
	var b: Dictionary = game.shown().s.sites.get(game.selected,{})
	if not Roster.available(b):
		game.tell("Select a workplace or building site first")
		return
	site=game.selected
	team=Workers.SHOP if b.ready else Workers.BUILD

func choose(game, index: int, direct := false) -> void:
	var b: Dictionary = game.shown().s.sites.get(site,{})
	if not b or b.closing or site!=game.selected or index not in range(Roster.slots(b.kind,team)):
		return
	if pin==index and not direct:
		stop(game)
		return
	var id:=Roster.resident(game.shown().s,site,index,team)
	if id<0: return
	identity=id
	if pin<0:
		was_close=game.close_up
	pin=index
	if not game.close_up:
		game.act("watch")
	refresh(game,.0,true)
	if pin>=0:
		greet(game.shown(),site,team,pin,game.sound.narrator)

# A visit to a workplace can only be answered by somebody at work.
# A player following the same person directly may also greet them en route.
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

func pick(game, at: Vector2) -> bool:
	var who: Vector3i = game.world.life.staff.find(at,true)
	if who==Workers.NONE:return false
	var index:=Roster.identify(game.shown().s,who)
	if index<0:return false
	if game.selected!=who.x:
		game.reset_tools()
		game.selected=who.x
	if site==who.x and pin==index and team==who.z:
		return true
	site=who.x
	team=who.z
	choose(game,index,true)
	return true

func target(game, b: Dictionary, alpha: float) -> Vector2:
	var s: Dictionary=game.shown().s
	var visible=game.world.life
	var marker:=Vector3i(site,Roster.cast(b.kind,pin,team),team)
	visible.staff.selected=marker
	# Use the route even when the walker is off screen. At work use
	# the last drawn pose, including any height on a ladder or a boat.
	var person: Dictionary=s.people[identity]
	if person.phase!="ready":
		return Roster.Errands.locate(s,person,alpha)
	if team==Workers.SHOP and pin==0:
		var field: Dictionary=visible.field(game.shown(),site,alpha)
		if field:return field.pos
		if b.kind=="pier" and visible.channels.has(site):
			var clock: float=(s.tick+alpha)*game.Sim.STEP
			var vessel: Array=visible.Fleet.skiff(game.shown(),site,clock,visible.channels[site],alpha)
			if visible.Activity.embarked(vessel[6]):
				return visible.Fleet.fisher(vessel,clock)
	return visible.staff.feet.get(marker,G.pos(site)+Vector2(0,7))

func refresh(game, delta: float, snap := false) -> void:
	var town=game.shown()
	var b: Dictionary=town.s.sites.get(site,{})
	if pin>=0 and identity>=0 and town.s.people.has(identity):
		var person: Dictionary=town.s.people[identity]
		if person.phase in ["back","idle","watch"] or Roster.resident(town.s,site,pin,team)!=identity:
			# The place can be filled by someone else immediately. Follow
			# the person we chose through their own journey home.
			game.act("resident/"+str(identity))
			return
	if b.is_empty() or site!=game.selected or b.closing:
		clear(game)
		return
	if team==Workers.BUILD and b.ready:
		team=Workers.SHOP
	if team==Workers.SHOP and (not b.ready or not Roster.available(b)):
		clear(game)
		return
	if pin<0:return
	var aim:=target(game,b,game.accumulator/game.Sim.STEP)+Vector2(48,-23)
	game.center=aim if snap or not game.speed or game.capture else game.center.lerp(aim,1.0-exp(-10*delta))

func tooltip(on) -> String:
	var i:=Roster.identify(on.sim.s,hover)
	if i<0:return ""
	var kind: String = on.sim.s.sites[hover.x].kind
	return "%s   ·   %s   ·   Follow" % [Roster.name_for(on.sim.s,hover.x,i,hover.z),Roster.job(kind,i,hover.z)]

static func portrait(on, p: Vector2, kind: String, team_id: int, i: int, pose: int) -> void:
	var c: int=on.sim.s.culture
	if team_id==Workers.SHOP:
		Pen.person(on,c,Roster.cast(kind,i,team_id),0,Pen.Pose.IDLE,pose,p,1.2)
	else:
		var frame:=Brigade.pose(c,Roster.seat(kind,i),0,pose,true)
		Pen.Frames.draw(on,Brigade.PEOPLE,frame,p,1.2)

func row(on, p: Vector2, b: Dictionary, i: int) -> void:
	var rect:=Rect2(p,Vector2(326,54))
	var selected:=i==pin
	var name:=Roster.name_for(on.sim.s,site,i,team)
	var title:=Roster.job(b.kind,i,team)
	var doing:=Duties.task(on.sim,site,team,i,on.game.accumulator/on.game.Sim.STEP)
	var inside:=Roster.resident(on.sim.s,site,i,team)<0
	var hot: bool = on.register(rect,"block" if inside else "worker/%d"%i,
		doing if inside else ("Stop following" if selected else "Follow "+name))
	on.plate(rect,on.GOLD if selected else (on.BRASS if hot and not inside else on.LINE))
	on.plate(rect.grow(-1),Color("764327") if selected else (on.JADE if hot and not inside else on.OCEAN))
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
	on.write(doing,p.x+54,p.y+43,14,on.IVORY if selected else on.FAINT)
	if not inside:
		on.write("Stop" if selected else "Follow",p.x+248,p.y+43,13,on.GOLD if selected else on.MINT,on.heavy,on.R,66)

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
	var hint:="Choose a person to follow." if pin<0 else "Drag the map to stop following."
	if b.has("lacking"):
		on.button(Rect2(x+22,bottom-86,326,27),"View "+Roster.Trades.LABELS[b.lacking].to_lower()+" supply","equipment/"+b.lacking,false,"","tools",14)
	else:
		on.write(hint,x+23,bottom-67,14,on.FAINT)
	on.button(Rect2(x+22,bottom-54,148,35),"Site details","workforce",false,"Back to the inspection  ·  J","",15)
	on.button(Rect2(x+177,bottom-54,171,35),"Previous view" if on.game.close_up else "Watch up close","watch",on.game.close_up,"","",15)
