extends RefCounted

const Grove=preload("grove.gd")
const Frames=preload("frames.gd")
const PATCHES=preload("../art/thickets_atlas.gd")
enum Plant { ROSE, BILBERRY, FERN, JUNIPER, IRIS, ALOE }
const BANK:=24
const HABITATS:=[
	[Plant.ROSE,Plant.FERN,Plant.BILBERRY,Plant.ROSE],
	[Plant.JUNIPER,Plant.BILBERRY,Plant.JUNIPER,Plant.FERN],
	[Plant.ALOE,Plant.ALOE,Plant.JUNIPER,Plant.ALOE],
	[Plant.FERN,Plant.IRIS,Plant.BILBERRY,Plant.FERN],
	[Plant.JUNIPER,Plant.ROSE,Plant.FERN,Plant.JUNIPER]
]

# Stable per plot. Autumn and snow use the same individual and anchor.
static func variant(region:int,seed_value:int,coast:bool,wood:bool) -> int:
	var plant:int=HABITATS[region][(seed_value>>3)%4]
	if coast and (region==3 or seed_value%3==0) and region!=2:plant=Plant.IRIS
	elif wood and region in [0,1,3] and seed_value%3==0:plant=Plant.FERN
	return plant*4+seed_value%4

# The species is shared across the stand. Keep individual silhouettes.
static func local(s:Dictionary,cell:int,seed_value:int,coast:bool,wood:bool) -> int:
	var region:int=s.options.get("landscape",0)
	var area:=Grove.stand(s,cell)
	var plant:=variant(region,area,coast,wood)/4
	if wood:
		match Grove.species(s,cell):
			3,4,6:plant=Plant.BILBERRY
			8,17,18:plant=Plant.JUNIPER
			0,1,13,14,15:plant=Plant.FERN
			9,10,11,12:plant=Plant.ALOE
	if region==3 and coast:plant=Plant.IRIS
	return plant*4+seed_value%4

static func draw(on:CanvasItem,pos:Vector2,id:int,size:float,season:int,frost:float,opacity:=1.) -> void:
	var index:=id+BANK*int(season>=2)
	if frost<1.:Frames.draw(on,PATCHES,index,pos,size,Color(1,1,1,opacity))
	if frost>0.:Frames.draw(on,PATCHES,index+2*BANK,pos,size,Color(1,1,1,frost*opacity))
