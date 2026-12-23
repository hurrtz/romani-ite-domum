extends "../tests/workbench.gd"

# What is heard of every piece, each round once, and how often at least.
const STEPS:={
	"kiln":["planks","fire","dig","fire","rake","sift"],
	"mine":["winch","pail","granite","sift"],
	"foundry":["fire","pour","fire","anvil","sizzle"],
	"smith":["fire","anvil","sizzle","hammer"],
	"pan":["dig","water","sift","coins"],
	"mint":["fire","hammer","coins"],
	"glassworks":["fire","breath","crystal","scrape"]}
const LEAST:={
	"kiln":{"dig":3,"rake":5,"sift":3},"mine":{"winch":2,"granite":6,"sift":5},"foundry":{"anvil":8},
	"smith":{"fire":2,"anvil":8,"hammer":3},"pan":{"water":3,"sift":6},"mint":{"hammer":9,"coins":3},"glassworks":{"breath":2}}

func completed(kind:String,pieces:Array) -> void:
	for piece in pieces:
		assert(rounds(piece)==STEPS[kind],kind+str(pieces))
		for id in LEAST[kind]:assert(piece.count(id)>=LEAST[kind][id],kind+" "+id+str(piece))

func run() -> void:
	await compare(["kiln","mine","foundry","smith","pan","mint","glassworks"])
