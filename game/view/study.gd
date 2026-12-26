extends RefCounted

# The scholar of an academy at the desk that belongs to the building
# (artwork/study.mjs). The pen follows the study itself: it rests when
# parchment or goods are missing and nothing is chosen.
const Lens=preload("lens.gd")
const Research=preload("../core/research.gd")
const Pen=preload("brush.gd")
const SCENE=preload("../art/studying_atlas.gd")
const Craft=preload("craft.gd")

const PLACES=Pen.Measurements.DESKS
const ROLE:=5
# A load lasts as long as so many rounds of writing, so that the pen is down
# whenever the next one is due.
const ROUNDS:=4
const RATE:=9.

# Who waits for something: since when, and when the work went on.
static var waits:={}

# → the time spent on this subject so far, in loads.
static func spent(s:Dictionary,fraction:float,pace:float) -> float:
	var id:=Research.subject(s)
	return (Research.done(s,id)+fraction*pace/Research.ticks(s))*Research.loads(s)

static func busy(town,cell:int,b:Dictionary) -> bool:
	return Research.lesson(town.s,cell)!="" and not b.paused and town.connected(cell) and Research.batch(town,cell).is_empty()

static func frame(on,cell:int,b:Dictionary) -> int:
	var town=on.model
	var now:float=on.elapsed
	var at_work:=busy(town,cell,b)
	var mark:Dictionary=waits.get_or_add([town.s.get("seat",0),cell],{"work":at_work,"since":now-1000.})
	if mark.work!=at_work or now<mark.since-1000.:
		mark.work=at_work
		mark.since=now
	var t:int=floori((now-mark.since)*RATE)
	if not at_work:
		return 1+SCENE.WORK+(t if t<SCENE.RISE else SCENE.RISE+posmod(t-SCENE.RISE,SCENE.PONDER))
	if t<SCENE.RISE:return SCENE.WORK+SCENE.RISE-t
	var share:=fposmod(spent(town.s,on.fraction,town.pace(cell))*ROUNDS,1.)
	return 1+mini(floori(share*SCENE.WORK),SCENE.WORK-1)

static func keep(on,cell:int,p:Vector2) -> void:
	var town=on.model
	var s:Dictionary=town.s
	var b:Dictionary=s.sites[cell]
	if not town.Assignments.ready(b) or b.closing:return
	var walls:int=Pen.style(s,b)
	var side:=Lens.side(b.facing)
	on.staff.place(ROLE,p+PLACES[walls]*Pen.direction(walls,b.kind,side))
	var flip:=Pen.reflected(walls,b.kind,side)
	if flip:Pen.reflect(on,p)
	var sheet=Craft.GUESTS.academy if walls!=s.culture else SCENE
	Pen.Frames.draw(on,sheet,Craft.row(walls,s.culture)*sheet.PER_BANK+frame(on,cell,b),p+PLACES[walls])
	if flip:Pen.Frames.transform(on,Vector2.ZERO)
