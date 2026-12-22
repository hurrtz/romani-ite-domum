extends RefCounted

const Book = preload("catalog.gd")

# A trace is advice about the paused island. Never create a reservation or
# count the next workshop buffer as something needed for the current batch.
static func orders(town, cell: int) -> Array:
	var site: Dictionary = town.s.sites.get(cell,{})
	var rows := []
	if site.is_empty() or site.closing:
		return rows
	var needs: Dictionary = town.needs(site)
	for good in needs:
		var here: int = town.input_count(cell,good)
		if here>=needs[good]:
			continue
		var due: int = town.incoming(cell,good)
		var short := maxi(0,needs[good]-here-due)
		var path := follow(town,cell,good)
		rows.append({"good":good,"need":needs[good],"here":here,"due":due,"short":short,
			"parcel":parcel(town,cell,good),"steps":path})
	return rows

static func parcel(town, dest: int, good: String) -> int:
	# Several sites can be waiting for this same item. Prefer a load
	# already picked up, and only one addressed to this building.
	var waiting := -1
	for id in town.s.freight:
		var delivery: Dictionary = town.s.freight[id]
		if delivery.to==dest and delivery.good==good:
			if delivery.aboard:
				return id
			waiting=id
	return waiting

static func follow(town, cell: int, good: String) -> Array:
	var trail := []
	var seen := {}
	while true:
		var b: Dictionary = town.s.sites[cell]
		var step := {"to":cell,"good":good,"cell":cell,"kind":b.kind,"state":""}
		trail.append(step)
		if cell in seen:
			step.state="loop"
			break
		seen[cell]=true
		if b.paused or not town.connected(cell):
			step.state="paused" if b.paused else "road"
			break
		if not town.missing(cell,true).has(good):
			step.parcel=parcel(town,cell,good)
			var delivery: Dictionary=town.s.freight[step.parcel]
			step.cell=delivery.from
			step.kind=town.Landmarks.origin(town.s,step.cell) if town.s.sites.has(step.cell) or town.s.landmarks.has(step.cell) else ""
			step.state="moving" if delivery.aboard else "pickup"
			break
		var src: int = town.source_for(cell,good)
		if src>=0:
			step.state="busy" if town.s.freight.size()>=town.manifest_limit() else "free"
			step.cell=src
			step.kind=town.s.sites[src].kind
			step.units=town.available(src,good)
			break
		# Newly made surplus can already be on its way to the Hall.
		# It becomes available for another order only after arrival.
		var replenishment := parcel(town,town.G.HOME,good)
		if replenishment>=0:
			step.parcel=replenishment
			step.cell=town.G.HOME
			step.kind="hall"
			step.state="inbound"
			break
		cell = producer(town,cell,good)
		step.cell=cell
		if cell<0:
			step.kind=Book.producers(good).front()
			step.state="plan"
			break
		var maker: Dictionary = town.s.sites[cell]
		step.kind=maker.kind
		if maker.paused or not town.connected(cell):
			step.state="paused" if maker.paused else "road"
			break
		if maker.ready:
			var full: String = town.rack_full(cell)
			if full:
				step.state="full"
				step.rack=full
				break
		var inputs: Dictionary = town.missing(cell)
		if inputs.is_empty():
			step.state=working(town,cell,step)
			break
		step.state="supply" if maker.ready else "build"
		good=ingredient(town,cell,inputs)
	return trail

static func producer(town, dest: int, good: String) -> int:
	var chosen := -1
	var best := []
	for cell in town.s.sites:
		var b: Dictionary = town.s.sites[cell]
		if b.closing or not Book.makes(b.kind,good):
			continue
		var road: bool = town.connected(cell)
		var available: bool = road and not b.paused
		var distance: float = town.journey(cell,dest).time if road and cell!=dest else 0
		var score := [int(available),int(b.ready),int(town.producing(cell)),
			int(not b.ready or not town.rack_full(cell)),
			int(town.missing(cell,true).is_empty()),int(road),-distance]
		if score>best:
			best=score
			chosen=cell
	return chosen

static func ingredient(town, cell: int, inputs: Dictionary) -> String:
	# Follow an unsourced need before one waiting for dispatch. If every
	# unit is committed, follow the oldest ingredient on the recipe.
	var short: Dictionary = town.missing(cell,true)
	for good in short:
		if town.source_for(cell,good)<0:
			return good
	return (inputs if short.is_empty() else short).keys().front()

static func working(town, cell: int, step: Dictionary) -> String:
	var maker: Dictionary = town.s.sites[cell]
	if not maker.ready:
		return "assembly"
	if town.Assignments.status(maker):
		return "crew"
	if maker.kind=="quarry" and not town.gathering_routes(cell,"quarry"):
		return "granite"
	if maker.kind=="pier" and not maker.has("fishing") and not town.Fishery.reachable(town,cell):
		return "fish"
	if maker.kind=="hunter" and not maker.has("hunt"):
		if town.Hunter.choose(town.s,cell).is_empty():
			return "wildlife"
	if maker.kind=="lodge" and not maker.has("harvest") and town.Woodland.choose(town.s,cell).is_empty():
		var stumps:Array=town.Forester.clearings(town,cell)
		if stumps:
			var coverage: Dictionary = town.Forester.coverage(town,stumps)
			if not coverage.active:
				step.hut=coverage.hut
				return "forester"
		return "trees"
	return "working" if town.Assignments.ready(maker) else "crew"
