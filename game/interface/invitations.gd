extends RefCounted

const Fair=preload("../core/fair.gd")
const Book=preload("../core/catalog.gd")
const People=Fair.Atlas.People
const Pen=preload("../view/brush.gd")

static func handle(game, action: String, arg: String) -> void:
	var sim=game.sim
	var cell: int=game.selected
	var b: Dictionary=sim.s.sites.get(cell,{})
	if game.watching or b.get("kind")!="pavilion" or not b.ready or b.closing:return
	if action=="fairs":
		game.modal="fairs"
		return
	if game.modal!="fairs":return
	var reason:=""
	if action=="host" and arg.is_valid_int():
		reason=Fair.request(sim,cell,int(arg))
	elif action=="withdraw":
		reason=Fair.cancel(sim,cell)
	else:return
	game.modal=""
	if reason:game.tell(reason)
	elif action=="withdraw":game.tell("Invitation withdrawn   ·   Returning spare supplies")
	elif b.paused:game.tell("Resume work to start gathering supplies")

static func details(on, cell: int, p: Vector2) -> void:
	var s: Dictionary=on.sim.s
	var f:=Fair.active(s,cell)
	if not f:
		var words:="Host your own fair first or welcome guests from allied villages. Each first celebration earns a lasting benefit."
		if s.has("fair"):words="One fair at a time. Visit the other pavilion to check its preparations."
		on.lines(words,p.x+3,p.y+26,316,15,on.FAINT,21)
	elif f.stage in ["open","leaving"]:
		var event: Dictionary=Fair.EVENTS[f.guest]
		var again:=Fair.hosted(s,f.guest)
		on.write("Island benefit" if again else "Benefit on closing",p.x+3,p.y+21,15,on.GOLD,on.heavy)
		on.lines(event.gift,p.x+3,p.y+47,320,16,on.IVORY,20)
		if f.path:
			on.write("Visiting from "+Fair.Atlas.NAMES[Fair.Atlas.CULTURE+f.guest],p.x+3,p.y+100,15,on.FAINT)
	if not on.game.watching:
		var title:="Fair programme" if f else "Choose a fair"
		var action:="fairs"
		if not f and s.has("fair"):
			title="Visit active pavilion"
			action="inspect/"+str(s.fair.site)
		on.button(Rect2(p+Vector2(0,127),Vector2(326,36)),title,action,true,"See the four communities and their invitations","rosette",15)

static func draw(on) -> void:
	var s: Dictionary=on.sim.s
	var frame:=Rect2(on.size/2-Vector2(602,370),Vector2(1204,740))
	var x:=frame.position.x
	var y:=frame.position.y
	on.window(frame,"The island fair")
	Pen.icon(on,"rosette",Vector2(x+281,y+32),40)
	var awarded: int=s.get("fairs",{}).size()
	var guests:=Fair.guests(s)
	on.write("%d / %d benefits earned"%[awarded,guests.size()],x+310,y+40,17,on.GOLD,on.heavy)
	on.button(Rect2(x+923,y+14,203,37),"Island council","council",false,"See villages and return visits","treaty",16)
	on.write("The steward and musician host each fair for %d seconds. Receive iron nails each time and a lasting benefit on your first celebration."%Fair.SECONDS,x+28,y+98,16,on.IVORY)
	for i in guests.size():
		programme(on,guests[i],Vector2(x+24,y+120+i*133))
	on.draw_line(Vector2(x+26,y+660),Vector2(frame.end.x-26,y+660),on.LINE)
	var note:="Select a good to see its supply. A fair can wait for deliveries."
	var f: Dictionary=s.get("fair",{})
	if f:note="Withdraw before the guests set off to return unused goods." if f.stage=="supply" else "The hosts and the visitors will finish their journeys before the next fair."
	on.write(note,x+28,y+703,16,on.FAINT)
	on.button(Rect2(frame.end.x-235,y+676,209,43),"Back to pavilion","close",false,"Inspect the fair pavilion","host",16)

static func programme(on, guest: int, p: Vector2) -> void:
	var sim=on.sim
	var s: Dictionary=sim.s
	var cell: int=on.game.selected
	var event: Dictionary=Fair.EVENTS[guest]
	var f: Dictionary=s.get("fair",{})
	var here: bool=f.get("guest")==guest and f.get("site")==cell
	var held: int=s.get("fairs",{}).get(guest,0)
	var local: bool=guest==s.culture
	var why:=Fair.invitation(s,guest)
	var box:=Rect2(p,Vector2(1156,124))
	on.plate(box,on.GOLD if here else on.LINE)
	on.plate(box.grow(-1),on.JADE if here else on.OCEAN)
	on.plate(Rect2(p+Vector2(9,8),Vector2(111,108)),on.DEEP)
	Pen.miniature(on,"pavilion" if local else "outpost",guest,Rect2(p+Vector2(13,15),Vector2(103,91)))
	Pen.mover(on,Pen.FLAGS,guest,3,p+Vector2(26,41),1.2)
	on.write(event.name,p.x+136,p.y+34,22,on.GOLD,on.display)
	on.write(People.NAMES[guest]+("   ·   Home" if local else "   ·   "+Fair.Atlas.NAMES[Fair.Atlas.CULTURE+guest]),p.x+136,p.y+61,15,on.IVORY,on.heavy)
	var count:="Hosted %d times"%held if held>1 else ("Hosted once" if held else "First invitation")
	on.write(count,p.x+136,p.y+95,15,on.MINT if held else on.FAINT)
	for index in event.cost.size():
		var good: String=event.cost.keys()[index]
		var n: int=event.cost[good]
		var card:=Rect2(p+Vector2(362+108*index,13),Vector2(102,98))
		var hot: bool=on.register(card,"stock/"+good,"Find "+Book.GOODS[good].to_lower()+" and see who needs them")
		on.plate(card,on.JADE if hot else on.INK)
		Pen.icon(on,good,card.position+Vector2(37,34),42)
		on.write("×%d"%n,card.position.x+66,card.position.y+42,18,on.GOLD,on.heavy)
		on.centered(Book.GOODS[good],Rect2(card.position+Vector2(0,61),Vector2(102,26)),14,on.IVORY)
	var left:=p.x+704
	on.write("Benefit earned" if held else "First celebration",left,p.y+29,15,on.MINT if held else on.GOLD,on.heavy)
	on.lines(event.gift,left,p.y+56,213,15,on.IVORY,19)
	var end:=p.x+936
	var action:="host/"+str(guest)
	var title:="Hold fair" if local else "Invite guests"
	var icon:="host"
	var caption:="Here in town" if local else "Ready to visit"
	var partner:=Fair.partner(s,guest)
	if here:
		action="withdraw" if f.stage=="supply" else "close"
		title="Withdraw" if f.stage=="supply" else "See the fair"
		icon=""
		caption=sim.status(cell)
	elif why:
		action="landmark/"+str(partner)
		title="Open Council"
		caption=why
		icon="treaty"
	elif f:
		action=""
		caption="Wait for this fair to finish"
	elif not local and not Fair.route(sim,cell,guest):
		action="landmark/"+str(partner)
		title="See village"
		caption="Reconnect the border watch"
		icon="shield"
	elif not sim.connected(cell) or not sim.open_trip(Fair.G.HOME,cell):
		action=""
		caption="Connect the pavilion to the Hall"
	if action:on.button(Rect2(end,p.y+16,199,44),title,action,not why and not f and icon=="host",caption,icon,16)
	on.lines(caption,end+2,p.y+(83 if action else 53),198,14,on.FAINT if why or not action else on.IVORY,18)
