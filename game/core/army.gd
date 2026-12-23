extends "charter.gd"

func settle(world:Dictionary,seat:int,order:Dictionary) -> void:
	empty_town(world.seed,order.culture,world.options)
	Frontier.bind(s,world)
	s.mode="army"
	s.home=world.camps[seat-1]
	s.seat=seat
	s.level=order.level
	s.wildlife=[]
	s.ships=[]
	Garrison.start(s)
	put(s.home,"hall",true,true,G.SIDE)
	found(s.home,false)
