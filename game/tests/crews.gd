extends RefCounted

# Pre-position real residents for a timed test without changing
# production staffing. Only old-format save fixtures request more.
static func post(sim,lane:Dictionary,n:=1) -> void:
	var pool=sim.Hiring.new(sim.s)
	var jobs:=[]
	for i in n:jobs.append(sim.Trades.CARRIER)
	assert(lane.crew.is_empty())
	lane.crew=pool.call_up(sim,sim.Posts.station(lane),jobs,"flag")
	assert(lane.crew.size()==n)
	lane.last=sim.s.tick

# Advance the physical carriers we have called but hold the next
# hiring round so an unstaffed exit can fill up for inspection.
static func move(sim) -> void:
	sim.s.tick+=1
	sim.Residents.advance(sim)
	sim.PackTrains.advance(sim)
	sim.Relay.walk(sim,1.0)

# Everybody posted on the roads that meet at a flag.
static func at(sim, flag: int) -> Array:
	var people:=[]
	for index in sim.sections.ends.get(flag,[]):
		if sim.Posts.road(sim.s,sim.s.carriers[index]):
			people.append_array(sim.s.carriers[index].crew)
	return people

# Rewrite a state the way version 9 and earlier kept crews: one table
# of posts at flags. Each crew goes to a flag of its lane.
static func old(s: Dictionary, numbers := {}) -> void:
	s.posts={}
	for flag in s.markers:
		s.posts[flag]={"quota":numbers.get(flag,-1),"crew":[],"last":s.tick,"need":0}
	for lane in s.carriers:
		var flag: int=lane.line.front() if s.markers.has(lane.line.front()) else lane.line.back()
		# A crew at work belonged to the flag it was working from.
		var crew: Array=lane.get("crew",[])
		for other in s.carriers:
			if other.has("staff") and other.staff.any(func(id): return id in crew):
				if s.markers.has(other.post):
					flag=other.post
				else:
					other.post=flag
		for i in crew.size():
			var id:int=crew[i]
			if s.people[id].has("hall_hand"):
				# Before Hall staffing these were household members.
				var member:Dictionary=s.people[id]
				var family:Dictionary=s.people.values().filter(func(n):return n.phase=="idle").front()
				var replacement:int=family.id
				member.home=family.home
				s.people.erase(id)
				s.people[replacement]=member
				member.erase("hall_hand")
				member.id=replacement
				crew[i]=replacement
				for p in s.carriers:
					if id in p.get("staff",[]):p.staff[p.staff.find(id)]=replacement
				id=replacement
			assert(s.posts[flag].crew.size()<3)
			s.posts[flag].crew.append(id)
			s.people[id].site=flag
		for field in ["quota","crew","last","need","finishing"]:
			lane.erase(field)
	for p in s.people.values():
		p.erase("rank")
		p.erase("road")
	for m in s.get("mules",[]):
		m.erase("road")
