extends RefCounted

const Residents = preload("residents.gd")
const Trades = Residents.Trades
const G = Residents.G

# One hiring round can consider many workplaces. Remove people and tools
# from the pool only after finding a complete crew for one assignment.
var supply:={}
var all:=[]
var problem:=""
var missing:=""

func _init(s: Dictionary) -> void:
	supply=s.equipment.duplicate()
	for p in s.people.values():
		if p.phase=="idle" and not s.sites[p.home].closing:
			all.append(p.id)
		var kit:=Residents.held(p)
		if kit:supply[kit]-=1

func nearest(town, pool: Array, selected: Array, dest: int) -> int:
	var best := G.COUNT*10
	var choice := -1
	for id in pool:
		if id in selected:
			continue
		var cell: int = town.s.people[id].home
		if not town.connected(cell):
			continue
		if town.closing and not town.open_trip(cell,dest):
			continue
		var time: int = town.journey(cell,dest).time
		if time<best:
			best=time
			choice=id
	return choice

func choose(town, cell:int, jobs:Array) -> Array:
	problem=""
	missing=""
	var taken:={}
	var picks:=[]
	for role in jobs:
		var kit:String=Trades.KIT.get(role,"")
		if kit:
			if supply[kit]<=taken.get(kit,0):
				problem="Waiting for "+Trades.LABELS[kit].to_lower()
				missing=kit
				return []
			taken[kit]=taken.get(kit,0)+1
		var id:=nearest(town,all,picks,town.depot(cell) if kit else cell)
		if id<0:
			problem="Waiting for a free resident"
			return []
		picks.append(id)
	return picks

func call_up(town, cell:int, jobs:Array, duty:String, seat:=0) -> Array:
	var crew:=choose(town,cell,jobs)
	for i in crew.size():
		var id:int=crew[i]
		var p:Dictionary=town.s.people[id]
		all.erase(id)
		Residents.send(town,id,jobs[i],duty,cell,seat+i)
		var kit:=Residents.held(p)
		if kit:supply[kit]-=1
	return crew
