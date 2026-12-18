extends "charter.gd"

# A trading neighbour uses the same production, stocks, road and site commands.
# Decisions are separated by a work shift. Waiting for cargo costs real time.
const SHIFT := 32 * HZ

func begin(world_seed: int, culture := 0, options := Options.STANDARD, original:=false) -> void:
	start(world_seed,culture,options,original)
	s.mode = "guild"

func choose() -> String:
	if s.ribbon:
		return ""
	if count("lodge",false)==0:
		return "lodge"
	if count("quarry",false)==0:
		return "quarry"
	if count("forester",false) == 0:
		return "forester"
	if count("saw",false) < 1:
		return "saw"
	if count("house",false) < 2:
		return "house"
	if count("farm",false)==0:
		return "farm"
	if count("mill",false) < 1:
		return "mill"
	if count("oven",false) < 1:
		return "oven"
	if count("pier",false)==0:
		return "pier"
	if count("wharf",false) < 1:
		return "wharf"
	if count("fold",false) < 1:
		return "fold"
	if count("loom",false) < 1:
		return "loom"
	if count("house",false) < 3:
		return "house"
	if s.orders >= 3 and count("light",false) == 0:
		return "light"
	return ""

func location(kind: String) -> int:
	var focus := G.HOME
	if kind in ["saw","forester"]:
		focus = of_kind("lodge")
	elif kind == "mill":
		focus = of_kind("farm")
	elif kind == "oven":
		focus = of_kind("mill")
	elif kind == "loom":
		focus = of_kind("fold")
	var best := INF
	var choice := -1
	for cell in open_land:
		if can_build(cell,kind,false) != "":
			continue
		if kind not in Book.COASTAL and G.coast(s.land,cell):
			continue
		var road := spur(cell)
		if road.is_empty():
			continue
		var crosses_cove := false
		for n in road:
			if n != cell and not s.roads.has(n) and G.coast(s.land,n):
				crosses_cove = true
		if crosses_cove:
			continue
		var score := 3.2 * road.size() + G.offset(cell).distance_to(G.offset(focus))
		score += G.offset(cell).length() * 0.3 + fmod(G.seed_key(cell)*0.577 + s.seed*0.018, 1.0)*0.9
		if score < best:
			best = score
			choice = cell
	return choice

# When a cove lies beyond the middle of an unbroken road, use the
# normal flag order to open that side of the street.
func junction(kind: String) -> int:
	for cell in open_land:
		if kind not in Book.COASTAL and G.coast(s.land,cell): continue
		if can_build(cell,kind,false)!="": continue
		var flag:=branch_point(cell)
		if flag>=0: return flag
	return -1

func advance() -> void:
	super.advance()
	if s.tick % SHIFT != 0:
		return
	var kind := choose()
	if kind.is_empty():
		return
	var plot := location(kind)
	if plot<0:
		var flag:=junction(kind)
		if flag>=0 and add_flag(flag)=="":
			plot=location(kind)
	if plot >= 0:
		build(plot,kind)
	elif count("post",false) < 2:
		var extension := location("post")
		if extension >= 0:
			build(extension,"post")
