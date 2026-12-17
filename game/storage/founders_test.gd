extends SceneTree

const Sim=preload("../core/voyage.gd")
const G=Sim.G
const Disk=preload("saves.gd")
const FlagStore=Sim.Relay.FlagStore
var disk:=Disk.new()

func historical(s: Dictionary) -> Dictionary:
	s=s.duplicate(true)
	for field in ["posts","people","equipment","next_person","mules","links","shift"]:
		s.erase(field)
	for g in s.guards: g.erase("resident")
	for b in s.sites.values():
		b.erase("family")
		b.erase("facing")
	s.markers={}
	return {"version":5,"state":s,"center":Vector2.ZERO,"zoom":1.0}

func _init() -> void:
	var sim:=Sim.new()
	sim.begin(144,"shore")
	var s:=sim.s
	s.sites.erase(sim.of_kind("terrace"))
	for field in ["roads","markers","links","posts","people"]: s[field].clear()
	s.carriers=[]
	var original:=historical(s)
	var bare:=original.duplicate(true)
	assert(disk.migrate(bare))
	assert(bare.state.people.size()==20)
	assert(bare.state.sites[G.HOME].has("facing"))
	var hall:Dictionary=bare.state.sites[G.HOME].duplicate()
	hall.erase("facing")
	assert(hall==original.state.sites[G.HOME])
	assert(bare.state.land==original.state.land and bare.state.wildlife==original.state.wildlife)
	sim.restore(bare.state)
	assert(sim.connected(sim.of_kind("terrace")))
	assert(sim.build(G.at(-3,0),"lodge")=="")
	for i in 1450:
		sim.advance()
		if sim.s.made.get("log",0)>0: break
	assert(sim.s.made.get("log",0)>0 and disk.valid(bare))
	# Restore a fully built-up area. The two usual addresses are taken.
	sim.begin(144,"village",2)
	s=sim.s
	s.freight.clear()
	for kind in ["court","terrace"]:
		var cell:=sim.of_kind(kind)
		s.sites.erase(cell)
		sim.put(cell,"lodge",true)
	# Partition the old streets before assigning exports. In v5 both
	# sides of the Hall had a doorway and each turn was a stop.
	for b in s.sites.values(): b.erase("facing")
	Sim.Streets.survey(s,true)
	sim.reindex()
	var source:=G.at(-3,0)
	var post:=G.at(-3,1)
	var before:=sim.total_stock()
	for i in 10:
		var key: int=s.serial
		sim.request(source,G.HOME,"log")
		s.freight[key].cursor=1
		s.freight[key].aboard=true
	var data:=historical(s)
	assert(disk.migrate(data))
	assert(data.state.sites[G.at(2,-2)].kind=="lodge" and data.state.sites[G.at(2,-3)].kind=="lodge")
	assert(data.state.people.size()==34)
	assert(FlagStore.new(data.state).waiting[post].size()==8)
	assert(data.state.sites[source].stock.log==s.sites[source].stock.log+2)
	var migrated:=data.duplicate(true)
	assert(disk.migrate(data) and migrated==data)
	sim.restore(data.state)
	assert(sim.total_stock().log==before.log+10 and sim.available(source,"log")==s.sites[source].stock.log)
	var again:=Sim.new()
	again.restore(migrated.state)
	for i in 1800:
		sim.advance()
		again.advance()
	assert(sim.s==again.s and disk.valid(data))
	for key in s.freight: assert(not sim.s.freight.has(key))
	print("PASS original bare landing, occupied home plots, ten old goods at one flag, rebooking excess and replay after conversion")
	quit()
