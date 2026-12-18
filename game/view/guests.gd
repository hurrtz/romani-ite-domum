extends RefCounted

const Lens=preload("lens.gd")

const Rounds=preload("rounds.gd")
const Fair=preload("../core/fair.gd")
const G=Fair.G
const Way=preload("walkway.gd")
const Pen=preload("brush.gd")
const APRON:=[Vector2(-37,24),Vector2(36,24)]
const ROLES:=[1,4]
const YARD:=1.6
const GAP:=.42
const INSIDE:=.17

# One of the visitors is the merchant usually walking by the outpost.
# Join that walk at the exact step where the invitation reaches them.
static func greeting(t:float) -> Dictionary:
	return Rounds.between(Vector2(-30,15),Vector2(4,20),t,1.58,2.)

static func host(t: float) -> Vector2:
	return greeting(t).point

static func away(s: Dictionary, cell: int) -> bool:
	var path: Array=s.get("fair",{}).get("path",[])
	return not path.is_empty() and path.back()==cell

static func travelling(s: Dictionary) -> bool:
	return s.get("fair",{}).get("stage") in ["arriving","leaving"]

# Follow the trail up to the border flag, then walk each street to the
# pavilion flag and sill. A rear entrance needs an extra turn in the yard.
static func position(s: Dictionary, i: int, tick: float) -> Vector2:
	var f: Dictionary=s.fair
	var side:=1 if i else -1
	if f.stage=="open":
		var phase: float=TAU*(tick-f.since)/(Fair.HZ*Fair.SECONDS)
		var swing:=sin(phase*6)
		return Lens.pos(f.site)+APRON[i]+Vector2(5*swing,1.8*side*sin(phase*12))
	var duration:=Fair.duration(f)
	var leaving: bool=f.stage=="leaving"
	var length: float=f.path.size()-1
	var t:=clampf((tick-f.since)/duration,0,1)
	var along:=Fair.Expedition.Waytimes.fraction(f,t,not leaving)
	var travel: float=along*(length+YARD+GAP)-GAP*i
	var u:=travel-YARD if leaving else length-travel
	if u<=0:
		return Way.along(Way.yard(s,f.site,APRON[i]),(-u-INSIDE)/(YARD-INSIDE))
	var moment: float=f.since+(duration if leaving else 0)
	var end:=host(moment/Fair.HZ) if i==0 else Vector2(9,12)
	return Way.street(f.path,u,Way.Doors.entry(s,f.site),end,side*3.)

static func centre(s: Dictionary, alpha: float) -> Vector2:
	var tick: float=s.tick+alpha
	return position(s,0,tick).lerp(position(s,1,tick),.5)

static func collect(on, objects: Array) -> void:
	var s: Dictionary=on.model.s
	if not s.get("fair",{}).get("path"):return
	var tick: float=s.tick+on.fraction
	var site:int=s.fair.site
	var gate:=Lens.pos(site)+Way.Doors.entry(s,site)
	for i in 2:
		var p:=position(s,i,tick)
		if not on.visible_area.has_point(p):continue
		if travelling(s):
			Way.Doors.open_gate(on,site,1.-smoothstep(4.,26.,gate.distance_to(p)))
			if p.is_equal_approx(gate):continue
		var v:=position(s,i,tick+.22)-position(s,i,tick-.22)
		var depth:=p.y+2
		if s.fair.stage=="open" and s.fair.site==on.focus:
			depth+=131.
		objects.append([depth,"guests",p,i,v])

# Somebody small with all they carry: one plane about the feet (frames.gd).
static func draw(on, p: Vector2, i: int, v: Vector2) -> void:
	Pen.Frames.small(on,p.round())
	_draw(on,p,i,v)
	Pen.Frames.full(on)

static func _draw(on, p: Vector2, i: int, v: Vector2) -> void:
	var f: Dictionary=on.model.s.fair
	var walking:=v.length_squared()>.01
	var dir:=int(v.x<0)+2*int(v.y<0)
	var action:=Pen.Pose.WALK if walking else Pen.Pose.IDLE
	var frame: int=int(on.elapsed*11+i*3)%8
	if f.stage=="open":
		dir=3 if i else 2
		action=Pen.Pose.GREET if int(on.elapsed*2+i)%4<2 else Pen.Pose.WALK
	on.draw_line(p-Vector2(6,0),p+Vector2(6,0),Color("32223577"),4)
	Pen.person(on,f.guest,ROLES[i],dir,action,frame,p)
	if not i and f.stage!="open":
		var pole:=p.round()+Vector2(-10,-23)
		on.draw_line(pole+Vector2(1,-5),pole+Vector2(2,9),Color("442235"),2.6)
		on.draw_line(pole+Vector2(1,-5),pole+Vector2(2,9),Color("e99c45"),1.)
		Pen.mover(on,Pen.FLAGS,f.guest,frame,pole,.99)
