extends RefCounted

const Book=preload("catalog.gd")
const COST:={"log":2,"board":4}
const SECONDS:=12.

static func target(town,yard:int) -> int:
	var chosen:=-1
	var best:=INF
	for cell in town.s.sites:
		var b:Dictionary=town.s.sites[cell]
		if b.kind!="pier" or not b.ready or b.closing or b.has("light_hull"):continue
		if not town.connected(cell) or not town.open_trip(yard,cell):continue
		var route:Dictionary=town.journey(yard,cell)
		if route.path and route.time<best:
			chosen=cell
			best=route.time
	return chosen

static func order(town,cell:int) -> String:
	var s:Dictionary=town.s
	var yard:int=town.of_kind("yard")
	if yard<0 or not s.sites[yard].ready:return "Complete a shipyard to order a lighter boat"
	var b:Dictionary=s.sites[yard]
	if b.has("skiff_for"):return "The shipyard is already building a rowing boat"
	if not town.connected(yard):return "Connect the shipyard to a Hall"
	var hut:=target(town,yard) if cell==yard else cell
	var site:Dictionary=s.sites.get(hut,{})
	if site.get("kind")!="pier" or not site.ready or site.closing or site.has("light_hull"):
		return "Choose a fishing hut that still needs a lighter boat"
	if not town.connected(hut) or not town.open_trip(yard,hut) or not town.route(yard,hut):
		return "Connect the fishing hut and shipyard by road"
	b.skiff_for=hut
	b.ship_progress=b.progress
	b.progress=0.
	return ""

static func cancel(b:Dictionary) -> void:
	if not b.has("skiff_for"):return
	b.progress=b.ship_progress
	b.erase("ship_progress")
	b.erase("skiff_for")

static func remove(town,cell:int) -> void:
	var yard:int=town.of_kind("yard")
	if yard<0:return
	var b:Dictionary=town.s.sites[yard]
	if cell==yard or b.get("skiff_for")==cell:cancel(b)

static func work(town,b:Dictionary) -> void:
	b.progress+=town.STEP
	if b.progress+.0001<SECONDS:return
	var hut:Dictionary=town.s.sites[b.skiff_for]
	town.consume(b,COST)
	hut.light_hull=hut.progress==0.
	town.notice("Town",b.skiff_for,"Your new rowing boat is ready for the next trip")
	cancel(b)

static func valid(s:Dictionary) -> bool:
	for cell in s.sites:
		var b:Dictionary=s.sites[cell]
		if b.has("light_hull") and (b.kind!="pier" or not b.ready or not b.light_hull is bool):return false
		if b.has("skiff_for")!=b.has("ship_progress"):return false
		if not b.has("skiff_for"):continue
		if b.kind!="yard" or b.closing or not b.ready or not b.skiff_for is int or b.progress>=SECONDS:return false
		var hut:Dictionary=s.sites.get(b.skiff_for,{})
		if hut.get("kind")!="pier" or not hut.ready or hut.closing or hut.has("light_hull"):return false
		if not b.ship_progress is float or not is_finite(b.ship_progress) or b.ship_progress<0.:return false
		if b.stage==Book.STAGES.size():
			if b.ship_progress!=0.:return false
		elif b.ship_progress>=Book.STAGES[b.stage].seconds:return false
	return true
