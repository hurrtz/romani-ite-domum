extends RefCounted

const G=preload("grid.gd")
const Calendar=preload("calendar.gd")
# 6,000 reference frames × 50 ms, sampled at the ordinary clock rate.
const WINDOW:=int(300*Calendar.HZ/Calendar.REAL_SECONDS)
const TARGET:=int(WINDOW*.8)
const SAMPLES:=4

static func valid(value:Variant) -> bool:
	if not value is Dictionary or not value.get("elapsed") is int or not value.get("busy") is int:return false
	if value.elapsed<0 or value.elapsed>=WINDOW or value.busy<0 or value.busy>value.elapsed:return false
	if not value.get("prior") is Array or value.prior.size()>=SAMPLES:return false
	for ticks in value.prior:
		if not ticks is int or ticks<0 or ticks>WINDOW:return false
	return true

static func label(lane:Dictionary) -> String:
	if not lane.has("use"):return "0% busy"
	var u:Dictionary=lane.use
	var n:int=u.busy
	var t:int=u.elapsed
	if not t and u.prior:
		n=u.prior.back()
		t=WINDOW
	return "%d%% busy"%floori(100.*n/maxi(t,1))

static func observe(town,lane:Dictionary) -> void:
	var active:bool=lane.job>=0 or lane.wait>0
	if lane.has("pack") and town.s.mules[lane.pack].phase=="post":active=true
	var staffed:=active
	if not active:
		for id in lane.crew:
			match town.s.people[id].phase:
				"ready":staffed=true
				"post":active=true
	if active or staffed or lane.has("use"):sample(town,lane,active)

static func sample(town,lane:Dictionary,active:bool) -> void:
	if not lane.has("use"):lane.use={"elapsed":0,"busy":0,"prior":[]}
	var u:Dictionary=lane.use
	u.elapsed+=1
	if active:u.busy+=1
	if u.elapsed<WINDOW:return
	u.prior.append(u.busy)
	var pave:bool=u.prior.size()==SAMPLES and u.prior.reduce(func(a,b):return a+b,0)>=SAMPLES*TARGET
	var widen:bool=u.busy>=TARGET
	if u.prior.size()>=SAMPLES:u.prior.pop_front()
	u.elapsed=0
	u.busy=0
	if not widen and not pave:return
	var s:Dictionary=town.s
	var changed:=false
	var first:bool=s.fortified.is_empty()
	for i in range(1,lane.line.size()):
		var key:=G.edge(lane.line[i-1],lane.line[i])
		if not s.fortified.has(key):
			s.fortified[key]=true
			changed=true
		s.wear.erase(key)
	if first and changed:town.notify("Busy trail widened  ·  Mules can join","mule")
	if pave:
		for cell in lane.line:
			if not s.paving.has(cell):
				s.paving[cell]=true
				changed=true
		if changed:town.paths.clear()
	if changed:town.revision+=1
