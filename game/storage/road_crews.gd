extends RefCounted

const Village=preload("../core/village.gd")
const Settlement=preload("settlement.gd")
const Posts=Village.Posts
const Residents=Village.Residents

# Until version 9 a crew belonged to a flag and served every road and
# door that met there. Give each resident to one road at that flag.
# Whoever is carrying stays with the load. Nobody loses a place on the
# way: a resident without a road walks home as after any dismissal.
static func upgrade(s: Dictionary) -> bool:
	if not s.has("posts"):
		return true
	var posts=s.posts
	if not posts is Dictionary or not s.get("people") is Dictionary or not s.get("tick") is int or s.tick<0:
		return false
	var graph:=Village.Sections.new(s)
	if not graph.complete or graph.lines.size()!=s.carriers.size():
		return false
	for i in s.carriers.size():
		var lane: Dictionary=s.carriers[i]
		if lane.get("line")!=graph.lines[i] or not lane.get("id") is int or lane.id!=i:
			return false
		lane.erase("crew")
		Posts.enlist(lane,s.tick)
	var members:=[]
	for flag in posts:
		var post=posts[flag]
		if not flag is int or not post is Dictionary or not post.get("crew") is Array or not post.get("quota") is int:
			return false
		if post.quota< -1 or post.quota>3 or post.crew.size()>3:
			return false
		for id in post.crew:
			if not id is int or not s.people.has(id) or not s.people[id] is Dictionary:
				return false
			var person: Dictionary=s.people[id]
			if person.get("duty")!="flag" or person.get("site")!=flag or not person.get("seat") is int:
				return false
			if person.get("phase") not in ["out","ready","carry","post"]:
				return false
			members.append(person)
	# A road keeps a number only where the player had set both of its
	# flags. One automatic end made the whole road automatic.
	for lane in s.carriers:
		if not Posts.road(s,lane):
			continue
		var a=posts.get(lane.line.front())
		var b=posts.get(lane.line.back())
		if a is Dictionary and b is Dictionary and a.quota>=0 and b.quota>=0:
			lane.quota=maxi(a.quota,b.quota)
	# People at work first: on their road, then on a doorstep.
	var spare:=[]
	for doorstep in [false,true]:
		for person in members:
			if person.phase!="carry":
				if doorstep:
					spare.append(person)
				continue
			var lane:=busy(s,person.id)
			if lane.is_empty():
				return false
			if Posts.road(s,lane)==doorstep:
				continue
			var crew: Dictionary=Posts.host(s,graph,lane)
			if crew.crew.size()>=3:
				crew=lane
			if crew.crew.size()>=3:
				return false
			seat(s,crew,person)
	var town
	for person in spare:
		var flag: int=person.site
		var choice:={}
		for doorstep in [false,true]:
			for index in graph.ends.get(flag,[]):
				var lane: Dictionary=s.carriers[index]
				if Posts.road(s,lane)==doorstep or lane.crew.size()>=3:
					continue
				if choice.is_empty() or lane.badge==person.get("last_lane"):
					choice=lane
			if choice:
				break
		if choice:
			seat(s,choice,person)
			continue
		if not s.sites.has(person.get("home")) or not Settlement.route(s,graph,person):
			return false
		if town==null:
			town=Village.new()
			town.s=s
			town.reindex()
		Residents.recall(town,person)
	s.erase("posts")
	return true

static func busy(s: Dictionary, id: int) -> Dictionary:
	for lane in s.carriers:
		if lane.get("staff") is Array and id in lane.staff:
			return lane
	return {}

static func seat(s: Dictionary, lane: Dictionary, person: Dictionary) -> void:
	var free:=[0,1,2]
	for id in lane.crew:
		free.erase(s.people[id].seat)
	if person.seat not in free:
		person.seat=free.front()
	lane.crew.append(person.id)
