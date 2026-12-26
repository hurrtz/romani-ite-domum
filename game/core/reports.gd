extends RefCounted

const Book=preload("catalog.gd")
const Topics:=["Town","Land","Council","Watch"]
const Limit:=64
# No save holds a longer message than this.
const Longest:=192
const Period:=60
enum Use { WORK, GOODS, ROAD, CREW, FULL, PAUSED, FIELD }
const Reasons:=["Working","Supplies","No road","Staffing","Flag full","Paused","Field work"]

static func record(s:Dictionary,topic:String,cell:int,message:String) -> void:
	assert(topic in Topics and s.land.has(cell))
	if not s.has("reports"):s.reports=[]
	s.reports.push_front({"topic":topic,"cell":cell,"message":message.left(Longest),"tick":s.tick})
	if s.reports.size()>Limit:s.reports.pop_back()

# Take one observation per game second. The production clock also
# changes on the final tick of a batch. Carrying goods out is work.
static func reason(town, cell:int, b:Dictionary, working:bool) -> int:
	if working or b.has("errand") and not town.Doorstep.waiting(b):return Use.WORK
	if b.paused:return Use.PAUSED
	if not town.connected(cell):return Use.ROAD
	if b.kind in town.Geology.MINES and town.Geology.idle(town.s,cell):return Use.FIELD
	if town.rack_full(cell)!="":return Use.FULL
	if not town.missing(cell).is_empty():return Use.GOODS
	if b.kind in ["lodge","quarry","hunter"] and not b.has("crew") and not b.has("vacancy"):return Use.FIELD
	return Use.CREW

static func sample(town,cell:int,b:Dictionary,working:bool) -> void:
	if b.closing or b.kind not in Book.RECIPES:return
	if not b.has("activity"):b.activity=PackedByteArray()
	if b.activity.size()==Period:b.activity.remove_at(0)
	b.activity.append(reason(town,cell,b,working))

static func summary(b:Dictionary) -> Dictionary:
	var samples:PackedByteArray=b.get("activity",PackedByteArray())
	if samples.is_empty():return {"percent":-1,"delay":"First reading pending","time":0}
	var delay:=Use.WORK
	var most:=0
	for i in range(1,Reasons.size()):
		var duration:=samples.count(i)
		if duration>most:
			delay=i
			most=duration
	return {"percent":roundi(100.*samples.count(Use.WORK)/samples.size()),"delay":Reasons[delay],"time":samples.size()}

static func valid(s:Dictionary) -> bool:
	var last:int=s.tick
	if s.has("reports"):
		if not s.reports is Array or s.reports.size()>Limit:return false
		for entry in s.reports:
			if not entry is Dictionary or entry.get("topic") not in Topics:return false
			if not entry.get("cell") is int or not s.land.has(entry.cell):return false
			if not entry.get("tick") is int or entry.tick<0 or entry.tick>last:return false
			if not entry.get("message") is String or entry.message.length()>Longest:return false
			last=entry.tick
	for b in s.sites.values():
		if not b.has("activity"):continue
		if not b.ready or b.kind not in Book.RECIPES or not b.activity is PackedByteArray:return false
		if b.activity.size()>Period:return false
		for value in b.activity:
			if value>=Reasons.size():return false
	return true
