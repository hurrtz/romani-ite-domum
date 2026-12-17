extends RefCounted

const Residents = preload("residents.gd")
const Trades = Residents.Trades
const G = Residents.G

# One hiring round can consider many workplaces. Remove people and tools
# from the pool only after finding a complete crew for one assignment.
var idle := {}
var supply := {}
var all := []
var returning := {}
var problem := ""
var missing := ""

func _init(s: Dictionary) -> void:
	supply=s.equipment.duplicate()
	for p in s.people.values():
		if p.phase=="idle":
			if s.sites[p.home].closing:
				continue
			if not idle.has(p.trade):
				idle[p.trade]=[]
			idle[p.trade].append(p.id)
			all.append(p.id)
		elif p.phase=="back":
			returning[[p.site,p.role]]=true
		else:
			var kit:=Residents.held(p)
			if kit:
				supply[kit]-=1

func nearest(town, pool: Array, selected: Array, dest: int) -> int:
	var best := G.COUNT*10
	var choice := -1
	for id in pool:
		if id in selected:
			continue
		var cell: int = town.s.people[id].home
		if not town.connected(cell):
			continue
		var time: int = town.journey(cell,dest).time
		if time<best:
			best=time
			choice=id
	return choice

func choose(town, cell: int, jobs: Array, borrow := false) -> Array:
	problem=""
	missing=""
	var taken := {}
	var picks := []
	for role in jobs:
		var kit: String = Trades.KIT.get(role,"")
		var id := -1
		if kit:
			id=nearest(town,idle.get(role,[]),picks,cell)
			if id<0:
				if returning.has([cell,role]):
					problem=role+" walking home"
					return []
				if supply[kit]<=taken.get(kit,0):
					problem="Waiting for %s or %s"%[role.to_lower(),Trades.LABELS[kit].to_lower()]
					missing=kit
					return []
				taken[kit]=taken.get(kit,0)+1
				id=nearest(town,idle.get("",[]),picks,G.HOME)
		else:
			id=nearest(town,idle.get("",[]),picks,cell)
			if id<0 and borrow:
				id=nearest(town,all,picks,cell)
		if id<0:
			problem="Waiting for a free resident" if not kit else "No free apprentice for "+role.to_lower()
			return []
		picks.append(id)
	return picks

func call_up(town, cell: int, jobs: Array, duty: String, seat := 0, borrow := false) -> Array:
	var crew := choose(town,cell,jobs,borrow)
	for i in crew.size():
		var id: int=crew[i]
		var p: Dictionary=town.s.people[id]
		all.erase(id)
		idle[p.trade].erase(id)
		Residents.send(town,id,jobs[i],duty,cell,seat+i)
		var kit := Residents.held(p)
		if kit:
			supply[kit]-=1
	return crew
