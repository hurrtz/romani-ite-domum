extends "../tests/workbench.gd"

const DUTIES=preload("../interface/duties.gd")
const CYCLES={
	"shieldmaker":["scrape","scrape","stitch","stitch","hammer"],
	"swordsmith":["fire","anvil","anvil","anvil","anvil","sizzle","coins"],
	"armourer":["coins","coins","coins","hammer","hammer","hammer","anvil"],
	"cordwainer":["slice","stitch","stitch","stitch","stitch","mallet"],
	"bowyer":["scrape","scrape","scrape","strain","pull","stitch"],
	"toolwright":["chop","chop","scrape","scrape","scrape","scrape","mallet"]
}

func completed(kind:String,units:int,sounds:Array) -> void:
	var cycle:Array=CYCLES[kind]
	if kind=="toolwright":cycle=cycle+cycle
	assert(sounds.size()==cycle.size()*units,str([kind,sounds]))
	for i in units:
		assert(sounds.slice(i*cycle.size(),(i+1)*cycle.size())==cycle)
		for step in [.1,.5,.815]:
			assert(DUTIES.busy(kind,0,(step+i)/units)==DUTIES.busy(kind,0,step/units))

func operating(sim,cell:int,site:Dictionary) -> void:
	super.operating(sim,cell,site)
	if site.kind=="armourer":
		assert(sim.amount(cell,"helm")==2)

func run() -> void:
	await compare(CYCLES.keys())
