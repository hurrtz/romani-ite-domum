extends SceneTree

const Disk=preload("saves.gd")
const Sim=preload("../core/voyage.gd")
const Trades=preload("../core/trades.gd")
const Residents=preload("../core/residents.gd")

func _init() -> void:
	var sim:=Sim.new()
	var disk:=Disk.new()
	sim.begin(144,"race")
	var s:=sim.s
	var axe:=-1
	for tick in 60:
		sim.advance()
		for p in s.people.values():
			if p.phase=="fetch" and p.trade=="" and p.role=="Woodcutter":
				axe=p.id
				break
		if axe>=0:break
	assert(axe>=0)
	assert(Residents.unclaimed(s,"axe")==0 and s.equipment.axe==1)
	assert(Disk.FAIR_KITS==Trades.LABELS.keys().slice(42))
	s.equipment.whisk=0
	s.opponent.equipment.lute=3
	var expected:=s.duplicate(true)
	var record:={"version":7,"state":s,"center":Vector2(12,-44),"zoom":1.7}
	for town in [s,s.opponent]:
		for key in Disk.FAIR_KITS:
			if town.equipment[key]==1:town.equipment.erase(key)
	var wrong: Dictionary=record.duplicate(true)
	wrong.state.opponent.equipment.erase("axe")
	assert(not disk.migrate(wrong))
	assert(disk.migrate(record) and record.version==Disk.VERSION and s==expected)
	assert(disk.migrate(record) and s==expected)
	assert(Residents.unclaimed(s,"axe")==0)
	for tick in 300:
		sim.advance()
		if s.people[axe].tool=="axe":break
	assert(s.people[axe].tool=="axe" and s.equipment.axe==0 and disk.valid(record))
	s.equipment.erase("ingot")
	assert(not disk.migrate(record))
	print("PASS one-time fair tools in both Halls, claimed axe still collected, depleted and extra stock retained, missing gear rejected")
	quit()
