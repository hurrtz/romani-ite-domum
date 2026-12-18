extends RefCounted

const Siege=preload("../core/siege.gd")
const G=Siege.G
const Records=preload("records.gd")

# A recovery scout belongs to exactly one assignment. On the final
# doorstep leg the normal household return already owns that resident.
static func scout(s:Dictionary,assigned:Dictionary) -> bool:
	if not s.has("salvage"):return true
	var m=s.salvage
	if not m is Dictionary or not m.get("person") is int or not m.get("problem") is String:return false
	if not Records.stock(m.get("goods")) or not m.get("elapsed") is int:return false
	if m.get("stage") not in ["call","out","back","deposit"]:return false
	if m.stage in ["call","out"] and m.goods:return false
	if m.elapsed<0 or m.elapsed>=Siege.CROSSING or (m.elapsed and m.stage in ["call","deposit"]):return false
	if m.person==-1:return m.stage=="call"
	if not s.people.has(m.person) or assigned.has(m.person):return false
	var p:Dictionary=s.people[m.person]
	if p.duty!="recovery" or p.site!=G.HOME+s.sites[G.HOME].facing:return false
	if m.stage=="deposit":
		return p.phase=="back" and p.get("return_hall")==G.HOME and p.path.front()==p.site and p.path.back()==G.HOME
	if m.stage=="call":
		if p.phase not in ["fetch","collect","out"]:return false
	elif p.phase!="ready":return false
	assigned[p.id]=true
	return true

static func intact(s:Dictionary) -> bool:
	return not s.has("salvage") and not s.has("spoils") and not s.sites[G.HOME].has("ruined")

static func valid(towns:Array) -> bool:
	if not towns:return false
	for t in towns:
		for cell in t.sites:
			var site:Dictionary=t.sites[cell]
			for key in ["ruined","cleared"]:
				if site.has(key) and (cell!=G.HOME or not is_same(site[key],true)):return false
			if site.has("cleared") and not site.has("ruined"):return false
	var s:Dictionary=towns.front()
	if towns.size()==1:return not s.has("siege") and intact(s)
	var b:Dictionary=towns.back()
	if b.has("siege"):return false
	if not s.has("siege"):return intact(s) and intact(b) and s.tick==b.tick
	var m=s.siege
	if not m is Dictionary or m.get("stage") not in ["duel","ruins","voyage","claimed"]:return false
	if not m.get("started") is int or m.started<0 or m.started!=mini(s.tick,b.tick):return false
	if not m.get("elapsed") is int or m.elapsed<0 or m.elapsed>=Siege.Party.ROUND_TICKS:return false
	if not m.get("rounds") is Array or m.rounds.size()>5:return false
	for key in ["ours","theirs"]:
		var ids=m.get(key)
		var power=m.get("attack" if key=="ours" else "defence")
		if not ids is Array or not ids or ids.size()>Siege.LIMIT or not power is int:return false
		for id in ids:
			if not id is int or id<0 or ids.count(id)!=1:return false
		if m.stage=="duel":
			var side:Dictionary=s if key=="ours" else b
			if ids!=Siege.Party.volunteers(side,G.HOME).slice(0,Siege.LIMIT) or power!=Siege.Party.strength(side,ids):return false
	var finished:=false
	for i in m.rounds.size():
		if finished or not is_same(m.rounds[i],Siege.roll(s,i)):return false
		finished=m.rounds.slice(0,i+1).count(m.rounds[i])==3
	if m.stage=="duel":return not finished and s.tick==b.tick and intact(s) and intact(b)
	if not finished or m.elapsed:return false
	var winner:Dictionary=s if Siege.won(s) else b
	var loser:Dictionary=b if Siege.won(s) else s
	if loser.tick!=m.started or loser.has("spoils") or loser.has("salvage"):return false
	if not Siege.fallen(loser) or Siege.fallen(winner):return false
	if winner.has("salvage")!=(m.stage=="voyage") or winner.has("spoils")!=(m.stage=="claimed"):return false
	if m.stage=="claimed" and (not winner.spoils is Array or winner.spoils!=Siege.relics(loser)):return false
	var cleared:bool=m.stage=="claimed" or winner.get("salvage",{}).get("stage") in ["back","deposit"]
	var home:Dictionary=loser.sites[G.HOME]
	return cleared==home.has("cleared") and (not cleared or home.stock.is_empty())
