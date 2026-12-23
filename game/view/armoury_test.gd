extends "../tests/workbench.gd"

# The strokes of one piece in their order and how many the drawing has of
# each. A long recipe plays rounds of the same stroke again (2026-12-23), so
# there may be more, but never other ones or in another order.
const CYCLES={
	"shieldmaker":[["planks",2],["mallet",2],["scrape",2],["chop",6],["stitch",1],["hammer",3],["anvil",3],["planks",1]],
	"swordsmith":[["fire",1],["anvil",4],["fire",1],["anvil",4],["sizzle",1],["hammer",3],["coins",1]],
	"armourer":[["coins",6],["anvil",2],["hammer",2]],
	"cordwainer":[["slice",3],["stitch",3],["mallet",2]],
	"bowyer":[["scrape",3],["strain",2],["stitch",1],["pull",1]],
	"toolwright":[["chop",4],["scrape",4],["mallet",3],["planks",3]]
}

func completed(kind:String,pieces:Array) -> void:
	for piece in pieces:
		var rounds:=[]
		for id in piece:
			if rounds and rounds[-1][0]==id:rounds[-1][1]+=1
			else:rounds.append([id,1])
		var cycle:Array=CYCLES[kind]
		assert(rounds.size()==cycle.size(),kind+str(rounds))
		for i in cycle.size():assert(rounds[i][0]==cycle[i][0] and rounds[i][1]>=cycle[i][1],kind+str(rounds))

func run() -> void:
	await compare(CYCLES.keys())
