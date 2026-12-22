extends RefCounted

const Pen = preload("../view/brush.gd")
const Book = preload("../core/catalog.gd")
const Haul = preload("../view/hauling.gd")
const Freight = preload("../view/freight.gd")
const Pack = preload("../view/pack.gd")
const Relay = preload("../core/relay.gd")

static func label(on,p:Dictionary) -> String:
	if p.staff:return on.person_name(p.staff[0])
	return "%d donkeys"%(1+p.train.size()) if p.has("train") else "Pack donkey"

static func status(s: Dictionary,p: Dictionary, alpha := 0.0) -> String:
	if p.job<0:
		if p.wait>0:
			return "Setting down"
		return "Returning to post" if p.velocity else "On duty"
	if not p.loaded:
		return "Going to collect"
	if p.wait:
		return "Loading" if p.mule else "Lifting"
	if p.mule:
		return "On the road"
	if s.freight[p.job].good=="mule":
		return "Taking a donkey"
	return "Carrying together" if Relay.hands(s,p)>1 else "On the road"

static func manifest(s: Dictionary,p: Dictionary) -> Dictionary:
	return Relay.receipt(s,p) if p.job>=0 else p.get("receipt",{})

static func passage(load: Dictionary) -> String:
	return Relay.Atlas.title(load.from)+"  →  "+Book.NAMES[load.to]

static func portrait(on, p: Dictionary, pos: Vector2, hands: int) -> void:
	var culture: int = on.sim.s.culture
	var t: int = int(on.sim.s.tick/3.0)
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
		if hands==1:
			var slot:int=p.staff[0]%Pen.PORTERS.size()
			var f:=Haul.lift(on.sim.s,p,alpha,hands,stride)
			if Freight.Porters.braced(culture,slot,f):
				var rise:=Freight.Porters.step_y(on,culture,slot,f)
				var view:Transform2D=on.get_screen_transform()*base
				base=base.translated_local(Freight.Porters.screen_offset(view,Vector2.ZERO,rise))
		on.draw_set_transform_matrix(base)
		var group:=Freight.formation(Vector2.ZERO,direction,hands)
		Freight.team(on,on.sim.s,alpha,p,Vector2.ZERO,direction,0,stride,group,true)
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
