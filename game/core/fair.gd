extends RefCounted

const Atlas=preload("landmarks.gd")
const Expedition=preload("expedition.gd")
const Works=preload("roadworks.gd")
const G=Atlas.G
const HZ=preload("calendar.gd").HZ
const SECONDS:=20
const GIFT:={"nails":1}
const EVENTS:=[
	{"name":"Guild Fair","report":"guild_fair","cost":{"books":3,"compass":2,"pastry":3},"gift":"Joinery, sawing and toolmaking run 20% faster."},
	{"name":"Dyers’ Parade","report":"dyers_parade","cost":{"clothes":3,"pennant":2,"pastry":3},"gift":"Dispatch four more consignments at once."},
	{"name":"Wayfinders’ Day","report":"wayfinders_day","cost":{"charts":2,"copper":3,"pennant":1},"gift":"Carriers and pack trains move 10% faster."},
	{"name":"Lantern Nights","report":"lantern_nights","cost":{"books":3,"charts":1,"pastry":2},"gift":"Milling, baking and cooking run 20% faster."},
	{"name":"Feast of Fires","report":"fire_feast","cost":{"clothes":2,"copper":3,"pastry":2},"gift":"Smelting, tool joinery and ironmongery run 20% faster."}
]
const CRAFTS:=["joiner","saw","smith"]
const FOOD:=["mill","oven","pastryshop","kitchen"]
const METAL:=["foundry","toolwright","fitter"]

static func hosted(s: Dictionary, guest: int) -> bool:
	return s.get("fairs",{}).has(guest)

static func rate(s: Dictionary, kind: String) -> float:
	if kind in CRAFTS and hosted(s,0):return 1.2
	if kind in FOOD and hosted(s,3):return 1.2
	if kind in METAL and hosted(s,4):return 1.2
	return 1.0

# The home community and the villages of this island: three of the other
# four peoples, in order around the strait.
static func guests(s: Dictionary) -> Array:
	var count: int=EVENTS.size()
	var list:=[s.culture]
	for i in range(1,count):
		var guest: int=(s.culture+i)%count
		if partner(s,guest)>=0:list.append(guest)
	return list

static func partner(s: Dictionary, guest: int) -> int:
	for cell in s.landmarks:
		if s.landmarks[cell].id==Atlas.CULTURE+guest:return cell
	return -1

static func invitation(s: Dictionary, guest: int) -> String:
	if guest<0 or guest>=EVENTS.size():return "Choose a community"
	if guest==s.culture:return ""
	var e: Dictionary=s.landmarks.get(partner(s,guest),{})
	if e.get("found",-1)<0:return "Find their village in the Council"
	if e.resolved<0:return "Welcome them by treaty or victory"
	if not e.get("trades",0) and not e.get("games",0):return "Return for trade or friendly games"
	return ""

# Join the road from the pavilion to a staffed border post to the same
# trail an envoy would take. Leave the street at the last common point,
# so a guest never has to turn back or go through the post itself.
static func route(town, site: int, guest: int) -> Dictionary:
	var s: Dictionary=town.s
	var target:=partner(s,guest)
	if target<0:return {}
	var best:={}
	for post in Atlas.posts(town,target):
		if not town.open_trip(site,post):continue
		var road: Array=town.route(site,post)
		var key:=[post,"fair",target]
		if not town.footpaths.has(key):town.footpaths[key]=Expedition.route(s,post,target)
		var trail: Array=town.footpaths[key]
		if not road or not trail:continue
		for i in range(trail.size()-1,0,-1):
			var edge:=road.find(trail[i])
			if edge<1:continue
			var path:=road.slice(0,edge)+trail.slice(i)
			if not Works.crosses(town.closing,path) and (not best or path.size()<best.path.size()):
				best={"path":path,"edge":edge}
			break
	return best

static func active(s: Dictionary, site: int) -> Dictionary:
	var f: Dictionary=s.get("fair",{})
	return f if f.get("site")==site else {}

static func locked(s: Dictionary, site: int) -> bool:
	return active(s,site).get("stage","supply")!="supply"

