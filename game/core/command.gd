extends RefCounted

# The military settings of Settlers II: how full a garrison is depends on
# how near the enemy stands, and only a part of it ever attacks (RttR
# ingameWindows/iwMilitary.cpp, gameData/SettingTypeConv.cpp:13).
const G=preload("grid.gd")
const Book=preload("catalog.gd")
const Research=preload("research.gd")
const SCALE:={"strong":5,"attack":5,"aid":5,"inner":8,"middle":8,"border":8}
# GamePlayer.cpp:99-110.
const START:={"strong":3,"attack":3,"aid":5,"inner":0,"middle":1,"border":8}
const FAR:=0
const MID:=1
const NEAR:=2
const ZONES:=["inner","middle","border"]
# gameData/MilitaryConsts.h:26-32: the attack reach and one step more for
# every soldier who may stay behind.
const REACH:=21

static func setting(s:Dictionary,key:String) -> int:
	return s.get("command",START).get(key,START[key])

static func change(town,key:String,value:int) -> String:
	if not SCALE.has(key) or value<0 or value>SCALE[key]:return "Choose a step on the scale"
	var s:Dictionary=town.s
	if not s.has("command"):s.command=START.duplicate()
	s.command.merge(START)
	s.command[key]=value
	if s.command==START:s.erase("command")
	town.Garrison.regulate(town)
	return ""

static func reset(town) -> void:
	town.s.erase("command")
	town.Garrison.regulate(town)

# Whoever is not yet united with the town counts as the enemy, and so does
# a post that a village holds.
static func enemies(town) -> Dictionary:
	var s:Dictionary=town.s
	var found:Dictionary=town.enemies.duplicate()
	for camp in s.get("landmarks",{}):
		var place:Dictionary=s.landmarks[camp]
		if place.id>=town.Landmarks.CULTURE and place.resolved<0:found[camp]=town.Allies.REACH
	for post in s.sites:
		if s.sites[post].has("captor"):found[post]=town.Garrison.radius(s.sites[post].kind,1)
	return found

# nobMilitary.cpp:425-478. Whether anybody has seen the enemy yet makes no
# difference there either.
static func zone(town,post:int,foes:Dictionary) -> int:
	var b:Dictionary=town.s.sites[post]
	var room:int=town.Research.quarters(town.s,b.kind)
	var own:int=town.Garrison.holds(town.s,post,1)
	var best:=FAR
	for foe in foes:
		if foe==post:continue
		var way:=G.hops(post,foe)
		if way<=own+foes[foe]:return NEAR
		if way<REACH+room-1:best=MID
	return best

static func share(room:int,step:int,steps:int) -> int:
	return (room-1)*step/steps+1

# nobMilitary.cpp:697-707.
static func wanted(town,post:int,foes:Dictionary) -> int:
	var room:int=town.Research.quarters(town.s,town.s.sites[post].kind)
	var key:String=ZONES[zone(town,post,foes)]
	return share(room,setting(town.s,key),SCALE[key])

# nobMilitary.cpp:976-1006: a share of all but one, and one fewer for every
# step beyond the usual reach.
static func attackers(s:Dictionary,present:int,way:int) -> int:
	if present<2:return 0
	return maxi(0,(present-1)*setting(s,"attack")/SCALE.attack-maxi(0,way-REACH-(Research.TRAIN if Research.has(s,"train") else 0)))

static func valid(s:Dictionary) -> bool:
	if not s.has("command"):return true
	if not s.command is Dictionary or s.command==START or not SCALE.has_all(s.command.keys()):return false
	for key in SCALE:
		# Towns saved before garrisons helped each other do not have it.
		if key=="aid" and not s.command.has(key):continue
		var value=s.command.get(key)
		if not value is int or value<0 or value>SCALE[key]:return false
	return true
