extends RefCounted

const G=preload("grid.gd")

# Off the street a job has a fixed itinerary in both directions. The
# lengths are tenths of a level plot, ordered from each departure point.
# Keep the time budget independent of any later paving of a crossing.
static func profile(s:Dictionary,path:Array) -> PackedInt32Array:
	var at:=PackedInt32Array()
	var n:=path.size()
	at.resize(n*2)
	for i in range(1,n):
		at[i]=at[i-1]+G.time_cost(path[i-1],path[i],{},s.rise)
		at[i+n]=at[i+n-1]+G.time_cost(path[n-i],path[n-i-1],{},s.rise)
	return at

static func valid(s:Dictionary,job:Dictionary,path:Array) -> bool:
	# Active trips from earlier save formats finish on their former clock.
	if not job.has("grades"):return true
	if not job.grades is PackedInt32Array or path.size()<2 or path.size()>G.COUNT:return false
	if not s.has("rise") or s.rise.size()!=G.COUNT:return false
	for cell in path:
		if not cell is int or cell<0 or cell>=G.COUNT:return false
	return job.grades==profile(s,path)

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
