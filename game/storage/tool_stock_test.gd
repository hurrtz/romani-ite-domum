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
	var record:={"version":Disk.VERSION,"state":s,"center":Vector2.ZERO,"zoom":1.}
	for t in [s,s.opponent]:
		t.tool_orders=["axe"]
		t.priority_good="iron"
		t.made.iron=2
		t.history.append({"iron":2,"board":3})
		assert(disk.valid(record))
		var stock:Dictionary=t.sites[G.HOME].stock
		for bad in ["tools","woodkit","nails","peg","kit/axe"]:
			stock[bad]=1
			assert(not disk.valid(record))
			stock.erase(bad)
	assert(s.equipment==tools and disk.valid(record))
	print("PASS both shores preserve orders and equipment and reject obsolete stock")
	quit()
