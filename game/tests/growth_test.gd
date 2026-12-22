extends SceneTree

const Growth = preload("growth.gd")
const Town = preload("../core/voyage.gd")
const Saves = preload("../storage/saves.gd")

func _init() -> void:
	var race := Town.new()
	race.begin(144,"race")
	Growth.reach_light(race)
	assert(race.rival.s.ribbon)
	Growth.expand(race)
	var town = race.rival
	var ready := 0
	for cell in town.s.sites:
		assert(town.connected(cell))
		if town.s.sites[cell].ready:
			ready += 1
	print("After %.1f minutes  ·  %d buildings  ·  %d sites  ·  %d road sections  ·  %d deliveries  ·  %d paved roads" % [
		town.s.tick/600.0,ready,town.s.sites.size()-ready,town.s.carriers.size(),town.s.deliveries,town.s.paving.size()])
	# Settlers II claims, plot sizes and garrisons leave room for fewer
	# buildings than the former rules (29 and 10 paved roads at 44.8 min;
	# the rival's well rests after the water chapter, so less traffic; since
	# workers bring their goods to the flag, nobody wears out the doorsteps).
	assert(ready >= 26 and town.s.carriers.size() >= 40,str([ready,town.s.carriers.size()]))
	assert(town.s.paving.size() >= 6 and town.s.deliveries > 1500)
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
