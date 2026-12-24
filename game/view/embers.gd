extends RefCounted

const Fire=preload("../core/fire.gd")
const Plans=preload("../core/blueprints.gd")
const Frames=preload("frames.gd")
const Breeze=preload("breeze.gd")
const Hearth=preload("hearth.gd")
const Blaze=preload("../art/blaze_atlas.gd")

# Roots in the charred beams of the ruin, back to front. The smaller
# fires along the broken walls run out before the central timbers.
const CENTRE:=Vector3(-7,-12,1.08)
const TIMBERS:=[Vector3(23,-22,.72),Vector3(-36,-17,.57),CENTRE,
	Vector3(17,-13,.49),Vector3(0,2,.37)]
# Ends of the blackened beams in ruins.png, relative to the ground pivot.
const COALS:=[Vector4(-48,-14,-26,-16),Vector4(-46,-33,-17,-21),
	Vector4(16,-14,35,-34),Vector4(-22,-2,9,4),Vector4(-12,-11,11,-15)]

# Interpolate only the heat. Let smoke and sparks rise at their usual
# speed even while rain is taking several ticks of heat in a single step.
static func progress(s:Dictionary,fire:Dictionary,fraction:float) -> float:
	var age:=Fire.age(fire,s.tick)
	if age>=Fire.FLAMES:return age+fraction
	var step:=mini(Fire.FLAMES-age,1+Fire.dousing(s,s.tick+1))
	return age+step*fraction

# Leave a last small flame on the central beam. Fade it over the last
# few ticks so that the timber still looks alight until the changeover.
static func strength(age:float) -> float:
	var spent:=age/Fire.FLAMES
	var flame:=(1.-.3*smoothstep(0.,.78,spent))*(1.-.7*smoothstep(.65,1.,spent))
	return flame*(1.-smoothstep(Fire.FLAMES-12,Fire.FLAMES,age))

static func draw(on,p:Vector2,cell:int) -> void:
	var s:Dictionary=on.model.s
	var fire:Dictionary=s.burns[cell]
	var age:=progress(s,fire,on.fraction)
	var k:=.43+.13*Plans.size_of(fire.kind)
	var heat:=1.-smoothstep(Fire.FLAMES,Fire.CLEAR,age)
	var blaze:=strength(age)
	var t:float=(s.tick-fire.start+on.fraction)*Fire.Calendar.REAL_SECONDS/Fire.Calendar.HZ
	var rain:=Fire.Calendar.rainfall(s.seed,on.elapsed,Fire.Climate.year(s))
	var wind:=Breeze.force(s.seed,p,on.elapsed)
	var way:=signf(Breeze.heading().x)
	var light:Color=on.modulate
	var lit:=Color(1./light.r,1./light.g,1./light.b)
	var stone:=Color("84787d").lerp(Color("ffb278"),blaze*(.92+.08*sin(t*9.+cell)))
	# Fill the gap below the fallen beams with ash from the back wall.
	var ash:=Color("796470").lerp(Color("ff773a"),blaze)
	on.draw_texture_rect_region(on.RUINS,Rect2(p+Vector2(-10,-19)*k,Vector2(40,24)*k),Rect2(90,78,64,34),ash)
	on.draw_texture_rect(on.RUINS,Rect2(p-Vector2(91,89)*k,Vector2(182,129)*k),false,stone)

	# Furnace smoke gives way to short, pale wisps as rain hits the coals.
	var steam:=rain*heat*smoothstep(0.,80.,fire.get("soaked",0))
	for i in 3:
		var frame:=posmod(floori(t*(9.+i))+cell*7+i*21,64)
		var vapour:=i==2
		var amount:=steam if vapour else (.73*blaze+.27*heat)*(1.-.76*rain)
		if amount<=0.:continue
		var tone:=Hearth.Kind.STEAM if vapour else Hearth.Kind.FURNACE
		var mouth:=p+Vector2([16,-18,0][i],-12.-blaze*21.)*k
		Frames.matrix(on,Transform2D(Vector2(way,0),Vector2(-way*wind*Hearth.BENT,1.-wind*.25),mouth))
		var scale:=k*(2.5 if vapour else 1.65+1.8*blaze)
		var tint:=Color.WHITE if vapour else Color("73637a").lerp(Color.WHITE,1.-blaze)
		Frames.draw(on,Hearth.PLUMES,tone*64+frame,Vector2.ZERO,scale,Color(tint,amount))
	Frames.transform(on,Vector2.ZERO)

	for i in TIMBERS.size():
		var timber:Vector3=TIMBERS[i]
		var power:=blaze-(CENTRE.z-timber.z)*.44
		if power<=0.:continue
		var foot:=p+Vector2(timber.x,timber.y)*k
		var height:=power*(1.-.29*rain)
		var flip:=1. if i%2 else -1.
		Frames.matrix(on,Transform2D(Vector2(flip*pow(power,.72),0),Vector2(-way*wind*height*.34,height),foot))
		var frame:=posmod(floori(t*(14.+i))+cell*11+i*23,Blaze.PER_BANK)
		Frames.draw(on,Blaze,frame,Vector2.ZERO,k*timber.z,Color(lit,smoothstep(0.,.11,power)))
	Frames.transform(on,Vector2.ZERO)
	coals(on,p,k,t+cell,lit,heat,blaze*(1.-rain),way,wind)

static func coals(on,p:Vector2,k:float,t:float,lit:Color,heat:float,blaze:float,way:float,wind:float) -> void:
	# Coals stay on the black timbers even after the last spark has risen.
	for i in COALS.size():
		var beam:Vector4=COALS[i]
		var start:=Vector2(beam.x,beam.y)
		var end:=Vector2(beam.z,beam.w)
		for j in 6:
			var a:=i*8.34+j*3.71
			var glow:=.5+.5*sin(t*2.7+a)
			var v:=start.lerp(end,(j+.5+.36*sin(a))/6.)
			var point:=(p+v*k).round()
			var color:=Color("b12a12").lerp(Color("ffcc55"),glow*glow)
			color.a=heat*(.28+.72*glow)
			on.draw_circle(point,1.6,Color(1.,.18,.03,color.a*.27)*lit)
			on.draw_rect(Rect2(point,Vector2.ONE),color*lit)
	if blaze<=0.:return
	for i in 10:
		var a:=i*8.34
		var up:=fposmod(t*(.54+.03*i)+a,1.)
		var v:=Vector2(sin(a)*37.,-9.)
		v+=Vector2(way*(9.+wind*43.)*up*up+sin(5.*t+a)*3.,-up*104.)
		var color:=Color("fff19a").lerp(Color("ff6d17"),up)
		color.a=blaze*sin(PI*up)
		on.draw_rect(Rect2((p+v*k).round(),Vector2(1,2)),color*lit)
