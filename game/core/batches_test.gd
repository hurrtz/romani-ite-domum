extends SceneTree

const Batches=preload("batches.gd")
const Places=preload("workplaces.gd")

# Work runs at the pace of a person: between seven and twelve pictures a
# second, whatever the recipe takes. A repeated stretch is played whole.
func _initialize() -> void:
	for kind in Batches.LOOPS:
		var sheet=Places.YARDS[kind]
		assert(Batches.LOOPS[kind][0]==sheet.PER_BANK,kind+" has %d pictures"%sheet.PER_BANK)
		var one:float=1./(sheet.PER_BANK-2)
		for loop in Batches.LOOPS[kind][1]:assert(loop[0]>1 and loop[0]<loop[1] and loop[1]<sheet.PER_BANK-1)
		var last:=0.
		var jumps:=0
		var steps:=20000
		for i in steps+1:
			var at:=Batches.sheet(kind,float(i)/steps)
			assert(at>=0. and at<=Batches.DONE[kind]+.0001)
			if at<last-.001:jumps+=1
			last=at
		assert(is_equal_approx(Batches.sheet(kind,1.),Batches.DONE[kind]) and Batches.sheet(kind,0.)==0.)
		var rounds:=0
		for made in Batches.pieces(kind):
			for run in Batches.runs(kind,made):rounds+=int(run[2]<run[1])
			var list:=Batches.runs(kind,made)
			for i in range(1,list.size()):rounds+=int(list[i][1]<list[i-1][2]-.0001)
		assert(jumps==rounds+Batches.pieces(kind)-1,str([kind,jumps,rounds]))
		# What was shown between two moments is what the clock ran through.
		var sum:=0.
		for i in 200:
			for part in Batches.shown(kind,i/200.,(i+1)/200.):
				assert(part.y>part.x)
				sum+=(part.y-part.x)/one
		var total:=0.
		for made in Batches.pieces(kind):total+=Batches.length(Batches.runs(kind,made))
		assert(absf(sum-total)<.5,str([kind,sum,total]))
	var slow:=[]
	for kind in Places.YARDS:
		if not Batches.DONE.has(kind) or not Batches.Book.RECIPES.has(kind):continue
		var sheet=Places.YARDS[kind]
		var pictures:=0.
		for made in Batches.pieces(kind):
			for run in Batches.runs(kind,made):pictures+=(run[2]-run[1])*(sheet.PER_BANK-2)
		var pace:float=pictures/(Batches.seconds(kind)*Batches.Calendar.REAL_SECONDS)
		if pace<7. or pace>12.:slow.append("%s %.1f"%[kind,pace])
	print("Too slow or too fast: ",slow)
	assert(slow.is_empty())
	print("PASS work at a natural pace with whole repeated strokes")
	quit()
