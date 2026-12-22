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
			if Residents.Doorstep.away(b,p):p.stride=Residents.Doorstep.stopped(b)
			elif completed:p.work_at=1.
			else:Residents.remember(town,p,b)
		if p.phase!="watch":
			Residents.recall(town,p)
	b.erase("crew")
	b.erase("present")
	b.erase("errand")
	if b.kind=="lookout" and b.ready:town.update_sight()
	b.erase("vacancy")
	b.erase("lacking")

# A surveyor may work before anyone has delivered materials. Hold the
# whole construction team only once the site can make use of them.
static func needed(town, cell: int, b: Dictionary) -> bool:
	if b.kind=="pavilion" and town.Fair.locked(town.s,cell):return town.s.fair.stage!="leaving"
	if b.closing:return false
	# The crew of a colony came with the ship and has no road home.
	if b.has("sea"):return true
	# Fair hosts come only for a fair and leave with the guests: the
	# pavilion is no Settlers II workplace (storage/visitors.gd).
	if b.kind=="pavilion" and b.ready and not town.Fair.staffed(town,cell):return false
	# Settlers II: a worker moves into the building for good. Pauses, a
	# full flag or missing supplies keep the crew inside.
	if b.ready and b.has("crew") and b.kind!="barracks":return true
	if not town.connected(cell) or not town.open_trip(town.depot(cell),cell):
		return false
	if b.ready and b.kind=="barracks":return not b.paused or b.has("crew")
	if b.paused:return false
	if not b.ready:
		return Plans.grading(b) or town.missing(cell).is_empty()
	if b.kind not in Trades.SINGLE and b.kind not in Trades.JOBS:
		return false
	return true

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
			if b.has("crew") and (b.present!=1 or not town.missing(cell).is_empty()):continue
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
