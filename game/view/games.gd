extends RefCounted

const PEOPLE = preload("../art/games.png")
const Party = preload("../core/expedition.gd")
const Atlas = preload("../core/landmarks.gd")
const Pen = preload("brush.gd")
const March = preload("march.gd")
const Guard = preload("../core/garrison.gd")
const Bench = preload("bench.gd")
const INK := Color("47273b")
const ROPE := Color("eeb45d")
const LIGHT := Color("ffe6ad")
const PITCH := 22

static func position(n: int) -> float:
	return 23.0+PITCH*n

static func rope(on, knot: Vector2, lengths: Vector2, t: float) -> void:
	var start := knot-Vector2(lengths.x,0)
	var end := knot+Vector2(lengths.y,0)
	on.draw_line(start,end,INK,4)
	on.draw_line(start,end,ROPE,2)
	for i in range(-int(lengths.x),int(lengths.y),5):
		var a := knot+Vector2(i,1)
		on.draw_line(a,a+Vector2(1,-2),LIGHT,1)
	# Two ends of the same ribbon, attached at the middle.
	for side in [-1,1]:
		var bottom := knot+Vector2(side*2+sin(t*12+side)*2,9)
		on.draw_line(knot,bottom,INK,4)
		on.draw_line(knot,bottom,Color("d53735"),2)
	on.draw_circle(knot,3.8,INK)
	on.draw_circle(knot,2.7,Color("ef5132"))
	on.draw_rect(Rect2(knot-Vector2(2,2),Vector2(2,2)),LIGHT)

static func chalk(on, p: Vector2, x: int, win: bool) -> void:
	for i in range(-4,6):
		var corner := p+Vector2(x+i,3*i)
		on.draw_rect(Rect2(corner,Vector2(2,2)),Color("fff0ba" if win else "ffe7c188"))

static func draw(on, p: Vector2, m: Dictionary, e: Dictionary, t: float) -> void:
	var s: Dictionary = on.model.s
	var home: int = m.crew.size()
	var away := clampi(ceili(Party.opponent(e,m.choice)/4.0),1,6)
	var score: int = m.rounds.size()
	var phase: float = fmod(m.elapsed+on.fraction,Party.ROUND_TICKS)/Party.ROUND_TICKS
	var win := Party.round_won(s,m,e,score)
	var victor := -1 if win else 1
	var closing: bool = m.rounds.count(win)==2
	var enter := smoothstep(.0,.24,phase) if score==0 else 1.0
	var leave := smoothstep(.75,1,phase) if closing else 0.0
	var play := enter-leave
	var swing := sin(phase*TAU*2.0)
	var effort := smoothstep(.38,.66,phase)-smoothstep(.76,1.0,phase)
	var shift := victor*(15*effort-5.0*swing)*play
	var ground := (p+Vector2(0,34)).round()
	var knot := (ground+Vector2(shift,-12)).round()
	var signalled := shift*victor>=10
	for side in [-1,1]:
		chalk(on,ground,side*10,signalled and side==victor)
	if play>.52:
		rope(on,knot,Vector2(position(home-1),position(away-1))+Vector2(7,7),t)
	for side in [-1,1]:
		var count: int = home if side<0 else away
		var team: int = s.culture if side<0 else e.id-Atlas.CULTURE
		var direction := 0 if side<0 else 1
		var mast := ground+Vector2(side*(position(count-1)+27),-7)
		Pen.mover(on,Pen.FLAGS,team,int(t*8)%8,mast,1.06)
		for index in range(count-1,-1,-1):
			var id := index
			var origin := team
			if side<0:
				var g: Dictionary = s.guards[m.crew[index]]
				id = Guard.identity(s,g)
				origin = g.get("origin",team)
			var pos := p+March.field(index,side,0)
			pos = pos.lerp(ground+Vector2(side*position(index)+shift,0),play).round()
			on.draw_line(pos-Vector2(8,0),pos+Vector2(8,0),Color("32223577"),4)
			var role := id%Pen.WATCH.size()
			if play<.9:
				Pen.person(on,origin,Pen.WATCH[role],direction,Pen.Pose.WALK,(int(t*13)+id)%8,pos)
				continue
			var frame := (int(phase*16)+index%2+(4 if side==victor else 0))%8
			var src := Rect2((direction*8+frame)*48,(origin*4+role)*48,48,48)
			on.draw_texture_rect_region(PEOPLE,Rect2(pos-Vector2(24,43),Vector2(48,48)),src)
			if signalled and side!=victor and index%2==0:
				Bench.cloud(on,pos+Vector2(0,1),t,Color("f9d595ce"),true)
	if signalled:
		var bead := knot+Vector2(0,-26)
		Bench.cloud(on,bead,t,Color("ffe67a"),true)
		Pen.icon(on,"medal",bead,15)
