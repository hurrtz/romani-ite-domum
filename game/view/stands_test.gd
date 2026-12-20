extends SceneTree

const Grove=preload("grove.gd")
const G=Grove.G
const Shrub=preload("understory.gd")

func _init() -> void:
	var all:={}
	for region in Grove.HABITATS.size():
		var neighbours:=0
		var alike:=0
		for seed_value in 18:
			var s:={"seed":seed_value,"options":{"landscape":region}}
			var map:={}
			for y in range(-10,11):
				for x in range(-10,11):
					var cell:=G.at(x,y)
					var kind:=Grove.species(s,cell)
					map[kind]=true
					all[kind]=true
					assert(kind in Grove.HABITATS[region])
					var bush:=Shrub.local(s,cell,cell,true,true)/4
					if region==2:assert(bush==Shrub.Plant.ALOE)
					if region==3:assert(bush==Shrub.Plant.IRIS)
					for d in [1,G.SIDE]:
						neighbours+=1
						if kind==Grove.species(s,cell+d):alike+=1
			assert(map.size()==3)
		print(G.Shores.NAMES[region]," · similar neighbours ",roundi(100.*alike/neighbours),"%")
		assert(alike>.68*neighbours and alike<.96*neighbours)
	assert(all.size()==Grove.TYPES)
	print("PASS all species across 90 regional maps, coherent stands, dry and wet understory")
	quit()
