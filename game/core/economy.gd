extends "village.gd"

const HZ := 10
const STEP := 1.0 / HZ
const LOCAL_LIMIT := 6
const STORE_LIMIT := 32
const SUPPER := 42 * HZ

func start(world_seed := 144) -> void:
	super.start(world_seed)
	resize_crew()
	dispatch()

func people() -> int:
	return 7 + count("house") * 3

func fed() -> int:
	var total := 0
	for site in s.sites.values():
		if site.kind == "house" and site.served > s.tick:
			total += 1
	return total

func resize_crew() -> void:
	var capacity := people()
	for i in range(s.carriers.size(), capacity):
		s.carriers.append({
			"id": i, "cell": G.HOME, "path": [], "cursor": 0, "part": 0.0, "wait": 0,
			"from": -1, "to": -1, "pick": -1, "good": "", "aboard": false
		})
	for i in range(s.carriers.size() - 1, capacity - 1, -1):
		if not s.carriers[i].path.is_empty():
			break
		s.carriers.pop_back()

func amount(cell: int, good: String) -> int:
	return s.sites[cell].stock.get(good, 0)

func available(cell: int, good: String) -> int:
	var left := amount(cell, good)
	for person in s.carriers:
		if person.from == cell and not person.aboard and person.good == good:
			left -= 1
	return left

func incoming(cell: int, good: String) -> int:
	var count_goods := 0
	for person in s.carriers:
		if person.to == cell and person.good == good:
			count_goods += 1
	return count_goods

func total_stock() -> Dictionary:
	var result := {}
	for good in Book.GOODS:
		result[good] = 0
	for site in s.sites.values():
		for good in site.stock:
			result[good] += site.stock[good]
	for person in s.carriers:
		if person.aboard:
			result[person.good] += 1
	return result

func order() -> Dictionary:
	return Book.ORDERS[s.orders % Book.ORDERS.size()]

func needs(b: Dictionary) -> Dictionary:
	if not b.ready:
		return Book.COST[b.kind]
	if b.kind == "wharf":
		return order().cargo
	if b.kind == "yard":
		return Book.STAGES[b.stage].needs if b.stage < Book.STAGES.size() else {}
	if Book.RECIPES.has(b.kind):
		return Book.RECIPES[b.kind].needs
	return {}

func missing(cell: int, include_routes := false) -> Dictionary:
	var target := needs(s.sites[cell])
	var result := {}
	for good in target:
		var left: int = target[good] - amount(cell, good)
		if include_routes:
			left -= incoming(cell, good)
		if left > 0:
			result[good] = left
	return result

func supplies(cell: int, good: String) -> bool:
	var site: Dictionary = s.sites[cell]
	if not site.ready or not connected(cell):
		return false
	return cell == G.HOME or Book.RECIPES.get(site.kind,{}).get("out","") == good

# Report physical stock in disjoint categories. A reservation is still on
# the source shelf. It becomes cargo only when a resident collects it.
func stock_report(good: String) -> Dictionary:
	var report := {
		"free":0, "booked":0, "moving":0, "held":0,
		"producer":"", "workshops":[], "requests":[]
	}
	for kind in Book.RECIPES:
		if Book.RECIPES[kind].out == good:
			report.producer = kind
			break
	for person in s.carriers:
		if person.good == good and person.aboard:
			report.moving += 1
	for cell in s.sites:
		var site: Dictionary = s.sites[cell]
		var stock := amount(cell,good)
		if stock > 0:
			var usable := available(cell,good)
			report.booked += stock - usable
			if supplies(cell,good):
				report.free += usable
			else:
				report.held += usable
		if site.closing:
			continue
		if site.kind == report.producer:
			report.workshops.append(cell)
		if not site.paused:
			var target: int = needs(site).get(good,0)
			if target <= stock:
				continue
			var due := incoming(cell,good)
			if target - stock > due:
				report.requests.append({"cell":cell,"missing":target-stock-due,"incoming":due})
	return report

func source_for(dest: int, good: String) -> int:
	var nearest := -1
	var best := G.COUNT * 10
	for i in s.sites:
		if i == dest or not supplies(i,good) or available(i, good) <= 0:
			continue
		var distance := G.duration(route(i,dest),s.paving)
		if distance > 0 and distance < best:
			best = distance
			nearest = i
	return nearest

