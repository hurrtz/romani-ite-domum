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

func nearest(town, pool: Array, selected: Array, dest: int, trade:="") -> int:
	var best := INF
	var choice := -1
	for id in pool:
		if id in selected or town.s.people[id].trade!=trade:
			continue
		var cell: int = town.s.people[id].home
		if not town.connected(cell):
			continue
		if town.closing and not town.open_trip(cell,dest):
			continue
		# A Hall without a road to the job has nobody to offer: its journey
		# is only very long, not infinite.
		var trip:Dictionary = town.journey(cell,dest)
		if trip.path.is_empty():continue
		if trip.time<best:
			best=trip.time
			choice=id
	return choice

func choose(town, cell:int, jobs:Array) -> Array:
	problem=""
	missing=""
	var taken:={}
	var picks:=[]
	# Settlers II sends a worker of the trade from a warehouse, otherwise a
	# helper who takes a new tool there (buildings/nobBaseWarehouse.cpp).
	for role in jobs:
		var kit:String=Trades.KIT.get(role,"")
		var id:=nearest(town,all,picks,cell,role) if kit else -1
		if id<0 and kit:
			if supply[kit]<=taken.get(kit,0):
				problem="Waiting for "+Trades.LABELS[kit].to_lower()
				missing=kit
				return []
			taken[kit]=taken.get(kit,0)+1
		if id<0:id=nearest(town,all,picks,cell)
		if id<0:
			problem="Waiting for a free helper"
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
