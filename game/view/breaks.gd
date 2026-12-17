extends RefCounted

const Pen = preload("brush.gd")
const PEOPLE = preload("../art/breaks_atlas.gd")
const ACTIONS := ["Taking a drink","Checking a route","Looking out","Wiping brow"]
const FRAMES := 16

# Start a break only while the same resident is standing at their flag.
static func action(s: Dictionary,p: Dictionary,alpha: float) -> int:
	if p.phase!="ready" or p.duty!="flag": return -1
	var age: float=s.tick+alpha-p.since
	var key: int=posmod(hash(Vector2i(p.id*173+p.site,s.seed)),2101)
	var interval := 84+key%71
	var start := 15.0+key%72
	if age<start:
		return -1
	var cycle := floori((age-start)/interval)
	var time := age-start-interval*cycle
	var frame := floori(time*(.61+.045*(key%6)))
	if frame>=FRAMES:
		return -1
	var choice := (cycle*(1+2*(key%2))+key%4)%4
	return choice*FRAMES+frame

static func description(stage: int) -> String:
	return ACTIONS[floori(float(stage)/FRAMES)]

static func draw(on: CanvasItem, culture: int, badge: int, p: Vector2, left: bool, stage: int, scale := 1.0) -> void:
	var slot := badge%Pen.PORTERS.size()
	var index := (culture*Pen.PORTERS.size()+slot)*ACTIONS.size()*FRAMES+stage
	Pen.Frames.transform(on,p.round(),0.,Vector2(-scale if left else scale,scale))
	Pen.Frames.draw(on,PEOPLE,index,Vector2.ZERO)
	Pen.Frames.transform(on,Vector2.ZERO)