func assign(person: Dictionary, src: int, dst: int, good: String) -> void:
	var walk := route(person.cell, src).duplicate()
	person.pick = walk.size() - 1
	walk.append_array(route(src, dst).slice(1))
	person.path = walk
	person.from = src
	person.to = dst
	person.good = good
	person.cursor = 0
	person.part = 0.0
	if person.pick == 0:
		collect(person)

func collect(person: Dictionary) -> void:
	assert(amount(person.from, person.good) > 0)
	s.sites[person.from].stock[person.good] -= 1
	person.aboard = true

func request(idle: Array, src: int, dst: int, good: String) -> void:
	if src < 0 or idle.is_empty():
		return
	var candidate := -1
	var minimum := G.COUNT * 10
	for j in idle.size():
		var walk := route(idle[j].cell, src)
		var time := G.duration(walk,s.paving)
		if time < minimum:
			minimum = time
			candidate = j
	if candidate >= 0:
		assign(idle.pop_at(candidate), src, dst, good)

func dispatch() -> void:
	var idle := []
	for p in s.carriers:
		if p.path.is_empty() and p.wait <= 0 and p.id < people():
			idle.append(p)
	if idle.is_empty():
		return
	# Orders in progress outrank storage. Prioritized, unfinished, then operating sites.
	var queues := [[], [], []]
	for cell in s.sites:
		var b: Dictionary = s.sites[cell]
		if b.paused or not connected(cell) or cell == G.HOME:
			continue
		var rank := 0 if b.priority else (2 if b.ready else 1)
		queues[rank].append(cell)
	for group in queues:
		for cell in group:
			var b: Dictionary = s.sites[cell]
			if b.kind == "house" and b.ready:
				if b.served - s.tick > HZ * 7 or amount(cell, "fish") + amount(cell, "bread") > 0:
					continue
				if incoming(cell, "fish") + incoming(cell, "bread") > 0:
					continue
				for good in ["fish", "bread"]:
					var src := source_for(cell, good)
					if src >= 0:
						request(idle, src, cell, good)
						break
			else:
				var target := needs(b)
				for good in target:
					var want: int = target[good]
					if b.ready and Book.RECIPES.has(b.kind):
						want *= 2
					var remaining := want - amount(cell, good) - incoming(cell, good)
					for n in range(remaining):
						var src := source_for(cell, good)
						if src < 0:
							break
						request(idle, src, cell, good)
						if idle.is_empty():
							return
			if idle.is_empty():
				return
	# Return surplus to the store. Leave room for consignments already coming home.
	for cell in s.sites:
		var b: Dictionary = s.sites[cell]
		if not b.ready or not Book.RECIPES.has(b.kind) or not connected(cell):
			continue
		var out: String = Book.RECIPES[b.kind].out
		var space := STORE_LIMIT - amount(G.HOME, out) - incoming(G.HOME, out)
		for n in range(mini(available(cell, out), space)):
			request(idle, cell, G.HOME, out)
			if idle.is_empty():
				return
	# Unoccupied residents visit neighbours. Leave capacity for new assignments.
	if idle.size() > 2 and s.tick % 15 == 0:
		var index := floori(s.tick / 15.0)
		var dest: int = s.sites.keys()[index % s.sites.size()]
		var p: Dictionary = idle[index % idle.size()]
		if dest != p.cell and connected(dest) and s.sites[dest].ready and not s.sites[dest].closing:
			p.path = route(p.cell, dest)
			p.cursor = 0
			p.part = 0.0
			p.to = dest

func arrive(person: Dictionary) -> void:
	if person.aboard:
		var bag: Dictionary = s.sites[person.to].stock
		bag[person.good] = bag.get(person.good, 0) + 1
		s.deliveries += 1
	person.path = []
	person.cursor = 0
	person.part = 0.0
	person.pick = -1
	person.wait = 3 + person.id % 5
	person.aboard = false
	person.good = ""
	person.from = -1
	person.to = -1

