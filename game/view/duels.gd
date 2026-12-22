extends RefCounted

const SHEET = preload("../art/duel_atlas.gd")
const Lens = preload("lens.gd")
const Duel = preload("../core/duel.gd")
const Party = preload("../core/expedition.gd")
const Siege = preload("../core/siege.gd")
const Atlas = preload("../core/landmarks.gd")
const Guard = preload("../core/garrison.gd")
const Pen = preload("brush.gd")
const INK := Color("342734")
const SPARK := Color("fff0b0")
const WOUND := Color("ff8a5c")
# Half the way between two fencers: a blade that reaches out meets the shield.
const APART := 15.0
# Open ground in front of the village, nearest first, and the points of it
# that both sides stand on.
const GROUNDS := [Vector2(0,56),Vector2(0,83),Vector2(-48,56),Vector2(48,56),Vector2(-48,83),Vector2(48,83),Vector2(-80,28),Vector2(80,28)]
const REACH := [Vector2.ZERO,Vector2(-28,0),Vector2(28,0),Vector2(-56,0),Vector2(56,0)]

static func arena(s: Dictionary, cell: int) -> Vector2:
	if not s:return GROUNDS[0]
	var best := -1
	var ground: Vector2 = GROUNDS[0]
	for spot in GROUNDS:
		var free := 0
		for step in REACH:
			var n := Lens.pick(Lens.pos(cell)+spot+step)
			if not s.land.has(n):free -= 3
			elif s.land[n]=="" and not s.sites.has(n):free += 1
		if free>best:
			best = free
			ground = spot
	return ground

# The rest of a side waits in files behind the one who fights. Rank 0 fights.
static func slot(side: int, rank: int, count: int) -> Vector2:
	if rank==0:return Vector2(side*APART,0)
	var deep := 3 if count<=10 else 5
	var row := (rank-1)%deep
	var file := floori((rank-1)/float(deep))
	var from := row-(deep-1)*.5
	return Vector2(side*(33+file*13+3*absf(from)),from*(11 if deep==3 else 8))

static func line(s: Dictionary, m: Dictionary, e: Dictionary, side: int) -> Array:
	var arms := Party.ranks(s,m.crew) if side<0 else Party.defenders(e)
	return arms[0]+arms[1]

# Where a guard of ours stands before the first duel and after the last. The
# party leaves from there, so a last defeat has not moved the line up.
static func post(s: Dictionary, m: Dictionary, index: int) -> Vector2:
	var row := line(s,m,s.landmarks[m.cell],-1)
	if m.rounds.is_empty():return arena(s,m.cell)+slot(-1,row.find(index)+1,row.size())
	return arena(s,m.cell)+slot(-1,Duel.place(row,index,m.rounds.slice(0,-1).count(false)),row.size())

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

# → the clip and frame of the one who fights on a side, from the first blow on.
static func stance(fight: Dictionary, beat: Vector2, side: int) -> Array:
	if beat.x>=fight.blows.size():
		return ["cheer",int(beat.y)%8] if side==fight.winner else ["yield",mini(7,3+int(beat.y*.5))]
	var blow: Dictionary = fight.blows[int(beat.x)]
	if blow.by==side:return [blow.stroke,int(beat.y)]
	if blow.answer!="yield":return [blow.answer,int(beat.y)]
	return ["hit",int(beat.y)] if beat.y<Duel.CONTACT else ["yield",1+int((beat.y-Duel.CONTACT)*.5)]

static func contact(on, ground: Vector2, fight: Dictionary, beat: Vector2, size: float) -> void:
	if beat.x<0 or beat.x>=fight.blows.size():return
	var blow: Dictionary = fight.blows[int(beat.x)]
	var age := beat.y-Duel.CONTACT
	var spot := ground+Vector2(-blow.by*5.5,-13 if blow.stroke=="chop" else -11)*size
	match blow.answer:
		"block","parry":burst(on,spot,age,SPARK,4.*size)
		"hit","yield":burst(on,spot+Vector2(-blow.by*5,0)*size,age,WOUND,6.*size)

# The battle for the two Halls has no place on either island. The panel of
# the race shows the two who fight, twice as large as they are made.
static func strip(on, box: Rect2, town, fraction: float) -> void:
	var m: Dictionary = town.s.siege
	var index: int = m.rounds.size()
	var fight := Duel.plan(town.s.seed*7187+m.started*2131+index,Siege.roll(town.s,index))
	var beat := Duel.beat(fight,m.elapsed+fraction)
	on.draw_rect(box,Color("26413b"))
	on.draw_rect(Rect2(box.position+Vector2(0,box.size.y-26),Vector2(box.size.x,26)),Color("4b6a3a"))
	on.draw_line(box.position+Vector2(0,box.size.y-26),box.position+Vector2(box.size.x,box.size.y-26),Color("7d964c"),2.)
	var size := 2./Pen.Frames.SMALL
	var ground := (box.position+Vector2(box.size.x*.5,box.size.y-9)).round()
	for side in ([1,-1] if beat.x<0 or beat.x>=fight.blows.size() or fight.blows[int(beat.x)].by<0 else [-1,1]):
		var s: Dictionary = town.s if side<0 else town.rival.s
		var crew: Array = m.ours if side<0 else m.theirs
		var arms := Party.ranks(s,crew)
		var row: Array = arms[0]+arms[1]
		var member: int = row[posmod(m.rounds.count(side>0),row.size())]
		var g: Dictionary = s.guards[crew[member]]
		var at := ground+Vector2(side*APART*size,0)
		var origin: int = g.get("origin",s.culture)
		var face := Guard.identity(s,g)
		if beat.x<0:
			# Both step up for the first duel, later only the next in line.
			var fresh: bool = index>0 and m.rounds.back()==(side<0)
			var u := 1. if fresh else clampf(beat.y/11.,0,1)
			if u<1.:
				var way := Pen.Face.RIGHT if side<0 else Pen.Face.LEFT
				Pen.person(on,origin,Pen.WATCH[face%Pen.WATCH.size()],way,Pen.Pose.WALK,int(beat.y*1.3)%8,at+Vector2(side*(1.-u)*60,0),2.)
			else:figure(on,origin,face,side,"ready",int(beat.y)%8,at,2.)
			continue
		var pose := stance(fight,beat,side)
		figure(on,origin,face,side,pose[0],pose[1],at,2.)
	contact(on,ground,fight,beat,size)

