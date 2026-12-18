extends SceneTree

const Relief=preload("relief.gd")
const Plans=Relief.Plans

func _init() -> void:
	var durations:={}
	for kind in Plans.PLANS:durations[Plans.grade(kind)]=true
	var high:=0.
	for count in durations:
		var before:=Relief.MEETING
		var strokes:=0
		var held:=false
		for i in count*60+1:
			var pose:=Relief.surveyor(count,i/60.)
			var advance:=before.distance_to(pose.foot)
			assert(advance<=Relief.STRIDE/60.+.0001)
			high=maxf(high,advance)
			if pose.frame>=0 and i<count*60:
				if not held:strokes+=1
				held=true
				var blade:Vector2=pose.foot+Vector2(-14 if pose.frame>=16 else 14,0)
				assert(blade==Relief.stroke(strokes-1,count))
			else:
				held=false
			before=pose.foot
		assert(strokes==count and before.is_equal_approx(Relief.MEETING))
	print("PASS %d groundwork durations, shovel reaches every cut, maximum %.2f pixels per frame at 60 Hz including exit"%[durations.size(),high])
	quit()
