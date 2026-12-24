extends RefCounted

const Calendar=preload("calendar.gd")
const Climate=preload("climate.gd")
const Book=preload("catalog.gd")
const G=preload("grid.gd")
const Peoples=preload("communities.gd")
# In dry weather use the original 3700 frames (RttR nodeObjs/noFire.cpp).
# Only the flaming part can be shortened by rain.
const CLEAR:=3700/6
const FLAMES:=CLEAR*2/3
const DOWNPOUR:=12

static func ignite(s:Dictionary,cell:int,kind:String) -> void:
	if not s.has("burns"):s.burns={}
	s.burns[cell]={"start":s.tick,"kind":kind}

# Keep time since ignition intact for animation and the rhythm of crackling.
# Every step counts once. Rain spends up to eleven further steps of fuel.
static func age(fire:Dictionary,tick:int) -> int:
	return tick-fire.start+fire.get("soaked",0)

static func dousing(s:Dictionary,tick:int) -> int:
	return roundi((DOWNPOUR-1)*Calendar.rainfall(s.seed,float(tick)/Calendar.HZ,Climate.year(s)))

static func advance(town) -> void:
	var s:Dictionary=town.s
	var cleared:=false
	var rain:=dousing(s,s.tick)
	for cell in s.burns.keys():
		var fire:Dictionary=s.burns[cell]
		var progress:=age(fire,s.tick)
		if rain and progress<FLAMES:
			fire.soaked=fire.get("soaked",0)+mini(rain,FLAMES-progress)
		elif progress>=CLEAR:
			s.burns.erase(cell)
			cleared=true
	if s.burns.is_empty():s.erase("burns")
	if cleared:town.refresh_land()

# On inspection, include the coming rain so the countdown always counts
# down in real seconds at normal speed. Never spend the rubble interval.
static func remaining(s:Dictionary,tick:int,progress:int) -> int:
	if progress>=FLAMES:return CLEAR-progress
	var steps:=0
	while progress<FLAMES:
		steps+=1
		progress+=1+dousing(s,tick+steps)
	return steps+CLEAR-FLAMES

static func status(s:Dictionary,cell:int) -> String:
	var progress:=age(s.burns[cell],s.tick)
	var left:=ceili(remaining(s,s.tick,progress)*Calendar.REAL_SECONDS/Calendar.HZ)
	return "%s. The ground clears in %d:%02d"%["Burning" if progress<FLAMES else "Cooling embers",left/60,left%60]

static func valid(s:Dictionary) -> bool:
	if not s.has("burns"):return true
	if not s.burns is Dictionary:return false
	for cell in s.burns:
		if not cell is int or s.land.get(cell)!="" or s.roads.has(cell) or s.landmarks.has(cell):return false
		var fire=s.burns[cell]
		if not fire is Dictionary or not fire.get("start") is int or fire.start<0 or fire.start>s.tick:return false
		var soaked=fire.get("soaked",0)
		if not soaked is int or soaked<0 or soaked>=FLAMES or soaked>(s.tick-fire.start)*(DOWNPOUR-1):return false
		if age(fire,s.tick)>=CLEAR:return false
		if not fire.get("kind") is String or not Book.COST.has(fire.kind):return false
		if fire.has("facing")!=fire.has("culture"):return false
		if fire.has("facing") and (fire.facing not in G.STEPS or not fire.culture is int or fire.culture not in range(Peoples.NAMES.size())):return false
		if s.sites.has(cell) and not s.sites[cell].has("ruined") and (not s.sites[cell].closing or fire.kind!=s.sites[cell].kind):return false
	return true
