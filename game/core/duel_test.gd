extends SceneTree

const Duel = preload("duel.gd")

func _init() -> void:
	var answers := {}
	var strokes := {}
	var openings := {}
	var ends := {}
	var pushed := 0
	for key in 400:
		for win in [true,false]:
			var peoples := [key%5,(key/5)%5]
			var fight := Duel.plan(key,win,peoples)
			assert(fight==Duel.plan(key,win,peoples) and fight.winner==(-1 if win else 1))
			var count: int = fight.blows.size()
			assert(count>=7 and count<=9 and fight.blows.back().by==fight.winner and fight.blows.back().answer=="fall")
			var ground := 0
			for i in count:
				var blow: Dictionary = fight.blows[i]
				assert(blow.stroke in Duel.STROKES)
				assert(i==count-1 or blow.answer in Duel.WARDS[blow.stroke]+["hit"])
				# Nobody strikes three times running, and nobody strikes before
				# both are on guard again.
				assert(i<2 or blow.by!=fight.blows[i-1].by or blow.by!=fight.blows[i-2].by,"Three in a row")
				assert(i==0 or blow.lands-fight.blows[i-1].lands>=Duel.gap(fight.blows[i-1].answer),"Too soon")
				if blow.stroke=="bash":
					ground += blow.by
					pushed += 1
				answers[blow.answer] = answers.get(blow.answer,0)+1
				strokes[blow.stroke] = strokes.get(blow.stroke,0)+1
				var beat := Duel.beat(fight,blow.lands)
				assert(beat.x==i and is_equal_approx(beat.y,Duel.CONTACT))
			assert(ground==0,"Whoever gave ground has won it back")
			openings[fight.blows[0].lands] = true
			ends[Duel.deadly(fight)] = true
			assert(fight.blows[0].lands>=Duel.FIRST[0] and fight.blows[0].lands<=Duel.FIRST[1])
			assert(Duel.deadly(fight)>=Duel.LAST[0] and Duel.deadly(fight)<=Duel.LAST[1])
			assert(Duel.beat(fight,0).x==-1 and Duel.beat(fight,Duel.TICKS-1).x==count-1)
			# Every blow is heard when it lands, and then the fall.
			var heard := Duel.contacts(fight)
			assert(heard.size()==count+1 and heard.back()==[Duel.deadly(fight)+Duel.TOPPLE,"topple"] and heard.back()[0]<Duel.TICKS)
			for i in count:assert(heard[i][0]==fight.blows[i].lands)
	for answer in ["high","low","parry","dodge","shoved","hit"]:assert(answers.get(answer,0)>100,answer)
	for stroke in Duel.STROKES:assert(strokes.get(stroke,0)>100,stroke)
	assert(pushed>400 and openings.size()>5 and ends.size()>5)
	print("PASS duels without a fixed turn that end as decided, with the deadly blow last")
	quit()