static func draw(on, p: Vector2, m: Dictionary, e: Dictionary) -> void:
	var s: Dictionary = on.model.s
	var tick: float = fmod(m.elapsed+on.fraction,Duel.TICKS)
	var fight := Party.duel(s,m,e,m.rounds.size())
	var beat := Duel.beat(fight,tick)
	var ground := p+arena(s,m.cell)
	var people := [s.culture,e.id-Atlas.CULTURE]
	var figures := []
	for side in [-1,1]:
		var home: int = people[int(side>0)]
		var row := line(s,m,e,side)
		var lost: int = m.rounds.count(side>0)
		var fresh: bool = m.rounds.is_empty() or m.rounds.back()==(side<0)
		var mast := ground+slot(side,row.size()-1,row.size())+Vector2(side*17,-3)
		if row.size()==1:mast = ground+Vector2(side*36,-3)
		figures.append([mast.y,func():Pen.mover(on,Pen.FLAGS,home,int(on.elapsed*8)%8,mast,1.05)])
		for member in row:
			var origin := home
			var face: int = member
			if side<0:
				var g: Dictionary = s.guards[m.crew[member]]
				origin = g.get("origin",home)
				face = Guard.identity(s,g)
			var rank := Duel.place(row,member,lost)
			var to := ground+slot(side,rank,row.size())
			# After a defeat the whole line moves up by one.
			var from := to if fresh else ground+slot(side,Duel.place(row,member,lost-1),row.size())
			var clip := "ready"
			var frame := int(on.elapsed*2.6+face*3+member)%8
			var archer: bool = member in (Party.ranks(s,m.crew) if side<0 else Party.defenders(e))[1]
			if m.rounds.is_empty():from = ground+slot(side,row.find(member)+1,row.size())
			var at := to
			if beat.x<0 and from!=to:
				# The one beaten gets up first and leaves by the back.
				var down: bool = rank==row.size()-1 and row.size()>1 and not m.rounds.is_empty()
				var u := clampf((tick-(3. if down else 1.))/9.,0,1)
				at = from.lerp(to,u)
				if down:at.y += sin(u*PI)*13
				if down and tick<3:
					figures.append([from.y,figure.bind(on,origin,face,side,"yield",7-int(tick),from)])
					continue
				if u>0 and u<1:
					var way := Pen.Face.RIGHT if to.x>from.x else Pen.Face.LEFT
					figures.append([at.y,Pen.person.bind(on,origin,Pen.WATCH[face%Pen.WATCH.size()],way,Pen.Pose.WALK,(int(tick*1.3)+face)%8,at)])
					continue
			elif rank==0 and beat.x>=0:
				var pose := stance(fight,beat,side)
				clip = pose[0]
				frame = pose[1]
			elif beat.x>=fight.blows.size() and side==fight.winner:
				clip = "cheer"
				frame = (int(beat.y)+face*3)%8
			elif archer and beat.x>=0:
				# Bows shoot past the two who fight, turn about.
				clip = "shoot"
				frame = int(beat.y) if int(beat.x)%3==member%3 else 7
				if frame>=Duel.CONTACT and frame<7:
					var u := (beat.y-Duel.CONTACT)/3.
					var goal := ground+Vector2(-side*(30+member*4%13),8-member*5%17)
					figures.append([ground.y+60,arrow.bind(on,at+Vector2(-side*7,-13),goal,u)])
			figures.append([at.y,figure.bind(on,origin,face,side,clip,frame,at)])
	figures.sort_custom(func(a,b):return a[0]<b[0])
	for item in figures:item[1].call()
	contact(on,ground,fight,beat,1.)

static func arrow(on, from: Vector2, to: Vector2, u: float) -> void:
	var rise := 26.
	var tip := from.lerp(to,u)-Vector2(0,rise*4*u*(1.-u))
	var aim := (to-from-Vector2(0,rise*4*(1.-2*u))).normalized()
	on.draw_line(tip-aim*8,tip,INK,2.)
	on.draw_line(tip-aim*8,tip,Color("f7cd77"),1.)
	on.draw_line(tip-aim*8,tip-aim*6,Color("fff0cb"),1.6)
