extends RefCounted

const Pen = preload("brush.gd")
const PEOPLE = preload("../art/breaks_atlas.gd")
const ACTIONS := ["Taking a drink","Checking a route","Looking out","Wiping brow"]
const FRAMES := 16

# Count island time since a delivery. A new task interrupts the rest on
# the first tick. Stagger the start and duration by badge and trip count.
static func action(s: Dictionary,p: Dictionary,alpha: float) -> int:
	if p.job>=0 or p.wait or p.velocity or p.mule:
		return -1
	var age: float = s.tick+alpha-p.receipt.tick if p.has("receipt") else s.tick+alpha
	var key: int = posmod(hash(Vector2i(p.badge*173+p.runs,s.seed)),2101)
	var interval := 84+key%71
	var start := 15.0+key%72 if p.has("receipt") else float(key%interval)-12.0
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
	on.draw_set_transform(p.round(),0.,Vector2(-scale if left else scale,scale))
	Pen.Frames.draw(on,PEOPLE,index,Vector2.ZERO)
	on.draw_set_transform(Vector2.ZERO)
