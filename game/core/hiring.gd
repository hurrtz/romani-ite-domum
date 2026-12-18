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
var loan := {}
var recall := {}
var protected_ids := {}
var apprentices := 0
var problem := ""
var missing := ""
var finishing := false
var automatic := {}

func _init(s: Dictionary) -> void:
	supply=s.equipment.duplicate()
	for lane in s.carriers:
		for id in lane.get("crew",[]):
			automatic[id]=lane.quota<0
	for p in s.people.values():
		record_loan(s,p)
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

# A temporary shift does not erase the worker's trade. A bucket has
# a short round trip. Let the specialist finish it and come home.
func record_loan(s: Dictionary,p: Dictionary) -> void:
	var flag:bool=p.duty=="flag" and (p.phase=="back" or automatic.get(p.id,true))
	if flag or (p.role==Trades.WATER and p.trade):
		if not loan.has(p.trade):loan[p.trade]=[]
		loan[p.trade].append(p.id)

func nearest(town, pool: Array, selected: Array, dest: int) -> int:
	var best := G.COUNT*10
	var choice := -1
	for id in pool:
		if id in selected:
			continue
		var cell: int = town.s.people[id].home
		if not town.connected(cell):
			continue
		# Only the crews completing an existing delivery may take a
		# closing road. Avoid sending a replacement through the cut.
		if town.closing and not finishing and not town.open_trip(cell,dest):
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
				if returning.has([cell,role]) or loan.has(role):
					problem=role+" walking home"
					if loan.has(role):
						var p:Dictionary=town.s.people[loan[role].front()]
						if p.phase!="back":problem=role+(" at the well" if p.role==Trades.WATER else " on the road")
					return []
				if supply[kit]<=taken.get(kit,0):
					problem="Waiting for %s or %s"%[role.to_lower(),Trades.LABELS[kit].to_lower()]
					missing=kit
					return []
				taken[kit]=taken.get(kit,0)+1
				id=nearest(town,idle.get("",[]),picks,town.depot(cell))
		else:
			id=nearest(town,idle.get("",[]),picks,cell)
			if id<0 and borrow:
				id=nearest(town,all,picks,cell)
		if id<0:
			problem="Waiting for a free resident" if not kit else "No free apprentice for "+role.to_lower()
			return []
		picks.append(id)
	return picks

# An automatically posted specialist may finish a lift. Call that person
# home before issuing a duplicate kit. Hold available colleagues out of
# the relief pool until the team can leave together.
func await_crew(jobs: Array) -> void:
	var requested:={}
	var new_people:=0
	for role in jobs:
		if role not in Trades.KIT and role!=Trades.TRAINEE: continue
		var n: int=requested.get(role,0)
		requested[role]=n+1
		var skilled: Array=idle.get(role,[])
		if n<skilled.size():
			protected_ids[skilled[n]]=true
		elif loan.has(role) and n-skilled.size()<loan[role].size():
			recall[loan[role][n-skilled.size()]]=true
		else:
			new_people+=1
	if new_people>0 and not missing:
		apprentices=maxi(apprentices,new_people)

func hold() -> void:
	var available: Array=idle.get("",[])
	var short: int=apprentices-available.size()
	for id in available.slice(0,apprentices):
		protected_ids[id]=true
	for id in protected_ids:
		all.erase(id)
		available.erase(id)
	if short>0:
		for id in loan.get("",[]).slice(0,short):
			recall[id]=true

func call_up(town, cell: int, jobs: Array, duty: String, seat := 0, borrow := false) -> Array:
	var crew := choose(town,cell,jobs,borrow)
	for i in crew.size():
		var id: int=crew[i]
		var p: Dictionary=town.s.people[id]
		all.erase(id)
		idle[p.trade].erase(id)
		Residents.send(town,id,jobs[i],duty,cell,seat+i)
		if jobs[i]==Trades.WATER:record_loan(town.s,p)
		var kit := Residents.held(p)
		if kit:
			supply[kit]-=1
	return crew
