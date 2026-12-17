extends RefCounted

const Pen = preload("../view/brush.gd")
const Book = preload("../core/catalog.gd")
const Haul = preload("../view/hauling.gd")
const Freight = preload("../view/freight.gd")
const Pack = preload("../view/pack.gd")
const Breaks = preload("../view/breaks.gd")
const Relay = preload("../core/relay.gd")

static func status(s: Dictionary,p: Dictionary, alpha := 0.0) -> String:
	if p.job<0:
		if p.wait>0:
			return "Setting down"
		if Pack.stroke(s,p,alpha)>=0:
			return "Tending the mule"
		var stage := Breaks.action(s,p,alpha)
		if stage>=0:
			return Breaks.description(stage)
		return "Returning to post" if p.velocity else "On duty"
	if not p.loaded:
		return "Going to collect"
	if p.wait:
		return "Loading" if p.mule else "Lifting"
	if p.mule:
		return "Leading the mule"
	if s.freight[p.job].good=="mule":
		return "Taking a mule"
	return "Carrying together" if Relay.hands(s,p)>1 else "On the road"

static func manifest(s: Dictionary,p: Dictionary) -> Dictionary:
	return Relay.receipt(s,p) if p.job>=0 else p.get("receipt",{})

static func passage(load: Dictionary) -> String:
	return Book.NAMES[load.from]+"  →  "+Book.NAMES[load.to]

static func portrait(on, p: Dictionary, pos: Vector2, hands: int) -> void:
	var culture: int = on.sim.s.culture
	var t: int = int(on.sim.s.tick/3.0)
	var stage := Breaks.action(on.sim.s,p,on.game.accumulator/on.sim.STEP)
	if stage>=0:
		Breaks.draw(on,culture,p.staff[0],pos,false,stage,2.0)
		return
	if p.mule or Haul.goods(on.sim.s,p)=="mule":
		Pack.portrait(on,pos,p)
		return
	if p.loaded:
		var ratio:=1.52 if hands==3 else 1.65
		if on.game.modal=="inquiry":
			ratio*=.88
		var base:=Transform2D(0,Vector2.ONE*ratio,0,pos-Vector2(0,8 if hands>1 else 0))
		var alpha: float=on.game.accumulator/on.sim.STEP
		var stride:=Haul.stride(on.sim,p,alpha)
		var direction:=Vector2(1,.5)
		on.draw_set_transform_matrix(base)
		if hands>1:
			var group:=Freight.formation(Vector2.ZERO,direction,hands)
			Freight.team(on,on.sim.s,alpha,p,Vector2.ZERO,direction,0,stride,group,base)
		else:
			var role: int=Pen.PORTERS[p.staff[0]%Pen.PORTERS.size()]
			Pen.person(on,culture,role,0,Pen.Pose.LADEN,stride,Vector2.ZERO)
			Pen.cargo(on,culture,Haul.goods(on.sim.s,p),Vector2.ZERO,direction,stride,role)
		on.draw_set_transform(Vector2.ZERO)
		return
	var scale := 1.65 if hands>1 else 2.0
	for i in range(hands-1,-1,-1):
		var place: Vector2 = pos+Vector2(0 if hands==1 else (-24 if i==1 else (23 if i==2 else 0)),-8 if i>0 else 0)
		if hands==2:
			place.x += 12
		var role: int = Pen.PORTERS[p.staff[i]%Pen.PORTERS.size()]
		Pen.person(on,culture,role,1 if i==2 else 0,Pen.Pose.IDLE,(t+i*3)%8,place,scale)

static func time_since(ticks: int) -> String:
	if ticks<10:
		return "Just now"
	var seconds := floori(ticks/10.0)
	if seconds<60:
		return "%ds ago"%seconds
	return "%dm ago"%floori(seconds/60.0)

static func draw(on, p: Dictionary) -> void:
	var s: Dictionary = on.sim.s
	var box := Rect2(on.size.x-376,226 if on.game.sim.rival else 100,358,441)
	var x := box.position.x
	var y := box.position.y
	var member: Dictionary=s.people[on.game.citizen]
	on.window(box,on.person_name(member.id))
	var hands: int=p.staff.size()
	portrait(on,p,box.position+Vector2(65,148),hands)
	var transport := "On foot" if hands==1 else "Crew of %d"%hands
	if p.mule:
		transport = "Harness   ·   +15% pace" if p.get("harness",false) else "Pack mule"
	on.write(status(s,p,on.game.accumulator/on.sim.STEP),x+123,y+91,19,on.IVORY,on.heavy)
	on.write(transport,x+123,y+116,16,on.GOLD,on.heavy)
	var runs := "1 run" if member.get("trips",0)==1 else "%d runs"%member.get("trips",0)
	on.write(runs+" completed",x+123,y+140,15,on.FAINT)
	var along: float = (p.position-(1.0-on.game.accumulator/on.sim.STEP)*p.velocity)/(p.line.size()-1)
	on.progress_bar(Rect2(x+22,y+160,314,6),along,on.MINT)
	var info := manifest(s,p)
	receipt(on,x,y,info,p.job>=0)
	on.button(Rect2(x+22,y+325,314,44),"Stop following" if on.game.follow else "Follow carrier","follow",on.game.follow)
	places(on,member,x+22,y+378)

static func places(on, member: Dictionary, x: float,y: float) -> void:
	var link: int=member.site
	if member.phase=="watch": link=on.sim.s.guards[member.seat].station
	var road: bool=on.sim.s.posts.has(link)
	var name: String="Flag" if road else ("Visit" if member.phase!="watch" else "Post")
	on.button(Rect2(x,y,100,38),"Home","inspect/"+str(member.home),false,"Visit this home","home",14)
	if road or on.sim.s.sites.has(link):
		on.button(Rect2(x+106,y,100,38),name,"inspect/"+str(link),false,"Go to this assignment","road" if road else "",14)
	elif member.tool:
		on.button(Rect2(x+106,y,100,38),"Tool","equipment/"+member.tool,false,"View the tool chest","tools",14)
	else:
		on.button(Rect2(x+106,y,100,38),"Family","census/"+str(member.home),false,"See this household","",14)
	on.button(Rect2(x+212,y,102,38),"Census","census",false,"All residents   ·   N","person",14)

static func receipt(on, x: float, y: float, info: Dictionary, active: bool) -> void:
	var s: Dictionary=on.sim.s
	if info.is_empty():
		on.write("Waiting for a first load",x+24,y+206,17,on.GOLD,on.heavy)
		on.lines("This post serves both directions. Watch for goods at the flags and workshop doors.",x+24,y+238,304,16,on.IVORY,22)
	else:
		var label := "On this run" if active else "Last run"
		var subtitle := ("Two parcels" if info.loads.size()==2 else "One parcel") if active else time_since(s.tick-info.tick)
		on.write(label,x+23,y+194,16,on.GOLD,on.heavy)
		on.write(subtitle,x+165,y+194,15,on.FAINT,on.normal,on.R,169)
		for i in info.loads.size():
			var item: Dictionary = info.loads[i]
			var row: float = y+(216 if info.loads.size()==2 else 240)+55*i
			Pen.icon(on,item.good,Vector2(x+43,row+11),36)
			on.write(Book.GOODS[item.good],x+72,row+4,16,on.IVORY,on.heavy)
			if s.freight.has(item.order):
				on.button(Rect2(x+235,row-16,99,26),"Follow  ›","parcel/"+str(item.order),false,"Follow this parcel through every flag","",14)
			var route := passage(item)
			var pt := 14 if on.length_of(route,15)>259 else 15
			on.write(route,x+72,row+25,pt,on.FAINT)
