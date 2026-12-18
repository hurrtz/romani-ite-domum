extends RefCounted

const Town=preload("../core/village.gd")
const G=Town.G
const Trades=Town.Trades
const Residents=Town.Residents

# Before the armoury a drill leader carried a shield as a teaching
# aid. Keep the same person and implement as a shield maker. A former
# trainee may already have collected a shield, or still be on that trip.
static func upgrade(s:Dictionary) -> bool:
	if not s.get("people") is Dictionary:return false
	for p in s.people.values():
		if not p is Dictionary:return false
		if p.get("trade")=="Drill leader":p.trade="Shield maker"
		if p.get("duty")!="shop" or p.get("kind")!="barracks":continue
		if p.get("role")==Trades.WATCH and p.get("seat")==2:p.seat=1
		if p.get("role")!="Drill leader":continue
		p.role="Shield maker"
		p.kind="shieldmaker"
		p.seat=0
		p.erase("work_at")
		if p.get("phase")=="back":continue
		var cell=p.get("site")
		var b:Dictionary=s.sites.get(cell,{})
		if b.get("kind")!="barracks" or not b.ready or not b.get("crew") is Array or b.crew.size()!=3:return false
		if b.crew[1]!=p.get("id") or not b.get("present") is int or not s.sites.has(p.get("home")):return false
		if p.get("phase") not in ["fetch","collect","ready","out"] or not p.get("path") is Array or not p.get("position") is float:return false
		if p.phase in ["fetch","out"] and p.path.size()<2:return false
		var temp:=Town.new()
		temp.s=s
		temp.sections=Town.Sections.new(s)
		if not temp.sections.complete:return false
		temp.linked=G.connected(s.roads,temp.sections.owner)
		if temp.route(cell,p.home).is_empty():return false
		b.crew.remove_at(1)
		b.present=(b.present&1)|((b.present&4)>>1)
		Residents.recall(temp,p)
	return true
