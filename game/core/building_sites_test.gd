extends SceneTree

const Town=preload("voyage.gd")
const G=Town.G
const Size=Town.Blueprint.Size
const Shift=preload("../tests/shift.gd")
const Disk=preload("../storage/saves.gd")

func sizes() -> void:
	var sim:=Town.new()
	sim.begin(144,"village")
	for kind in Town.Book.NAMES:
		assert(Town.Blueprint.size_of(kind) in [Size.SMALL,Size.MEDIUM,Size.LARGE])
	for name in ["hall","fort","citadel","terrace"]:
		assert(Town.Blueprint.size_of(name)==Size.LARGE)
	for cell in [G.HOME,G.HOME+1,G.at(80,0),G.at(2,-3)]:assert(sim.capacity(cell)==Size.NONE)
	var plots:=[G.at(-5,3),G.at(-4,4),G.at(-6,-2)]
	var builds:=["house","court","terrace"]
	for i in 3:
		var cell:int=plots[i]
		assert(sim.capacity(cell)==i+1)
		for j in 3:
			var town:=Town.new()
			town.restore(sim.s.duplicate(true))
			var kind:String=builds[j]
			var why:=town.can_build(cell,kind)
			assert(why.is_empty()==(j<=i),str([i,j,why]))
			assert(town.build(cell,kind)==why)
			if j<=i:
				assert(town.capacity(cell)==Size.NONE and town.s.sites[cell].kind==kind)
			else:
				assert(why.begins_with("Steep slope") and not town.s.sites.has(cell))
				assert(town.s.roads==sim.s.roads)
	print("PASS three foundation sizes, nine real construction orders and no rejected spur")

func crowding() -> void:
	var sim:=Town.new()
	sim.begin(144,"shore")
	var s:=sim.s
	var cell:=G.at(-6,-2)
	assert(sim.capacity(cell)==Size.LARGE)
	var ring:=G.ROADS.map(func(d):return cell+d)
	for p in ring:assert(s.land[p]=="" and not s.sites.has(p) and not s.roads.has(p))
	for i in 4:s.land[ring[i]]="tree" if i%2==0 else "rock"
	s.roads[ring[4]]=true
	assert(sim.capacity(cell)==Size.LARGE)
	s.roads[ring[5]]=true
	assert(sim.capacity(cell)==Size.MEDIUM and Town.Lots.issue(s,cell,"fort").begins_with("Tight clearance"))
	s.land[ring[0]]=""
	assert(sim.capacity(cell)==Size.LARGE)
	s.plots[ring[0]]=G.HOME
	assert(sim.capacity(cell)==Size.MEDIUM)
	s.plots.clear()
	s.land[ring[1]]=""
	assert(sim.capacity(cell)==Size.LARGE)
	print("PASS ground clearance responds to trees, granite, reserved plantings and road extensions")

func terrace() -> void:
	var town:=Town.new()
	town.begin(144,"village")
	var cell:=G.at(-2,3)
	assert(town.capacity(cell)==Size.SMALL and town.can_build(cell,"fort"))
	assert(town.build(cell,"well")=="")
	assert(Shift.until(town,func():return town.s.sites[cell].ready))
	assert(town.retire(cell)=="")
	assert(Shift.until(town,func():return not town.s.sites.has(cell)))
	assert(town.capacity(cell)==Size.LARGE)
	var d:=Disk.new()
	var state:=bytes_to_var(var_to_bytes(town.s)) as Dictionary
	assert(d.valid({"version":d.VERSION,"state":state,"center":Vector2.ZERO,"zoom":1.}))
	var saved:=Town.new()
	saved.restore(state)
	assert(saved.capacity(cell)==Size.LARGE and saved.build(cell,"fort")=="")
	print("PASS levelling a well leaves a larger foundation through salvage and reload")

func _init() -> void:
	sizes()
	crowding()
	terrace()
	quit()
