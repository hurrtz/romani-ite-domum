extends SceneTree

const Town = preload("../core/voyage.gd")
const Layout = preload("workshop_town.gd")

# Thirty workshops open at once from a full headquarters and nobody looks
# after them. Surplus goods crowd the flags, as they do in Settlers II, but
# carriers keep swapping and the town keeps working. A swap rule that looked
# at one particular place once let such a town stand still for good.
func _init() -> void:
	var sim := Town.new()
	sim.begin(144,"village")
	Layout.plan(sim)
	var delivered:int = sim.s.deliveries
	var boards:int = sim.s.made.get("board",0)
	var fewest := 99999
	for period in 5:
		for tick in 2000:sim.advance()
		fewest = mini(fewest,sim.s.deliveries-delivered)
		delivered = sim.s.deliveries
	# One that stood still would deliver next to nothing.
	assert(fewest>=150,"Only %d deliveries in 200 s"%fewest)
	assert(sim.s.made.board-boards>60,str(sim.s.made.board-boards))
	print("PASS a crowded town of %d sites keeps at least %d deliveries in every 200 s"%[sim.s.sites.size(),fewest])
	quit()
