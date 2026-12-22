extends SceneTree

const Town = preload("../core/voyage.gd")
const Layout = preload("workshop_town.gd")
const Disk = preload("../storage/saves.gd")
const Modest = preload("modest.gd")
const G = Town.G
const Book = Town.Book

func _init() -> void:
	var sim := Town.new()
	sim.begin(144,"village")
	Modest.shrink(sim)
	# (1, 2) is an open inland medium plot; (6, 3) is dry ground beside the
	# shore. Settlers II lets both take a salt pan or sand pit; only a
	# coast within seven points of the flag lets it work.
	assert(not G.coast(sim.s.land,G.at(1,2)))
	for kind in ["saltern","sandpit"]:
		assert(sim.can_build(G.at(1,2),kind)=="")
		assert(sim.can_build(G.at(6,3),kind)=="")
		assert(sim.Fishery.shore(sim.s,G.at(6,3),Book.SHORE_WORK[kind]))
	# A Settlers II woodcutter rests between trips: two more lodges by the
	# western wood keep the timber coming for all these sites. The Hall
	# holds two more axes for their woodcutters.
	sim.s.equipment.axe+=2
	Layout.develop(sim,[[-5,0,"lodge"],[-4,-2,"lodge"]])
	Layout.develop(sim,Layout.GARDEN)
	for tick in 16000:
		sim.advance()
		if sim.s.made.get("meal",0)>=3 and sim.s.made.get("cider",0)>=2:
			break
	for good in Book.SHELVES.Harvest:
		assert(sim.s.made.get(good,0)>0,"Never made "+good)
		var total := 0
		for site in sim.s.sites.values():
			if site.ready and Book.RECIPES.has(site.kind):
				var r: Dictionary = Book.RECIPES[site.kind]
				total+=int(site.output/float(r.units))*int(r.needs.get(good,0))
		assert(total+sim.total_stock()[good]==sim.s.made[good],"Lost or duplicated "+good)
	assert(sim.s.guards.size()==4 and sim.of_kind("post")==-1)
	assert(not sim.s.has("shells"))
	var disk := Disk.new()
	assert(disk.valid({"version":disk.VERSION,"state":sim.s,"center":Vector2.ZERO,"zoom":1.0}))
	print("PASS domestic cider and meals without imports (pickets claim room) after %.1f s" % (sim.s.tick*sim.STEP))
	quit()
