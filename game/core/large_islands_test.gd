extends SceneTree

const G=preload("grid.gd")
const Sim=preload("voyage.gd")
const Saves=preload("../storage/saves.gd")

func _init() -> void:
	var settings:=G.Options.STANDARD.duplicate()
	settings["size"]=2
	var islands:=0
	var smallest:=INF
	var largest:=0
	var closest:=INF
	var d:=Saves.new()
	for r in G.Shores.NAMES.size():
		G.Options.choose_coast(settings,r)
		for trial in 24:
			var number:int=[144,960,1145,2132,2151,552153,268022,399955][trial] if trial<8 else (trial*34077+443)%1000000
			settings.resources=trial%3
			var before:=G.generate(number,settings,true)
			var after:=G.generate(number,settings)
			assert(after.size()>=5*before.size() and G.connected(after).size()==after.size())
			assert(not after.has(-1))
			smallest=minf(smallest,after.size())
			largest=maxi(largest,after.size())
			closest=minf(closest,float(after.size())/before.size())
			islands+=1
		var town:=Sim.new()
		for compact in [true,false]:
			town.begin(144,"race",1,settings,compact)
			var expected:=G.generate(144,settings,compact,false)
			for n in town.veins:
				if expected[n]=="tree":expected[n]=""
			# Settlers II terrain clears trees and granite it cannot carry.
			Sim.Geology.Terrain.settle(town.s,expected)
			# The prepared district clears its plots, doors, open ground
			# behind large buildings and its streets.
			for part in Sim.DISTRICT:
				var plot:=G.at(part[1],part[2])
				for n in [plot,plot+part[3]]+Sim.Lots.wings(plot,Sim.Blueprint.size_of(part[0]),part[3]):
					if expected.has(n):expected[n]=""
			for street in Sim.STREETS:
				for p in street:expected[G.at(p[0],p[1])]=""
			for cell in town.s.harbours:
				for step in [0]+G.FAN+G.RING:
					if expected.get(cell+step)=="tree":expected[cell+step]=""
			assert(town.s.land==town.rival.s.land and town.s.land==expected)
			assert(G.Options.scale_of(town.s)>1. if not compact else G.Options.scale_of(town.s)==1.)
			var data:={"version":Saves.VERSION,"state":town.s,"center":Vector2.ZERO,"zoom":.75}
			assert(d.valid(data))
			for part in [town.s.opponent,town.s]:
				if compact:part.erase("original_coast")
				else:part.original_coast=true
				assert(not d.valid(data))
	print("PASS %d Large islands, %d–%d connected plots with a minimum %.2f times the original land, both races and swapped coast rejection"%[islands,smallest,largest,closest])
	quit()
