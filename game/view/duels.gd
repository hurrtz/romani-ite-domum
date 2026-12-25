extends RefCounted

const SHEET = preload("../art/duel_atlas.gd")
const Duel = preload("../core/duel.gd")
const Fallen = preload("fallen.gd")
const Skirmish = preload("../core/skirmish.gd")
const Guard = preload("../core/garrison.gd")
const Pen = preload("brush.gd")
const MARCH = preload("../art/marching_atlas.gd")
# A pixel of the drawing on the ground, and half the way between two fencers:
# a blade that reaches out meets the shield.
const DOT := Pen.Frames.SMALL/SHEET.DENSITY
const APART := SHEET.GAP*.5*DOT
# How high each stroke lands.
const HEIGHT := {"cut":16.,"thrust":11.,"sweep":7.5,"bash":12.}
const SPARKS := [Color("fff6c8"),Color("ffd66a"),Color("ff9a3a")]
const CHIPS := [Color("e8c48a"),Color("a9743f"),Color("6b4326")]
const BLOOD := [Color("b3202a"),Color("8a1620"),Color("6e1119")]
const DUST := Color("d9c79a")
const FLASH := Color("fff8dc")

static func picture(people: int, role: int, side: int, clip: String, frame: int) -> int:
	return people*SHEET.PER_BANK+((role%Pen.WATCH.size())*2+int(side>0))*SHEET.COLUMNS+SHEET.START[clip]+clampi(frame,0,SHEET.COUNT[clip]-1)

static func figure(on, people: int, role: int, side: int, clip: String, frame: int, point: Vector2, size := 1.0) -> void:
	Pen.Frames.draw(on,SHEET,picture(people,role,side,clip,frame),point,size)

# Somebody of the watch on the way, the shield on the arm.
static func marcher(on, people: int, role: int, direction: int, frame: int, point: Vector2, size := 1.0) -> void:
	Pen.Frames.draw(on,MARCH,people*MARCH.PER_BANK+(role%Pen.WATCH.size())*64+direction*8+frame%8,point,size)

# How far a clip is after this many ticks of the round, in pictures.
static func along(clip: String, ticks: float) -> int:
	return floori(ticks/Duel.SECOND*SHEET.RATE[clip]+.001)

# On guard: they watch each other or feel for an opening. Both clips begin
# and end in the position every stroke begins and ends in.
static func guard(ticks: float, which: int) -> Array:
	var clip: String = ["ready","prowl"][posmod(which,2)]
	return [clip,along(clip,ticks)%SHEET.COUNT[clip]]

# → the clip and frame of the one who fights on a side. After the deadly
# blow the loser belongs to fallen.gd.
static func stance(fight: Dictionary, beat: Vector2, side: int) -> Array:
	if beat.x<0:return guard(beat.y,int(side>0)+int(fight.winner>0))
	var i := int(beat.x)
	var blow: Dictionary = fight.blows[i]
	var clip: String = blow.stroke if blow.by==side else blow.answer
	var frame := along(clip,beat.y)
	if frame<SHEET.COUNT[clip]:return [clip,frame]
	var rest: float = beat.y-SHEET.COUNT[clip]*Duel.SECOND/SHEET.RATE[clip]
	if i==fight.blows.size()-1:return ["cheer",along("cheer",rest)]
	return guard(rest,i+int(side>0))

# Whoever is pushed with the shield gives ground and the other one follows:
# how far the two are from where they began.
static func drift(fight: Dictionary, beat: Vector2, side: int) -> float:
	var way := 0.
	for i in int(beat.x)+1:
		var blow: Dictionary = fight.blows[i]
		if blow.stroke!="bash":continue
		var clip: String = "bash" if blow.by==side else "shoved"
		if i<int(beat.x) or along(clip,beat.y)>=SHEET.COUNT[clip]:way -= blow.by*SHEET.PUSH*DOT
	return way

# The rank of a soldier, over the head.
static func beads(on, p: Vector2, rank: int, size:=1.) -> void:
	for i in rank:
		var bead := p+Vector2(3*i+1-1.5*rank,-44*size)
		on.draw_rect(Rect2(bead.round(),Vector2(2,3)),Color("6c351d"))
		on.draw_rect(Rect2(bead.round(),Vector2(1,2)),Color("fff0a0"))

# Whatever flies off when a blow lands: from there, one way or all round,
# down to the ground. Each piece always flies the same way.
static func shower(on, from: Vector2, floor: float, age: float, colors: Array, count: int, way: Vector2, spread: float, size: float, life: float, seed: int) -> void:
	if age<0 or age>life:return
	var t := age*.1
	for i in count:
		var roll := absi(hash(seed*31+i))
		var turn := ((roll%101)/100.-.5)*spread
		var speed := (.45+((roll/101)%100)/100.*.8)
		var v := way.rotated(turn)*speed
		var at := from+Vector2(v.x*t,v.y*t+95.*t*t)*size
		var low := floor+((roll/10103)%7-3)*.6*size
		at.y = minf(at.y,low)
		var color: Color = colors[(roll/707)%colors.size()]
		color.a = clampf((life-age)/(life*.35),0.,1.)
		var side := (1.2 if (roll/77)%3 else 1.8)*size
		on.draw_rect(Rect2(at-Vector2(side,side)*.5,Vector2(side,side)),color)

# Dust from under the boots or from under somebody who falls.
static func dust(on, at: Vector2, age: float, wide: float, size: float, seed: int) -> void:
	if age<0 or age>7.:return
	var u := age/7.
	for i in 7:
		var roll := absi(hash(seed*17+i))
		var x := ((roll%101)/100.-.5)*wide*(.7+u*.8)
		var up := (1.5+((roll/101)%100)/100.*4.)*sqrt(u)
		var r := (1.3+((roll/777)%3)*.5)*(.7+u)
		on.draw_circle(at+Vector2(x,-up-r*.4)*size,r*size,Color(DUST,.34*(1.-u)))

