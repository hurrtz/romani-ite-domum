extends RefCounted

const Atlas = preload("../core/landmarks.gd")
const Exchange = preload("../core/exchange.gd")
const March = preload("march.gd")
const Pen = preload("brush.gd")
const Pack = preload("pack.gd")
const Way = preload("walkway.gd")
const GOLD := Color("ffd66b")

static func animal(on, p: Vector2, goods: Array, dir: int, f: int, scale := .96) -> void:
	Pen.mover(on,Pen.MULES,dir,f,p,scale)
	var saddle := Pack.anchor(p,{"scale":scale},Pack.KNOT.SADDLE[24*dir+f],on)
	for i in goods.size():
		var offset := Vector2(9*(i-.5*(goods.size()-1)),-3 if i==0 else 0) if goods.size()>1 else Vector2.ZERO
		Pen.parcel(on,goods[i],saddle+offset)

static func traveller(on, p: Vector2, m: Dictionary, v: Vector2, index: int) -> void:
	var walking := not v.is_zero_approx()
	if not walking:
		var arriving: bool = March.Party.distance(m,on.fraction)>(m.route.size()-1)*.5
		v = March.approach(m,arriving)*(-1 if m.stage=="back" else 1)
	var dir:=Pack.view(v)
	var f := int(on.elapsed*12+index*2)%8 if walking else Pack.rest(on.model.s.tick+on.fraction)
	if index==0:
		var frame := f if walking else int(on.elapsed*4)%8
		on.draw_line(p-Vector2(7,0),p+Vector2(7,0),Color("32223577"),4)
		Pen.person(on,on.model.s.culture,Pen.dressed("caravan",17),Pen.Face.of(v),Pen.Pose.WALK if walking else Pen.Pose.IDLE,frame,p)
		var pin := p+Vector2(0,-46+sin(on.elapsed*3))
		Pen.icon(on,"caravan",pin,15)
	else:
		var goods: Array = m.pack.keys()
		goods.erase("mule")
		# The hoofs keep to the ground they cover.
		var scale := .96 if index==1 else .82
		if walking:f=posmod(Way.beat(m.route,March.Party.distance(m,on.fraction),m.stage=="back",Pack.round_of(scale))+index*2,8)
		animal(on,p,goods if index==1 else [],dir,f,scale)

static func haul(on, start: Vector2, end: Vector2, w: float, good: String) -> void:
	var arc := 24*sin(PI*w)
	Pen.parcel(on,good,start.lerp(end,w)-Vector2(0,arc))

static func meet(on, p: Vector2, m: Dictionary, e: Dictionary, t: float) -> void:
	var f := int(t*8)%8
	var order := Exchange.deal(e)
	var home: int = on.model.s.culture
	var away: int = e.id-Atlas.CULTURE
	var sign_x := signf(March.approach(m,true).x)
	var face := 1 if sign_x<0 else 0
	var mule := p+March.meeting(m,1,false)
	var saddle := mule-Vector2(0,23)
	var sender := p+March.meeting(m,0,false)
	var merchant := p+Vector2(sign_x*(42-23*smoothstep(0,.92,t)+23*smoothstep(5,6,t)),18)
	var receive := merchant-Vector2(sign_x*6,15)
	var deliver := sender+Vector2(-sign_x*5,-15)
	var outbound: Array = order.send.keys()
	var loads := []
	for i in outbound.size():
		if t<.58+i:
			loads.append(outbound[i])
	var returning: String = order.bring.keys().front()
	if t>=4.76 and returning!="mule":
		loads = [returning]
	animal(on,mule,loads,8+face,Pack.rest(on.model.s.tick+on.fraction))
	# A second animal leaves the host with the trader on a livestock order.
	if returning=="mule":
		var u := smoothstep(2.51,5.94,t)
		var spot := (p+Vector2(sign_x*61,14)).lerp(p+March.meeting(m,2,true),u)
		spot.y += 10*sin(PI*u)
		animal(on,spot,[],9-face,f if u>0 and u<1 else Pack.rest(on.model.s.tick+on.fraction+3.),.82)
	var greet := t<.58 or t>4.8
	var load_mule := (t>=.48 and t<1.10) or (t>=1.55 and t<2.10) or (returning!="mule" and t>=4.05 and t<4.8)
	Pen.person(on,home,Pen.dressed("caravan",17),1-face if load_mule else face,Pen.Pose.GREET if greet else Pen.Pose.STIR,f,sender)
	var view:=face if t>5 else 1-face
	var walking:=t<.92 or t>5
	Pen.person(on,away,Pen.dressed("caravan",14),view+(Pen.Face.RIGHT if walking else 0),Pen.Pose.WALK if walking else Pen.Pose.STIR,f,merchant)
	for i in outbound.size():
		var age := t-(.58+i)
		if age<0 or age>=1.12:
			continue
		if age<.52:
			haul(on,saddle,deliver,age/.52,outbound[i])
		else:
			haul(on,deliver,receive,(age-.52)/.6,outbound[i])
	if returning!="mule" and t>=3.51 and t<4.76:
		if t<4.09:
			haul(on,receive,deliver,(t-3.51)/.58,returning)
		else:
			haul(on,deliver,saddle,(t-4.09)/.67,returning)
	if t>4.76:
		for i in 5:
			var a := (t-4.76)*PI*.6+i*.63
			var spark := p+Vector2(19*sin(a),-15-absf(cos(a))*22)
			on.draw_rect(Rect2(spark.round(),Vector2(2,2)),GOLD)
