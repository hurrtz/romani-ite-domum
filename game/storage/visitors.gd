extends RefCounted

const Village=preload("../core/village.gd")
const Fair=Village.Fair
const G=Village.G

static func passage(s: Dictionary, f: Dictionary) -> bool:
	if f.guest==s.culture or f.stage=="supply":
		return f.path.is_empty() and f.edge==0 and f.stage in ["supply","open"]
	if f.path.size()<3 or f.path.size()>G.COUNT or f.edge<1 or f.edge>=f.path.size()-1:
		return false
	if f.path.front()!=f.site or f.path.back()!=Fair.partner(s,f.guest):
		return false
	var walk:={"post":f.site,"route":f.path}
	if f.has("lost_steps"):walk.lost_steps=f.lost_steps
	if not Fair.Expedition.passage(s,walk):return false
	var seen:={}
	for j in f.path.size():
		var tile=f.path[j]
		if not tile is int or not s.land.has(tile) or seen.has(tile):return false
		seen[tile]=true
		if j>1 and j<=f.edge and not s.links.has(G.edge(tile,f.path[j-1])) and j not in f.get("lost_steps",[]):return false
		if j>0 and j<f.path.size()-1 and Village.Landmarks.blocks(s,tile):return false
	return true

# Count fairs across the island. A player can remove an old pavilion
# and keep its earned benefits, but a building cannot claim extra fairs.
static func valid(s: Dictionary) -> bool:
	var totals=s.get("fairs",{})
	if not totals is Dictionary or (s.has("fairs") and totals.is_empty()):return false
	var count:=0
	for guest in totals:
		if not guest is int or Fair.invitation(s,guest):return false
		if not totals[guest] is int or totals[guest]<1 or totals[guest]>s.tick:return false
		count+=totals[guest]
	if count>floori(float(s.tick)/(Fair.HZ*Fair.SECONDS)):return false
	var f=s.get("fair",{})
	if not f is Dictionary or (s.has("fair") and f.is_empty()):return false
	for cell in s.sites:
		var b: Dictionary=s.sites[cell]
		if b.kind!="pavilion" or not b.ready:continue
		if cell!=f.get("site") and (b.progress>0 or b.has("crew")):return false
		if b.output>count:return false
		count-=b.output
	if not f:return true
	for key in ["site","guest","since","edge"]:
		if not f.get(key) is int:return false
	if f.since<0 or f.since>s.tick or Fair.invitation(s,f.guest):return false
	if f.get("stage") not in ["supply","arriving","open","leaving"] or not f.get("path") is Array:return false
	var hall: Dictionary=s.sites.get(f.site,{})
	if hall.get("kind")!="pavilion" or not hall.ready or hall.closing:return false
	if not passage(s,f) or not Fair.Expedition.Waytimes.valid(s,f,f.path):return false
	if f.stage!="open" and hall.progress!=0:return false
	if f.stage=="supply":return true
	# Supplies and hosts are already present when the guests depart.
	if hall.paused:return false
	if s.has("cuts"):
		var graph:=Village.Sections.new(s)
		var linked:=G.connected(s.roads,graph.owner,G.halls(s))
		var town:=Village.new()
		town.s=s
		town.sections=graph
		town.linked=linked
		var pending:=Village.Roadworks.plan(town,s.cuts)
		if pending.disconnected.has(f.site) or Village.Roadworks.crosses(pending,f.path):return false
	var elapsed: int=s.tick-f.since
	if f.stage=="leaving":
		return hall.output>0 and totals.has(f.guest) and not hall.has("crew") and elapsed<Fair.duration(f)
	if not Village.Assignments.ready(hall):return false
	if f.stage=="arriving":
		for good in Fair.EVENTS[f.guest].cost:
			var free: int=hall.stock.get(good,0)
			for q in s.freight.values():
				if q.from==f.site and q.good==good and not q.aboard:free-=1
			if free<Fair.EVENTS[f.guest].cost[good]:return false
		return elapsed<Fair.duration(f)
	return elapsed+1<Fair.HZ*Fair.SECONDS and is_equal_approx(hall.progress,float(elapsed+1)/Fair.HZ)
