extends RefCounted

const G = preload("grid.gd")
const Plans = preload("blueprints.gd")
const GAP := .54
# Validate earlier construction journeys during old-save recovery.
static func valid_team(s: Dictionary, team: Variant, kind: String, site: int) -> bool:
	if not team is Dictionary or not team.get("route") is Array or not team.get("positions") is Array:
		return false
	var returning := site<0
	var size := Plans.crew(kind)
	var path: Array = team.route
	if team.positions.size()!=size-int(not returning) or path.size()<3 or path.size()>s.land.size():
		return false
	if path.front()!=G.home(s) or (not returning and path.back()!=site):
		return false
	var length := float(path.size()-1)
	var ahead: float = length+(GAP*(size-1)+.0001 if returning else 0)
	for i in team.positions.size():
		var p = team.positions[i]
		var start: float = 0.0 if returning else -GAP*i
		if not p is float or not is_finite(p) or p<start or p>ahead:
			return false
		ahead=p
	if returning and team.positions.front()<=0 or not returning and team.positions.back()>=length:
		return false
	var need := ceili(team.positions.front()) if returning else path.size()-1
	var seen := {}
	for i in path.size():
		var n = path[i]
		if not n is int or seen.has(n) or not s.land.has(n):
			return false
		if i>0 and n-path[i-1] not in G.STEPS:
			return false
		if i>0 and i<path.size()-1 and i<=need and not s.roads.has(n):
			return false
		seen[n]=true
	return true

static func valid(s: Dictionary) -> bool:
	for cell in s.sites:
		var b: Dictionary = s.sites[cell]
		if not b.has("builders"):
			continue
		if b.ready or b.closing or b.progress<=0 or b.progress>Plans.grade(b.kind):
			return false
		if not valid_team(s,b.builders,b.kind,cell):
			return false
	var teams = s.get("returning",[])
	if not teams is Array:
		return false
	for team in teams:
		if not team is Dictionary or not Plans.PLANS.has(team.get("kind")):
			return false
		if not valid_team(s,team,team.kind,-1):
			return false
	return true
