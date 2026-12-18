extends SceneTree

const Town=preload("../core/voyage.gd")
const Disk=preload("saves.gd")
const G=Town.G

func _init() -> void:
	var sim:=Town.new()
	sim.begin(144,"race")
	var disk:=Disk.new()
	var s:=sim.s
	var tools:Dictionary=s.equipment.duplicate()
	for t in [s,s.opponent]:
		t.sites[G.HOME].stock.merge({"tools":9,"woodkit":3})
		t.priority_good="tools"
		t.made.tools=2
		t.history.append({"tools":2,"woodkit":3})
		t.tool_orders=["axe"]
	sim.request(G.HOME,sim.of_kind("lodge"),"woodkit")
	var old:={"version":11,"state":s,"center":Vector2.ZERO,"zoom":1.,"name":"tools"}
	var conflict:=old.duplicate(true)
	conflict.state.sites[G.HOME].stock.nails=1
	assert(not disk.migrate(conflict))
	assert(disk.migrate(old) and disk.valid(old))
	for t in [s,s.opponent]:
		assert(t.sites[G.HOME].stock.nails==9 and t.sites[G.HOME].stock.peg==3)
		assert(t.priority_good=="nails" and t.made.nails==2)
		assert(t.history.back()=={"nails":2,"peg":3} and t.tool_orders==["axe"])
	assert(s.freight[s.serial-1].good=="peg" and old.name=="tools")
	assert(s.equipment==tools and disk.migrate(old) and s.equipment==tools)
	var bad:=old.duplicate(true)
	bad.state.sites[G.HOME].stock["kit/axe"]=1
	assert(not disk.valid(bad))
	print("PASS prior trade stock, histories, orders and both shores migrated once without issuing tools")
	quit()
