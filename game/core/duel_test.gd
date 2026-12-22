extends SceneTree

const Duel = preload("duel.gd")

func _init() -> void:
	var answers := {}
	for key in 400:
		for win in [true,false]:
			var fight := Duel.plan(key,win)
			assert(fight==Duel.plan(key,win) and fight.winner==(-1 if win else 1))
			var count: int = fight.blows.size()
			assert(count in [6,7] and fight.blows.back().by==fight.winner and fight.blows.back().answer=="yield")
			for i in count:
				var blow: Dictionary = fight.blows[i]
				assert(blow.stroke in Duel.STROKES and (i==0 or blow.by==-fight.blows[i-1].by))
				assert(i==count-1 or blow.answer in Duel.WARDS[blow.stroke]+["hit"])
				answers[blow.answer] = answers.get(blow.answer,0)+1
			# Opening, blows and the end fill the round without a gap.
			assert(Duel.beat(fight,0).x==-1 and Duel.beat(fight,Duel.OPENING)==Vector2(0,0))
			assert(Duel.beat(fight,Duel.OPENING+Duel.BLOW*1.5)==Vector2(1,Duel.BLOW*.5))
			assert(Duel.beat(fight,Duel.TICKS-1).x==count)
			for tick in Duel.contacts(fight):assert(tick<Duel.TICKS-Duel.CLOSE and Duel.beat(fight,tick).y==Duel.CONTACT)
	for answer in ["block","parry","dodge","hit"]:assert(answers[answer]>200)
	# The beaten one goes to the back, everybody else moves up.
	var line := [0,2,4,1]
	assert(line.map(func(n):return Duel.place(line,n,0))==[0,1,2,3])
	assert(line.map(func(n):return Duel.place(line,n,1))==[3,0,1,2])
	assert(line.map(func(n):return Duel.place(line,n,2))==[2,3,0,1])
	print("PASS duels by turns that end as the round is decided, and a line that moves up")
	quit()
