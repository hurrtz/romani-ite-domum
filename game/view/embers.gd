extends RefCounted

const Fire=preload("../core/fire.gd")
const Plans=preload("../core/blueprints.gd")
const BLAZE:=[Color("d73a1ada"),Color("ff831a"),Color("ffe044"),Color("fff5a2")]

# Each strip rises from a jagged fuel bed. Sample the same gust at
# successive heights, with a delay for the heat reaching the tip.
static func tongue(on,p:Vector2,k:float,h:float,t:float) -> void:
	for y in 13:
		var u:=y/13.
		var a:=t-y*.46
		var sway:=u*(4.+12.*sin(a*.55)+7.*sin(a))
		var at:=p+Vector2(sway,-u*h)*k
		var width:=(1.-u)*(9.+3.*sin(a))+.7
		for i in 4:
			var r:=(width-i*2.7)*k
			if r<=0.:break
			on.draw_rect(Rect2((at-Vector2(r,0)).round(),Vector2(ceilf(r*2),ceilf(h*k/13.)+1)),BLAZE[i])

static func draw(on,p:Vector2,cell:int) -> void:
	var fire:Dictionary=on.model.s.burns[cell]
	var age:=Fire.age(fire,on.model.s.tick)+float(on.fraction)
	var t:=floorf((on.model.s.tick+on.fraction-fire.start)*6.)/6.
	var k:=.43+.13*Plans.size_of(fire.kind)
	var heat:=clampf(1.-age/Fire.CLEAR,0.,1.)
	var blaze:=clampf((Fire.FLAMES-age)/50.,0.,1.)
	var cinder:=Color("847073").lerp(Color("ffb274"),blaze)
	on.draw_texture_rect(on.RUINS,Rect2(p-Vector2(91,89)*k,Vector2(182,129)*k),false,cinder)
	for i in 14:
		var u:=fposmod(.054*t+i*.38197,1.)
		var drift:=Vector2(sin(i*12.+u*4.)*24.+u*u*51.,-26.-122.*u)
		var ink:=Color("3c3036").lerp(Color("958688"),u)
		ink.a=(1.-u)*(.56*blaze+.13*heat)
		on.draw_circle((p+drift*k).round(),k*(11.+u*20.),ink)
	for i in 44:
		var a:=i*8.34
		var glow:=.5+.5*sin(t*.71+a)
		var v:=Vector2(sin(a)*49.,cos(a*3.1)*16.-8.)
		if i<18 and blaze>0.:
			var up:=fposmod(t*.13+.26*i,1.)
			v+=Vector2(up*20.+sin(t+i)*4.,-up*95.)*blaze
		var color:=Color("e84414").lerp(Color("fff097"),glow)
		color.a=minf(1.,heat*4.)
		on.draw_rect(Rect2((p+v*k).round(),Vector2(2,2)),color)
	if blaze<=0.:return
	for i in 13:
		var x:=(i*5%13-6)*8.
		var phase:=t*2.3+i*8.17
		var h:=(75.-absf(x)*.79+16.*sin(phase*.5)+5.*sin(phase))*blaze
		tongue(on,p+Vector2(x,i*2.3-29.)*k,k,maxf(2.,h),phase)
