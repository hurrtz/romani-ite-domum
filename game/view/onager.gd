extends RefCounted

const Siege=preload("../core/catapult.gd")
const Lens=preload("lens.gd")
const RIM:=Color("281924")
const IRON:=Color("584d57")
const WOOD:=Color("985032")
const LIGHT:=Color("eaa157")

# A torsion engine with two axles. Mirroring the beam coordinates rather
# than the canvas keeps the highlights on the sunlit side of both models.
static func beam(on,a:Vector2,b:Vector2,k:float) -> void:
	on.draw_line(a,b,RIM,k*5.)
	on.draw_line(a,b,WOOD,k*3.)
	on.draw_line(a-Vector2(0,k),b-Vector2(0,k),LIGHT,k)

static func stone(on,p:Vector2,k:float) -> void:
	on.draw_circle(p,4.*k,RIM)
	on.draw_circle(p,k*3.,Color("837e85"))
	on.draw_circle(p-Vector2.ONE*k,1.8*k,Color("d9d3ba"))

static func engine(on,p:Vector2,k:float,aim:float,progress:float,loaded:bool,phase:=0.) -> void:
	var d:=Vector2(aim,1)*k
	on.draw_line(p+d*Vector2(-19,0),p+d*Vector2(25,0),Color("2d1f3166"),8*k)
	if progress==0.:
		for i in 3:beam(on,p+d*Vector2(-13,-3*i),p+d*Vector2(10,1-3*i),k)
		return
	for side in [Vector2(6,-6),Vector2.ZERO]:
		var a:Vector2=p+d*side
		beam(on,a+d*Vector2(-19,-6),a+d*Vector2(19,-6),k)
		for x in [-12,13]:
			var hub:=a+d*Vector2(x,-5)
			for ring in [[5.6,RIM],[4.,LIGHT],[3.,WOOD],[1.9,IRON],[1.,Color("edcc88")]]:
				on.draw_circle(hub,k*ring[0],ring[1])
		if progress<.35:continue
		var head:=a+d*Vector2(9,-23)
		beam(on,a+d*Vector2(-9,-7),head,k)
		beam(on,a+d*Vector2(13,-6),head,k)
		on.draw_circle(head,1.4*k,RIM)
		if side!=Vector2.ZERO and progress>=.72:
			var axle:=p+d*Vector2(5,-11)
			var tip:=axle+Vector2(-28.,-5.).rotated(1.34*phase)*d
			on.draw_line(p+d*Vector2(-15,-8),tip,Color("582e23"),k)
			beam(on,axle,tip,k)
			on.draw_circle(tip,5*k,RIM)
			on.draw_circle(tip,3.8*k,LIGHT)
			if loaded:stone(on,tip-Vector2(0,2*k),k)
	if progress>=.72:
		beam(on,p+d*Vector2(9,-23),p+d*Vector2(15,-29),k)
		for j in 4:on.draw_line(p+d*Vector2(2+j,-13),p+d*Vector2(1+j,-7),Color("ffe59a"),k*.8)

static func yard(on,cell:int,p:Vector2,enemy:bool) -> void:
	var s:Dictionary=on.model.s
	var mount:Dictionary=s.landmarks[cell].battery if enemy else s.sites[cell].engine
	var offset:=Vector2(46,8) if enemy else Vector2(-56,15)
	var phase:=clampf(float(mount.ready-s.tick-on.fraction)/Siege.RELOAD,0.,1.)
	var stocked:bool=mount.stone>0 if enemy else on.model.amount(cell,"stone")>0
	engine(on,p+offset,.93,-1. if enemy else 1.,1. if enemy else float(mount.work)/Siege.BUILD,stocked and not phase,smoothstep(0.,.86,phase))

static func position(s:Dictionary,shot:Dictionary,t:float) -> Vector2:
	var a:=Lens.ground(s,shot.source)+(Vector2(44,-29) if shot.enemy else Vector2(-54,-21))
	var b:=Lens.ground(s,shot.impact)-Vector2(0,21 if shot.impact==shot.target else 0)
	return a.lerp(b,t)-Vector2(0,4.*t*(1.-t)*clampf(a.distance_to(b)*.31,55,165))

static func shots(on) -> void:
	var s:Dictionary=on.model.s
	for shot in s.get("shots",[]):
		var age:float=s.tick-shot.start+on.fraction
		if s.sight.get(shot.source)!=Siege.Vision.HERE and s.sight.get(shot.impact)!=Siege.Vision.HERE:continue
		var t:=minf(age/Siege.FLIGHT,1.)
		var p:=position(s,shot,t)
		if age<Siege.FLIGHT:
			for i in range(1,5):on.draw_circle(position(s,shot,maxf(0,t-i*.01)),3.-i*.5,Color("ffeac67c"))
			stone(on,p,1.38)
		else:
			var hit:float=(age-Siege.FLIGHT)/Siege.IMPACT
			for i in 11:
				var v:=Vector2.from_angle(PI*(1.+i*.1))*hit*(22.+i%3*9.)
				var dust:=Color("ba9b7e") if i%2 else Color("f5d399")
				on.draw_circle(p+v+Vector2(0,16.*hit*hit),3.+hit*6.,Color(dust,1.-hit))
