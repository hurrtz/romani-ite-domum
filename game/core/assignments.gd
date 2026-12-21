extends RefCounted

const Residents = preload("residents.gd")
const Hiring = preload("hiring.gd")
const Trades = Residents.Trades
const Book = Residents.Book
const Plans = Trades.Plans

static func count(b: Dictionary) -> int:
	var n:=0
	var bits: int=b.get("present",0)
	while bits>0:
		n+=bits&1
		bits>>=1
	return n

static func jobs(b: Dictionary) -> Array:
	if not b.ready:
		return Trades.builders(b.kind)
	var roles := Trades.workshop(b.kind)
	return roles+[Trades.TRAINEE] if b.kind=="barracks" else roles

static func ready(b: Dictionary) -> bool:
	if not b.has("crew"):
		return false
	if b.ready and b.kind=="barracks" and b.crew.size()!=2:return false
	if Plans.grading(b):
		return bool(b.present&1)
	return b.present==(1<<b.crew.size())-1 and (b.ready or b.crew.size()==Plans.crew(b.kind))

# A class has two seats. The first is a standing appointment. Release
# only the trainee on pause and remove their seat on graduation.
static func end_class(town,b:Dictionary) -> void:
	if not b.has("crew"):return
	if b.crew.size()==2:
		var instructor:Dictionary=town.s.people[b.crew[0]]
		if b.progress>0.:Residents.remember(town,instructor,b)
		else:instructor.erase("work_at")
		var trainee:Dictionary=town.s.people[b.crew.pop_back()]
		if trainee.phase!="watch":
			if trainee.phase=="ready":Residents.remember(town,trainee,b)
			Residents.recall(town,trainee)
		b.present&=1
	b.erase("lacking")
	b.erase("vacancy")

static func release(town, b: Dictionary, completed:=false) -> void:
	for id in b.get("crew",[]):
		var p: Dictionary=town.s.people[id]
		# The batch clock resets before the return walk begins. Keep the
		# point each person reached until they get home, even if a new
		# crew has started the next batch in the meantime.
		if p.phase=="ready" and p.duty=="build":Residents.remember_level(p,b)
		if p.phase=="ready" and p.duty=="shop":
			if completed:p.work_at=1.
			else:Residents.remember(town,p,b)
		if p.phase!="watch":
			Residents.recall(town,p)
	b.erase("crew")
	b.erase("present")
	if b.kind=="lookout" and b.ready:town.update_sight()
	b.erase("vacancy")
	b.erase("lacking")

# A surveyor may work before anyone has delivered materials. Hold the
# whole construction team only once the site can make use of them.
static func needed(town, cell: int, b: Dictionary) -> bool:
	if b.kind=="pavilion" and town.Fair.locked(town.s,cell):return town.s.fair.stage!="leaving"
	if b.closing or not town.connected(cell) or not town.open_trip(town.depot(cell),cell):
		return false
	if b.ready and b.kind=="barracks":return not b.paused or b.has("crew")
	if b.paused:return false
	if not b.ready:
		return Plans.grading(b) or town.missing(cell).is_empty()
	if b.kind not in Trades.SINGLE and b.kind not in Trades.JOBS:
		return false
	if b.kind in town.Geology.MINES and not town.Geology.left(town.s,cell):return false
	# A full local rack releases the crew but preserves work in progress.
	# A hunt already afield completes the return before checking the rack.
	if b.kind in Book.RECIPES and not b.has("hunt") and town.rack_full(cell)!="":
		return false
	if b.progress>0:
		return true
	match b.kind:
		"quarry":
			return b.has("cutting") or not town.Granite.available(town,cell).is_empty()
		"lodge":
			return b.has("harvest") or not town.Woodland.choose(town.s,cell).is_empty()
		"forester":
			return b.has("tending") or not town.Forester.choose(town,cell).is_empty()
		"hunter":
			return b.has("hunt") or not town.Hunter.choose(town.s,cell).is_empty()
		"farm":
			# A farmer whose fields are still growing stays on.
			return b.has("farming") or town.Fields.count(town,cell)>0 or not town.Fields.choose(town,cell).is_empty()
		"pier":
			return b.has("fishing") or town.Fishery.any(town.s,cell)
		"store": return b.stocking!=""
		"inn":
			if town.s.tick<town.s.feast_until: return false
		"factor":
			if b.order<0: return false
		"pavilion":
			if not town.Fair.staffed(town,cell):return false
		"stall":
			if not b.sale.pair: return false
		"yard":
			if not b.has("skiff_for") and b.stage==Book.STAGES.size(): return false
	return town.missing(cell).is_empty()

static func status(b: Dictionary) -> String:
	if b.has("vacancy"):
		return b.vacancy
	if b.ready and b.kind=="barracks" and b.get("present",0)==1 and b.crew.size()==1:return ""
	if b.has("crew") and not ready(b):
		var n:=count(b)
		var total: int=b.crew.size()
		return "Surveyor on the way" if total==1 and not b.ready else "Crew arriving  ·  %d / %d here"%[n,total]
	return ""

static func offer(town, pool, cell: int, b: Dictionary) -> bool:
	var roles:=jobs(b)
	var current: int=b.get("crew",[]).size()
	if (b.ready and b.kind=="barracks" and not current) or (not b.ready and Plans.grading(b)):
		roles=roles.slice(0,1)
	if roles.size()<=current:
		return false
	var duty: String="shop" if b.ready else "build"
	var picks: Array=pool.call_up(town,cell,roles.slice(current),duty,current)
	if picks.is_empty():
		b.vacancy=pool.problem
		if pool.missing:
			b.lacking=pool.missing
		else:
			b.erase("lacking")
		return false
	b.erase("vacancy")
	b.erase("lacking")
	if not current:
		b.crew=[]
		b.present=0
	b.crew.append_array(picks)
	return true

# Give each waiting workshop a turn after a shift. A team is never split
# between two workplaces which both need its last available specialist.
static func hire(town, pool) -> void:
	var s: Dictionary=town.s
	var groups:=[[],[],[],[]]
	for cell in s.sites:
		var b: Dictionary=s.sites[cell]
		if not needed(town,cell,b):
			if b.has("crew") or b.has("vacancy"):
				release(town,b)
			continue
		if b.ready and b.kind=="barracks":
			if b.paused or b.get("crew",[]).size()==2:continue
			if b.has("crew") and (b.present!=1 or s.guards.size()>=town.Garrison.capacity(town) or not town.missing(cell).is_empty()):continue
		elif ready(b) or (b.has("crew") and (b.ready or Plans.grading(b) or b.crew.size()>1)):
			continue
		var rank:=0 if b.priority else (3 if b.ready else (2 if Plans.grading(b) else 1))
		groups[rank].append(cell)
	if not s.has("shift"):
		s.shift={}
	for rank in groups.size():
		var queue: Array=groups[rank]
		var first:=queue.find(s.shift.get(rank,-1))+1
		for i in queue.size():
			var cell: int=queue[(first+i)%queue.size()]
			if offer(town,pool,cell,s.sites[cell]):
				s.shift[rank]=cell
