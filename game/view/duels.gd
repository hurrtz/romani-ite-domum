extends RefCounted

const SHEET = preload("../art/duel_atlas.gd")
const Duel = preload("../core/duel.gd")
const Fallen = preload("fallen.gd")
const Skirmish = preload("../core/skirmish.gd")
const Guard = preload("../core/garrison.gd")
const Pen = preload("brush.gd")
const SPARK := Color("fff0b0")
const WOUND := Color("ff8a5c")
# Half the way between two fencers: a blade that reaches out meets the shield.
const APART := 15.0
static func figure(on, people: int, role: int, side: int, clip: String, frame: int, point: Vector2, size := 1.0) -> void:
	var move := (role%Pen.WATCH.size())*SHEET.CLIPS.size()+SHEET.CLIPS.find(clip)
	Pen.Frames.draw(on,SHEET,people*SHEET.PER_BANK+(move*2+int(side>0))*SHEET.BEATS+clampi(frame,0,SHEET.BEATS-1),point,size)

static func burst(on, at: Vector2, age: float, color: Color, size: float) -> void:
	if age<0 or age>2.4:return
	var fade := Color(color,1.-age/2.6)
	for i in 6:
		var ray := Vector2.from_angle(i*TAU/6+.4)*Vector2(1,.8)
		on.draw_line(at+ray*(1+age*size*.4),at+ray*(2+size*.5+age*size*.7),fade,1.)
	if age<.9:on.draw_circle(at,size*.35,Color.WHITE)

# → the clip and frame of the one who fights on a side, from the first blow
# on. After the last one the loser belongs to fallen.gd.
static func stance(fight: Dictionary, beat: Vector2, side: int) -> Array:
	if beat.x>=fight.blows.size():return ["cheer",int(beat.y)%8]
	var blow: Dictionary = fight.blows[int(beat.x)]
	if blow.by==side:return [blow.stroke,int(beat.y)]
	return ["hit" if blow.answer=="yield" else blow.answer,int(beat.y)]

# The rank of a soldier, over the head.
static func beads(on, p: Vector2, rank: int, size:=1.) -> void:
	for i in rank:
		var bead := p+Vector2(3*i+1-1.5*rank,-44*size)
		on.draw_rect(Rect2(bead.round(),Vector2(2,3)),Color("6c351d"))
		on.draw_rect(Rect2(bead.round(),Vector2(1,2)),Color("fff0a0"))

static func contact(on, ground: Vector2, fight: Dictionary, beat: Vector2, size: float) -> void:
	if beat.x<0 or beat.x>=fight.blows.size():return
	var blow: Dictionary = fight.blows[int(beat.x)]
	var age := beat.y-Duel.CONTACT
	var spot := ground+Vector2(-blow.by*5.5,-13 if blow.stroke=="chop" else -11)*size
	match blow.answer:
		"block","parry":burst(on,spot,age,SPARK,4.*size)
		"hit","yield":burst(on,spot+Vector2(-blow.by*5,0)*size,age,WOUND,6.*size)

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
		var at := ground+Vector2(side*APART*size,0)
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
				Pen.person(on,origin,Pen.WATCH[face%Pen.WATCH.size()],way,Pen.Pose.WALK,int(age*1.3)%8,at+Vector2(side*(1.-u)*60,0),2.)
			else:figure(on,origin,face,side,"ready",int(age)%8,at,2.)
			continue
		var pose := stance(fight,beat,side)
		figure(on,origin,face,side,pose[0],pose[1],at,2.)
	contact(on,ground,fight,beat,size)