func walk() -> void:
	var speed := 1.0 + 0.25 * fed() / maxi(1, count("house"))
	var used := {}
	for p in s.carriers:
		if p.path.is_empty():
			if p.wait > 0:
				p.wait -= 1
			continue
		var next: int = p.path[p.cursor + 1]
		var edge: int = mini(next, p.cell) * G.COUNT + maxi(next, p.cell)
		var ahead: int = used.get(edge, 0)
		used[edge] = ahead + 1
		var cost := G.time_cost(p.cell,next,s.paving)
		var queue_delay := 0.28 if cost == 10 else 0.13
		p.stride = speed * (0.95 + 0.04 * (p.id % 4)) * STEP * 10.0 / cost / (1.0 + queue_delay * ahead)
		p.part += p.stride
		if p.part < 1:
			continue
		p.part -= 1.0
		p.cursor += 1
		p.cell = next
		if s.roads.has(next):
			s.traffic[next] = s.traffic.get(next, 0.0) + 1.0
		if p.cursor == p.pick:
			collect(p)
		if p.cursor == p.path.size() - 1:
			arrive(p)

func work_seconds(site: Dictionary) -> float:
	if not site.ready:
		return 18.0 if site.kind == "light" else 4.0
	if site.kind == "wharf":
		return 10.0
	if site.kind == "yard" and site.stage < Book.STAGES.size():
		return Book.STAGES[site.stage].seconds
	return Book.RECIPES.get(site.kind, {}).get("seconds", 1.0)

func consume(b: Dictionary, goods: Dictionary) -> void:
	for good in goods:
		b.stock[good] -= goods[good]
		assert(b.stock[good] >= 0)

func producing(cell: int) -> bool:
	var b: Dictionary = s.sites[cell]
	if not b.ready or b.paused or not Book.RECIPES.has(b.kind) or not connected(cell):
		return false
	return amount(cell, Book.RECIPES[b.kind].out) < LOCAL_LIMIT and missing(cell).is_empty()

func work(cell: int) -> void:
	var b: Dictionary = s.sites[cell]
	if b.paused or not connected(cell):
		return
	if not b.ready:
		if not missing(cell).is_empty():
			return
		b.progress += STEP
		if b.progress + 0.0001 >= work_seconds(b):
			consume(b, Book.COST[b.kind])
			b.ready = true
			b.progress = 0.0
			notify(Book.NAMES[b.kind] + " completed")
			if b.kind == "farm":
				revision += 1
			if b.kind == "post":
				reindex()
			if b.kind == "house":
				resize_crew()
		return
	if b.kind == "house":
		if b.served <= s.tick:
			for food in ["fish", "bread"]:
				if amount(cell, food) >= 1:
					b.stock[food] -= 1
					b.served = s.tick + SUPPER
					s.eaten += 1
					break
		return
	if b.kind == "yard":
		if b.stage == Book.STAGES.size() or not missing(cell).is_empty():
			return
		b.progress += STEP
		if b.progress + 0.0001 >= work_seconds(b):
			consume(b, needs(b))
			b.progress = 0.0
			b.stage += 1
			if b.stage == Book.STAGES.size():
				s.launch_tick = s.tick
				s.shells += Book.LAUNCH_REWARD
				notify("Skylark launched  ·  +%d shells" % Book.LAUNCH_REWARD)
			else:
				notify("Shipyard  ·  " + Book.STAGES[b.stage].name)
		return
	if b.kind == "wharf":
		if missing(cell).is_empty():
			b.progress += STEP
			if b.progress + 0.0001 >= work_seconds(b):
				var paid := order()
				consume(b, paid.cargo)
				b.progress = 0.0
				s.shells += paid.pay
				s.last_sailing = s.tick
				s.orders += 1
				notify("%s  ·  +%d shells" % [paid.name, paid.pay])
		return
	if not Book.RECIPES.has(b.kind):
		return
	var recipe: Dictionary = Book.RECIPES[b.kind]
	if not producing(cell):
		return
	b.progress += STEP
	if b.progress + 0.0001 >= work_seconds(b):
		consume(b, recipe.needs)
		b.stock[recipe.out] = amount(cell, recipe.out) + recipe.units
		s.made[recipe.out] = s.made.get(recipe.out, 0) + recipe.units
		b.output += recipe.units
		b.progress = 0.0

func advance() -> void:
	s.tick += 1
	walk()
	for cell in s.sites:
		work(cell)
	if s.tick % 5 == 0:
		if s.carriers.size() > people():
			resize_crew()
		dispatch()
	if s.tick % HZ == 0:
		for cell in s.traffic:
			s.traffic[cell] *= 0.96
	if s.tick % (HZ * 10) == 0:
		s.history.append(total_stock())
		if s.history.size() > 36:
			s.history.pop_front()
