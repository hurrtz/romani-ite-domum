extends RefCounted

const G=preload("grid.gd")

# Off the street a job has a fixed itinerary in both directions. The
# lengths are tenths of a flat edge, ordered from each departure point.
# Every edge takes the same time on the flat; climbing costs as in
# RttR (G.climb), going down never saves time. Roads and paving do not
# change an off-road walk.
static func edge(s:Dictionary,a:int,b:int) -> int:
	return roundi(10.*G.climb(s.rise[b]-s.rise[a]))

static func profile(s:Dictionary,path:Array) -> PackedInt32Array:
	var at:=PackedInt32Array()
	var n:=path.size()
	at.resize(n*2)
	for i in range(1,n):
		at[i]=at[i-1]+edge(s,path[i-1],path[i])
		at[i+n]=at[i+n-1]+edge(s,path[n-i],path[n-i-1])
	return at

# The clock is fixed when the trip starts; levelling the ground under a
# walker later does not change it.
static func valid(s:Dictionary,job:Dictionary,path:Array) -> bool:
	# Active trips from earlier save formats finish on their former clock.
	if not job.has("grades"):return true
	if not job.grades is PackedInt32Array or path.size()<2 or path.size()>G.COUNT:return false
	if job.grades.size()!=path.size()*2 or job.grades[0]!=0 or job.grades[path.size()]!=0:return false
	for cell in path:
		if not cell is int or cell<0 or cell>=G.COUNT:return false
	for i in range(1,path.size()):
		for o in [0,path.size()]:
			var step:int=job.grades[i+o]-job.grades[i+o-1]
			if step<10 or step>30:return false
	return true

# Seconds to walk the whole trail out or back.
static func seconds(job:Dictionary,path:Array,back:=false) -> float:
	return length(job,path,back)*G.EDGE_TICKS/10.

# Seconds to walk home as far as the flag, one edge before the door.
static func homeward(job:Dictionary,path:Array) -> float:
	if not job.has("grades"):return (path.size()-2.)*G.EDGE_TICKS/10.
	return job.grades[-2]*.1*G.EDGE_TICKS/10.

# Elapsed fraction of that walk to its distance fraction.
static func nearing(job:Dictionary,path:Array,t:float) -> float:
	var n:=path.size()
	if not job.has("grades") or n<3 or t<=0. or t>=1.:return clampf(t,0.,1.)
	var marks:PackedInt32Array=job.grades
	var step:=marks[2*n-2]*t
	var i:=n
	while step>=marks[i+1]:i+=1
	return (i-n+inverse_lerp(marks[i],marks[i+1],step))/(n-2.)

# Seconds to walk out as far as point index i of the trail.
static func until(job:Dictionary,path:Array,i:int) -> float:
	if not job.has("grades"):return i*G.EDGE_TICKS/10.
	return job.grades[i]*.1*G.EDGE_TICKS/10.

static func length(job:Dictionary,path:Array,back:=false) -> float:
	if not job.has("grades"):return path.size()-1.
	return job.grades[-1 if back else path.size()-1]*.1

# Elapsed fraction to distance fraction, always measured from the
# traveller's current starting end. This also interpolates saved trips.
static func fraction(job:Dictionary,t:float,back:=false) -> float:
	if not job.has("grades") or t<=0. or t>=1.:return t
	var marks:PackedInt32Array=job.grades
	var n:=marks.size()>>1
	var offset:=n if back else 0
	var step:=marks[n-1+offset]*t
	var first:=offset
	var end:=offset+n-1
	while end-first>1:
		var mid:=(first+end)>>1
		if step<marks[mid]:end=mid
		else:first=mid
	return (first-offset+inverse_lerp(marks[first],marks[end],step))/(n-1.)

# The same on the stretch of a trail between two of its points, walking
# out: a hunter stalks to his shooting point, then walks to the kill.
static func part(job:Dictionary,path:Array,t:float,first:=0,last:=-1) -> float:
	if last<0:last=path.size()-1
	if last<=first:return 1.
	t=clampf(t,0.,1.)
	if not job.has("grades"):return t
	var marks:PackedInt32Array=job.grades
	var step:=marks[first]+(marks[last]-marks[first])*t
	var low:=first
	var high:=last
	while high-low>1:
		var mid:=(low+high)>>1
		if step<marks[mid]:high=mid
		else:low=mid
	return (low-first+inverse_lerp(marks[low],marks[high],step))/float(last-first)