static func request(town, site: int, guest: int) -> String:
	var s: Dictionary=town.s
	var b: Dictionary=s.sites.get(site,{})
	if b.get("kind")!="pavilion" or not b.ready or b.closing:return "Choose a finished pavilion"
	if s.has("fair"):return "One fair at a time"
	if not town.connected(site) or not town.open_trip(site,town.depot(site)):return "Connect this pavilion to the Hall"
	var reason:=invitation(s,guest)
	if reason:return reason
	if guest!=s.culture and not route(town,site,guest):return "Connect a staffed post in reach of their village"
	s.fair={"site":site,"guest":guest,"stage":"supply","since":s.tick,"path":[],"edge":0}
	return ""

static func cancel(town, site: int) -> String:
	var s: Dictionary=town.s
	if not active(s,site):return "No invitation here"
	if locked(s,site):return "Wait for the fair to finish"
	town.Assignments.release(town,s.sites[site])
	s.erase("fair")
	return ""

static func needs(s: Dictionary, b: Dictionary) -> Dictionary:
	var f: Dictionary=s.get("fair",{})
	if f.get("stage") in ["supply","arriving"] and is_same(s.sites[f.site],b):
		return EVENTS[f.guest].cost
	return {}

static func duration(f: Dictionary, stage:="") -> int:
	var inward:bool=(stage if stage else f.stage)=="arriving"
	return roundi(Expedition.Waytimes.length(f,f.path,inward)*Expedition.TILE_TICKS)

static func staffed(town, site: int) -> bool:
	var s: Dictionary=town.s
	var f:=active(s,site)
	if not f or f.stage=="leaving":return false
	if f.stage!="supply" or f.guest==s.culture:return true
	if not town.missing(site).is_empty():return false
	return not route(town,site,f.guest).is_empty()

static func status(town, site: int) -> String:
	var s: Dictionary=town.s
	var f:=active(s,site)
	if not f:return "Another pavilion is hosting" if s.has("fair") else "Choose a fair to host"
	match f.stage:
		"arriving","leaving":
			var time:=ceili(float(duration(f)-s.tick+f.since)/HZ)
			return ("Guests arriving" if f.stage=="arriving" else "Guests going home")+"  ·  %d s"%time
		"open":return EVENTS[f.guest].name+"  ·  %d s left"%ceili(SECONDS-s.sites[site].progress)
		"supply":
			if town.missing(site).is_empty():
				return "Waiting for the hosts" if staffed(town,site) else "Restore the road and border watch"
			return "Gathering supplies" if town.missing(site,true) else "Supplies on the road"
	return ""

static func work(town, site: int, b: Dictionary) -> void:
	var s: Dictionary=town.s
	var f:=active(s,site)
	if not f or f.stage=="leaving":return
	var event: Dictionary=EVENTS[f.guest]
	if f.stage=="supply":
		if town.missing(site):return
		if f.guest!=s.culture:
			var way:=route(town,site,f.guest)
			if not way:return
			f.path=way.path
			f.grades=Expedition.Waytimes.profile(s,f.path)
			f.edge=way.edge
			f.stage="arriving"
			f.since=s.tick
			return
	if f.stage=="arriving" and s.tick-f.since<duration(f):return
	if f.stage!="open":
		town.consume(b,event.cost)
		f.stage="open"
		f.since=s.tick
		town.notify(event.name+" has opened","bell")
	b.progress=snappedf(b.progress+town.STEP,town.STEP)
	if b.progress<SECONDS:return
	b.progress=0.0
	b.output+=1
	town.receive(b,GIFT)
	if not s.has("fairs"):s.fairs={}
	s.fairs[f.guest]=s.fairs.get(f.guest,0)+1
	var first: bool=s.fairs[f.guest]==1
	town.notify(event.name+"  ·  Iron nails"+("  ·  New benefit" if first else ""),event.report if first else "after_fair")
	if f.path:
		f.stage="leaving"
		f.since=s.tick
	else:
		s.erase("fair")

# Hosts go home as the fair closes. The guests still have a journey
# ahead, independent of anyone clocking in at the pavilion.
static func depart(s: Dictionary) -> void:
	var f: Dictionary=s.get("fair",{})
	if f.get("stage")=="leaving" and s.tick-f.since>=duration(f):
		s.erase("fair")
