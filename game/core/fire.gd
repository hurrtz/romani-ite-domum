extends RefCounted

const Calendar=preload("calendar.gd")
const Book=preload("catalog.gd")
# RttR nodeObjs/noFire.cpp:18,64: a ruin takes the ground for 3700 game
# frames. It burns for two thirds of them and smoulders for the last third.
const CLEAR:=3700/6
const FLAMES:=CLEAR*2/3

static func ignite(s:Dictionary,cell:int,kind:String) -> void:
	if not s.has("burns"):s.burns={}
	s.burns[cell]={"start":s.tick,"kind":kind}

static func advance(town) -> void:
	var s:Dictionary=town.s
	var cleared:=false
	for cell in s.burns.keys():
		if s.tick-s.burns[cell].start>=CLEAR:
			s.burns.erase(cell)
			cleared=true
	if s.burns.is_empty():s.erase("burns")
	if cleared:town.refresh_land()

static func status(s:Dictionary,cell:int) -> String:
	var age:int=s.tick-s.burns[cell].start
	var left:=ceili((CLEAR-age)*Calendar.REAL_SECONDS/Calendar.HZ)
	return "%s. The ground clears in %d:%02d"%["Burning" if age<FLAMES else "Cooling embers",left/60,left%60]

static func valid(s:Dictionary) -> bool:
	if not s.has("burns"):return true
	if not s.burns is Dictionary:return false
	for cell in s.burns:
		if not cell is int or s.land.get(cell)!="" or s.roads.has(cell) or s.landmarks.has(cell):return false
		var fire=s.burns[cell]
		if not fire is Dictionary or not fire.get("start") is int or fire.start<0 or fire.start>s.tick or s.tick-fire.start>=CLEAR:return false
		if not fire.get("kind") is String or not Book.COST.has(fire.kind) or fire.kind=="hall":return false
		if s.sites.has(cell) and (not s.sites[cell].closing or fire.kind!=s.sites[cell].kind):return false
	return true
