extends RefCounted

const Assignments=preload("../core/assignments.gd")
const Residents=Assignments.Residents
const Trades=Residents.Trades
const Plans=Trades.Plans
const Errands=preload("../view/errands.gd")
const Workers=Errands.Workers
const TRADES:=Trades.SINGLE

static func available(b: Dictionary) -> bool:
	return not b.is_empty() and not b.closing and (not b.ready or TRADES.has(b.kind) or Trades.JOBS.has(b.kind))

static func slots(kind: String, team: int) -> int:
	if team!=Workers.SHOP: return Plans.crew(kind)
	return Assignments.jobs({"kind":kind,"ready":true}).size()

static func seat(kind: String, i: int) -> int:
	return Trades.ROSTERS[Plans.crew(kind)][i]

static func cast(kind: String, i: int, team: int) -> int:
	return Errands.role(kind,i,team)

static func job(kind: String, i: int, team: int) -> String:
	if kind=="barracks" and team==Workers.SHOP and i==2:
		return "Guard trainee"
	return Assignments.jobs({"kind":kind,"ready":team==Workers.SHOP})[i]

static func resident(s: Dictionary, cell: int, i: int, team: int) -> int:
	var b: Dictionary=s.sites.get(cell,{})
	if b.is_empty() or i<0: return -1
	if team==Workers.RETURN:
		for p in s.people.values():
			if p.site==cell and p.duty=="build" and p.phase=="back" and p.seat==i and p.kind==b.kind:
				return p.id
		return -1
	if b.ready!=(team==Workers.SHOP) or i>=b.get("crew",[]).size(): return -1
	return b.crew[i]

static func name_for(s: Dictionary, cell: int, i: int, team: int) -> String:
	var id:=resident(s,cell,i,team)
	return Residents.name_of(s,id) if id>=0 else "Vacant"

static func identify(s: Dictionary, who: Vector3i) -> int:
	var b: Dictionary=s.sites.get(who.x,{})
	if b.is_empty() or b.closing: return -1
	if who.z!=Workers.RETURN and (not available(b) or b.ready!=(who.z==Workers.SHOP)): return -1
	for i in slots(b.kind,who.z):
		if cast(b.kind,i,who.z)==who.y and resident(s,who.x,i,who.z)>=0:
			return i
	return -1
