extends SceneTree

const Economy = preload("economy.gd")
const G = preload("grid.gd")

func _init() -> void:
	var v := Economy.new()
	v.start()
	# Settlers II has no cap on goods under way.
	assert(v.manifest_limit() == Economy.MANIFEST and v.s.carriers.size() == v.sections.lines.size())
	# RttR headquarters wares plus what the prepared workshops hold.
	var opening: Dictionary = Economy.Options.HEADQUARTERS[1].goods
	var logs: int = opening.log+3
	var blocks: int = opening.stone+2
	assert(v.total_stock().log == logs and v.total_stock().stone == blocks)
	# Medium plots of the prepared village: the saw between the southern
	# streets, the mill east of them behind an unconnected door flag.
	var mill := G.at(5, 3)
	assert(v.build(G.at(1, 2), "saw") == "")
	assert(v.build(mill, "mill", false) == "")
	assert(not v.connected(mill))
	for i in range(20):
		v.advance()
		assert(v.total_stock().log == logs)
		assert(v.total_stock().stone == blocks)
	assert(v.count("saw") == 0)
	assert(v.s.deliveries == 0)
	for i in range(1700):
		v.advance()
	assert(v.count("saw") == 1)
	assert(v.s.made.board > 0)
	assert(v.s.deliveries > 20)
	assert(v.count("mill") == 0)
	assert(v.s.sites[mill].stock.is_empty())
	assert(v.pave(mill, G.at(4, 1)) == "")
	assert(v.connected(mill))
	# The forester’s saplings fall differently whenever the pace changes.
	var bakery := -1
	for cell in G.near(G.at(3, 6), 4.):
		if v.can_build(cell, "oven") == "":
			bakery = cell
			break
	assert(bakery >= 0 and v.build(bakery, "oven") == "")
	# Settlers II bakes with flour and water.
	var spring := -1
	for cell in G.near(bakery, 8.):
		if v.can_build(cell, "well") == "":
			spring = cell
			break
	assert(spring >= 0 and v.build(spring, "well") == "")
	for i in range(3900):
		v.advance()
		if i % 10 == 0:
			for cell in v.s.sites:
				for good in v.s.sites[cell].stock:
					assert(v.available(cell, good) >= 0)
	# Nobody lives in homes, so nobody sits down to supper.
	assert(v.s.made.bread >= 4 and v.s.eaten == 0)
	assert(v.manifest_limit() == Economy.MANIFEST and v.s.carriers.size() == v.sections.lines.size())
	assert(v.total_stock().log == logs + v.s.made.log - v.s.made.board)
	assert(v.total_stock().stone == blocks + v.s.made.stone - 6)
	assert(v.s.history.size()==36)
	for i in 80: v.advance()
	assert(v.s.tick%100==0 and v.s.history.back()==v.total_stock())
	print("PASS cargo conservation, manual connections, timber, bread and growth")
	quit()
