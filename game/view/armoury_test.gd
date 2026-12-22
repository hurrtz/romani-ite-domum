extends "../tests/workbench.gd"

const CYCLES={
	"shieldmaker":["scrape","scrape","stitch","stitch","hammer"],
	"swordsmith":["fire","anvil","anvil","anvil","anvil","sizzle"],
	"armourer":["coins","coins","coins","hammer","hammer","hammer","anvil"],
	"cordwainer":["slice","stitch","stitch","stitch","stitch","mallet"],
	"bowyer":["scrape","scrape","scrape","strain","pull","stitch"],
	"toolwright":["chop","chop","scrape","scrape","scrape","scrape","mallet"]
}

func completed(kind:String,pieces:Array) -> void:
	var cycle:Array=CYCLES[kind]
	if kind=="toolwright":cycle=(cycle+cycle).slice(0,-1)
	for piece in pieces:assert(piece==cycle,kind+str(pieces))

func run() -> void:
	await compare(CYCLES.keys())
