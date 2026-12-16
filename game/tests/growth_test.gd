extends SceneTree

const Growth = preload("growth.gd")
const Town = preload("../core/voyage.gd")
const Saves = preload("../storage/saves.gd")

func _init() -> void:
	var race := Town.new()
	race.begin(144,"race")
	for i in 4330:
		race.advance()
	assert(race.rival.s.ribbon)
	Growth.expand(race)
	var town = race.rival
	var ready := 0
	for cell in town.s.sites:
		assert(town.connected(cell))
		if town.s.sites[cell].ready:
			ready += 1
	print("After %.1f minutes  ·  %d buildings  ·  %d sites  ·  %d carriers  ·  %d deliveries  ·  %d paved roads" % [
		town.s.tick/600.0,ready,town.s.sites.size()-ready,town.s.carriers.size(),town.s.deliveries,town.s.paving.size()])
	assert(ready >= 45 and town.s.carriers.size() >= 40)
	assert(town.s.paving.size() >= 20 and town.s.deliveries > 1500)
	assert(town.s.history.size() == 36)
	var snapshot := {"state":race.s.duplicate(true),"center":Vector2.ZERO,"zoom":1.0,"version":Saves.VERSION}
	assert(Saves.new().valid(snapshot))
	var resumed := Town.new()
	resumed.restore(snapshot.state)
	for i in 420:
		race.advance()
		resumed.advance()
	assert(resumed.s == race.s)
	print("PASS expanded race with a large paved network and exact resumption")
	quit()