static func contact(on, ground: Vector2, fight: Dictionary, beat: Vector2, size: float) -> void:
	if beat.x<0:return
	var i := int(beat.x)
	var blow: Dictionary = fight.blows[i]
	# In tenths of a second of the movement.
	var age := (beat.y-Duel.CONTACT)*10./Duel.SECOND
	var middle := ground+Vector2(drift(fight,Vector2(beat.x,0.),1),0)*size
	var way: float = -blow.by
	# The boots of the one who steps in and of the one who is thrown back.
	if blow.stroke=="bash":dust(on,middle+Vector2(way*20.,0)*size,age-1.,16.,size,i+5)
	elif blow.answer in ["high","low"]:dust(on,middle+Vector2(way*20.,0)*size,age-.6,9.,size,i+11)
	if blow.answer=="fall":dust(on,middle+Vector2(way*(APART+11.),1.)*size,age-7.5,30.,size,i+3)
	if blow.answer=="dodge":return
	var spot := middle+Vector2(way*(SHEET.MEET-SHEET.GAP*.5)*DOT,-HEIGHT[blow.stroke])*size
	if blow.stroke=="bash":spot.x = middle.x+way*4.*size
	var floor := ground.y+1.*size
	match blow.answer:
		"parry":shower(on,spot,floor,age,SPARKS,9,Vector2(way*26.,-34.),2.6,size,5.,i+fight.blows.size())
		"high","low":
			shower(on,spot,floor,age,CHIPS,4,Vector2(-way*20.,-24.),2.,size*.8,7.,i+20)
			shower(on,spot,floor,age,SPARKS,3,Vector2(-way*24.,-30.),2.4,size*.8,3.,i+30)
		"shoved":shower(on,spot,floor,age,CHIPS,5,Vector2(0.,-30.),4.,size*.8,7.,i+40)
		"hit","fall":shower(on,spot+Vector2(way*6.,0)*size,floor,age,BLOOD,7 if blow.answer=="fall" else 5,Vector2(way*22.,-22.),1.7,size*.85,9.,i+50)
	if age>=0. and age<1.:
		on.draw_rect(Rect2(spot-Vector2(2.,.5)*size,Vector2(4.,1.)*size),FLASH)
		on.draw_rect(Rect2(spot-Vector2(.5,2.)*size,Vector2(1.,4.)*size),FLASH)

# The grass where two have fought is trodden down to the earth, more with
# every step and most of all under the boots of either.
const TRODDEN := [Color("5a5028"),Color("77643a"),Color("967c48"),Color("6b5a30")]
static func trodden(on, ground: Vector2, much: float, seed: int) -> void:
	for i in int(260*clampf(much,0.,1.)):
		var roll := absi(hash(seed*131+i))
		var out := sqrt((roll%997)/997.)
		var middle := ground+Vector2([-APART,APART,0.][i%3],0)
		var at := middle+Vector2.from_angle((roll/997)%628*.01)*Vector2(16.,6.)*out
		var color: Color = TRODDEN[(roll/31)%4]
		color.a = .95*(1.1-out*.75)
		on.draw_rect(Rect2((at-Vector2(1,0)).round(),Vector2(1+(roll/7)%3,1)),color)

# The battle for the two Halls has no place on either island. The window of
# the race shows the two who fight, twice as large as they are made.
static func strip(on, box: Rect2, sides: Array, m: Dictionary, fraction: float) -> void:
	on.draw_rect(box,Color("26413b"))
	on.draw_rect(Rect2(box.position+Vector2(0,box.size.y-26),Vector2(box.size.x,26)),Color("4b6a3a"))
	on.draw_line(box.position+Vector2(0,box.size.y-26),box.position+Vector2(box.size.x,box.size.y-26),Color("7d964c"),2.)
	if not m.fight.duels:return
	var d: Dictionary = m.fight.duels[0]
	var age: float = m.started+m.elapsed+fraction-d.since
	var fight := Skirmish.plan(sides[0],sides[1],d)
	var beat := Duel.beat(fight,age)
	var size := 2./Pen.Frames.SMALL
	var ground := (box.position+Vector2(box.size.x*.5,box.size.y-9)).round()
	for side in [-1,1]:
		var who: Dictionary = sides[int(side>0)]
		var g: Dictionary = who.guards[d["a" if side<0 else "b"]]
		var at := ground+Vector2(side*APART+drift(fight,beat,side),0)*size
		var origin: int = g.get("origin",who.s.culture)
		var face := Guard.identity(who.s,g)
		if side!=fight.winner and age>=Duel.deadly(fight):
			Pen.Frames.draw(on,SHEET,Fallen.fall(origin,face,side,Fallen.clip_frame(age-Duel.deadly(fight))),at,2.)
			continue
		if beat.x<0:
			# The winner of the last duel is still there, the other one steps up.
			var u := 1. if d["from" if side<0 else "out"].is_finite() else clampf(age/11.,0,1)
			if u<1.:
				var way := Pen.Face.RIGHT if side<0 else Pen.Face.LEFT
				Pen.Frames.draw(on,MARCH,origin*MARCH.PER_BANK+(face%Pen.WATCH.size())*64+way*8+int(age*1.3)%8,at+Vector2(side*(1.-u)*60,0),2.)
				continue
		var pose := stance(fight,beat,side)
		figure(on,origin,face,side,pose[0],pose[1],at,2.)
	contact(on,ground,fight,beat,size)
